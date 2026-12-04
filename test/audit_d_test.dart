import 'package:flutter_test/flutter_test.dart';
import 'package:odot/src/data/clock.dart';
import 'package:odot/src/data/db.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('entity cache is invalidated by a field write', () async {
    final db = await OdotDb.open(path: inMemoryDatabasePath);
    await db.putField('task', 't1', 'title', 'First', 10, 'a');
    var rows = await db.entities('task');
    expect(rows.single['title'], 'First');
    await db.putField('task', 't1', 'priority', 1, 11, 'a');
    rows = await db.entities('task');
    expect(rows.single['priority'], 1);
    await db.putField('task', 't2', 'title', 'Second', 12, 'a');
    expect((await db.entities('task')).length, 2);
    await db.close();
  });

  test('concurrent clock ticks are distinct and persisted', () async {
    final db = await OdotDb.open(path: inMemoryDatabasePath);
    final clock = await HybridClock.load(db);
    final ticks = await Future.wait([clock.next(), clock.next(), clock.next()]);
    expect(ticks.toSet().length, 3);
    expect(
      await db.metaInt('clock.last'),
      ticks.reduce((a, b) => a > b ? a : b),
    );
    await db.close();
  });
}
