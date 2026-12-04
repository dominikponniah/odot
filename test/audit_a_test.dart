import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:odot/src/api/api_client.dart';
import 'package:odot/src/api/cookie_jar.dart';
import 'package:odot/src/data/clock.dart';
import 'package:odot/src/data/db.dart';
import 'package:odot/src/data/sync_engine.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
    'applyOps quarantines a malformed row and keeps the good ones',
    () async {
      final db = await OdotDb.open(path: inMemoryDatabasePath);
      final written = await db.applyOps([
        {
          'id': 'good',
          'entity': 'task',
          'entityId': 't1',
          'field': 'title',
          'value': 'Good',
          'ts': 4,
          'device': 'a',
        },
        {
          'id': 'bad',
          'entity': 'task',
          'entityId': 7,
          'field': 'title',
          'value': 'Bad',
          'ts': 4,
          'device': 'a',
        },
        {
          'id': 'bad-ts',
          'entity': 'task',
          'entityId': 't2',
          'field': 'title',
          'value': 'Bad',
          'ts': 'x',
          'device': 'a',
        },
      ]);
      expect(written, 1);
      expect((await db.entity('task', 't1'))?['title'], 'Good');
      expect(await db.entity('task', 't2'), isNull);
      expect(await db.quarantineCount(), 2);
      await db.close();
    },
  );

  test('clock ignores a far-future observation', () async {
    final db = await OdotDb.open(path: inMemoryDatabasePath);
    final clock = await HybridClock.load(db);
    clock.observe(
      DateTime.now().millisecondsSinceEpoch +
          const Duration(days: 3).inMilliseconds,
    );
    expect(clock.sawFuture, isTrue);
    final next = await clock.next();
    expect(
      next,
      lessThan(
        DateTime.now().millisecondsSinceEpoch +
            const Duration(days: 1).inMilliseconds,
      ),
    );
    await db.close();
  });

  test('cookie expiry parses Max-Age integers and past Expires', () {
    final jar = CookieJar();
    jar.absorb('session=one; Max-Age=3600');
    expect(jar.header, 'session=one');
    jar.absorb('session=two; Max-Age=0');
    expect(jar.isEmpty, isTrue);
    jar.absorb(
      'session=three; Expires=${HttpDate.format(DateTime.now().subtract(const Duration(days: 1)))}',
    );
    expect(jar.isEmpty, isTrue);
    jar.absorb('session=four; Max-Age=0123');
    expect(jar.header, 'session=four');
  });

  test('ApiClient keeps a sub-path and sends Idempotency-Key', () async {
    late Uri seen;
    late String? key;
    final api = ApiClient(
      baseUrl: Uri.parse('https://host/todo'),
      jar: CookieJar(),
      httpClient: MockClient((request) async {
        seen = request.url;
        key = request.headers['Idempotency-Key'];
        return http.Response(
          jsonEncode({'ok': true}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    await api.post('/api/v1/sync', body: const {}, idempotencyKey: 'test-key');
    expect(seen.path, '/todo/api/v1/sync');
    expect(key, 'test-key');
    api.close();
  });

  test(
    'a generation change forces a re-read before claiming completeness',
    () async {
      final db = await OdotDb.open(path: inMemoryDatabasePath);
      await db.setMeta('sync.generation', 'g1');
      await db.setMetaInt('sync.cursor', 10);
      await db.setMetaInt('sync.full', 1);
      var calls = 0;
      final cursors = <int>[];
      final client = ApiClient(
        baseUrl: Uri.parse('https://test.invalid'),
        jar: CookieJar(),
        httpClient: MockClient((request) async {
          calls++;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          cursors.add((body['cursor'] as num?)?.toInt() ?? 0);
          return http.Response(
            jsonEncode({
              'applied': 0,
              'ops': const <Object>[],
              'cursor': 0,
              'hasMore': false,
              'generation': calls == 1 ? 'g2' : 'g2',
              'rejected': const <Object>[],
              'purged': const <Object>[],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final clock = await HybridClock.load(db);
      final engine = SyncEngine(db: db, client: client, clock: clock);
      await engine.open();
      await engine.exchange();
      expect(cursors, [10, 0]);
      expect(engine.fullSyncDone, isTrue);
      expect(engine.cursorForTest, 0);
      await db.close();
      client.close();
    },
  );

  test('overlapping exchanges return the in-flight future', () async {
    final gate = Completer<void>();
    var calls = 0;
    final client = ApiClient(
      baseUrl: Uri.parse('https://test.invalid'),
      jar: CookieJar(),
      httpClient: MockClient((request) async {
        calls++;
        await gate.future;
        return http.Response(
          jsonEncode({
            'applied': 0,
            'ops': const <Object>[],
            'cursor': 0,
            'hasMore': false,
            'generation': 'g1',
            'rejected': const <Object>[],
            'purged': const <Object>[],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final db = await OdotDb.open(path: inMemoryDatabasePath);
    final clock = await HybridClock.load(db);
    final engine = SyncEngine(db: db, client: client, clock: clock);
    await engine.open();
    final first = engine.exchange();
    final second = engine.exchange();
    expect(identical(first, second), isTrue);
    gate.complete();
    final result = await first;
    expect(result.pages, 1);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(calls, greaterThanOrEqualTo(1));
    await db.close();
    client.close();
  });
}
