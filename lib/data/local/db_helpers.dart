import 'package:sqflite/sqflite.dart';

/// Update the row if it exists, otherwise insert it.
///
/// Deliberately NOT `ConflictAlgorithm.replace`: REPLACE deletes the old row
/// first, which would cascade-delete a trip's stops, notes and photos.
Future<void> upsert(
  DatabaseExecutor db,
  String table,
  Map<String, Object?> row, {
  required String where,
  required List<Object?> whereArgs,
}) async {
  final updated = await db.update(table, row, where: where, whereArgs: whereArgs);
  if (updated == 0) {
    await db.insert(table, row);
  }
}
