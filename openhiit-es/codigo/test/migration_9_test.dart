import 'package:flutter_test/flutter_test.dart';
import 'package:openhiit/core/db/migrations/migration_runner.dart';
import 'package:openhiit/core/models/timer_type.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// TimerTable as created by database version 8 (before OpenHIIT ES 9).
const _timerTableV8 = '''
  CREATE TABLE TimerTable(
    id TEXT PRIMARY KEY, name TEXT, timerIndex INTEGER, totalTime INTEGER,
    intervals INTEGER, activeIntervals INTEGER, activities TEXT,
    showMinutes INTEGER, color INTEGER
  )''';

void main() {
  sqfliteFfiInit();

  Future<Database> openV8() async {
    final db = await databaseFactoryFfiNoIsolate.openDatabase(inMemoryDatabasePath);
    await db.execute(_timerTableV8);
    await db.insert('TimerTable', {
      'id': 'old', 'name': 'Mi HIIT', 'timerIndex': 0, 'totalTime': 600,
      'intervals': 8, 'activeIntervals': 4, 'activities': '[]',
      'showMinutes': 0, 'color': 1,
    });
    return db;
  }

  test('upgrade 8 -> 9 keeps existing timers, with asymmetric mode off',
      () async {
    final db = await openV8();
    await runMigrations(db, 8, 9);

    final columns = await db.rawQuery('PRAGMA table_info(TimerTable)');
    expect(columns.any((c) => c['name'] == 'asymmetric'), true);

    final rows = await db.query('TimerTable');
    expect(rows.length, 1);
    final timer = TimerType.fromMap(rows.first);
    expect(timer.name, 'Mi HIIT');
    expect(timer.activeIntervals, 4);
    expect(timer.asymmetric.enabled, false);
    await db.close();
  });

  test('migration 9 can run twice without failing', () async {
    final db = await openV8();
    await runMigrations(db, 8, 9);
    await runMigrations(db, 8, 9);
    final columns = await db.rawQuery('PRAGMA table_info(TimerTable)');
    expect(columns.where((c) => c['name'] == 'asymmetric').length, 1);
    await db.close();
  });
}
