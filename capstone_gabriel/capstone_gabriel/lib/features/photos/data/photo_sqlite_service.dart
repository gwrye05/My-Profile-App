import 'package:sqflite/sqflite.dart';
import '../../../core/database/local_database.dart';
import '../domain/saved_photo.dart';

class PhotoSqliteService {
  Future<List<SavedPhoto>> getAll(String userId) async {
    final db = await LocalDatabase.instance;
    final rows = await db.query(
      'places',
      where: 'userId = ? AND syncStatus != ?',
      whereArgs: [userId, PhotoSync.pendingDelete],
      orderBy: 'createdAt DESC',
    );
    return rows.map(SavedPhoto.fromMap).toList();
  }

  Future<List<SavedPhoto>> getByStatus(String userId, List<String> statuses) async {
    final db = await LocalDatabase.instance;
    final marks = statuses.map((_) => '?').join(',');
    final rows = await db.query(
      'places',
      where: 'userId = ? AND syncStatus IN ($marks)',
      whereArgs: [userId, ...statuses],
    );
    return rows.map(SavedPhoto.fromMap).toList();
  }

  Future<void> upsert(SavedPhoto photo) async {
    final db = await LocalDatabase.instance;
    await db.insert('places', photo.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> setStatus(String photoId, String status) async {
    final db = await LocalDatabase.instance;
    await db.update('places', {'syncStatus': status},
        where: 'photoId = ?', whereArgs: [photoId]);
  }

  Future<void> hardDelete(String photoId) async {
    final db = await LocalDatabase.instance;
    await db.delete('places', where: 'photoId = ?', whereArgs: [photoId]);
  }
}