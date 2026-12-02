import 'package:flutter_test/flutter_test.dart';
import 'package:otda/src/api/api_client.dart';
import 'package:otda/src/api/cookie_jar.dart';
import 'package:otda/src/auth/session_store.dart';
import 'package:otda/src/data/clock.dart';
import 'package:otda/src/data/db.dart';
import 'package:otda/src/data/sync_engine.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('a local account is signed in without a client', () {
    final account = StoredAccount(
      serverUrl: '',
      jar: CookieJar(),
      method: AuthMethod.local,
      userId: 'local',
      userName: 'Odot',
      dbName: 'otda-local.db',
    );
    expect(account.isLocal, isTrue);
    expect(account.displayName, 'Odot');
  });

  test('a local engine never exchanges', () async {
    final db = await OtdaDb.open(path: inMemoryDatabasePath);
    final clock = await HybridClock.load(db);
    final engine = SyncEngine(
      db: db,
      client: ApiClient(baseUrl: Uri.parse('http://127.0.0.1:1'), jar: CookieJar()),
      clock: clock,
      localOnly: true,
    );
    await engine.open();
    expect(engine.fullSyncDone, isTrue);
    final result = await engine.exchange();
    expect(result.pulled, 0);
    expect(result.pending, 0);
    await engine.startLive();
    expect(engine.isLive, isFalse);
    await db.close();
  });
}
