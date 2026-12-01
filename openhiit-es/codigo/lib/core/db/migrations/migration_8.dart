import 'package:openhiit/core/logs/logs.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> migration5(Database db) async {} // no-op
Future<void> migration6(Database db) async {} // no-op
Future<void> migration7(Database db) async {} // no-op
Future<void> migration8(Database db) async {
  Log.debug(
      "Running migration 5: Adding breakSound column to SoundSettingsTable");
  await db
      .execute("ALTER TABLE SoundSettingsTable ADD COLUMN breakSound TEXT;");
}

/// OpenHIIT ES: optional asymmetric work intervals ("serie asimétrica").
/// Existing timers get NULL, which means the mode is off.
Future<void> migration9(Database db) async {
  Log.debug("Running migration 9: Adding asymmetric column to TimerTable");
  final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='TimerTable';");
  // Very old databases get TimerTable created later, already with the column.
  if (tables.isEmpty) return;
  final columns = await db.rawQuery("PRAGMA table_info(TimerTable);");
  if (columns.any((c) => c['name'] == 'asymmetric')) return;
  await db.execute("ALTER TABLE TimerTable ADD COLUMN asymmetric TEXT;");
}
