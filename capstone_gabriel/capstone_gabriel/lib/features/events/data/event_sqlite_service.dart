import 'package:sqflite/sqflite.dart';
import '../../../core/database/local_database.dart';
import '../domain/event_item.dart';

class EventSqliteService {
  Future<List<EventItem>> getAll(String userId) async {
    final db = await LocalDatabase.instance;
    final rows = await db.query(
      'events',
      where: 'userId = ? AND syncStatus != ?',
      whereArgs: [userId, SyncStatus.pendingDelete],
      orderBy: 'timeInfo ASC',
    );
    return rows.map(EventItem.fromMap).toList();
  }

  Future<List<EventItem>> getByStatus(String userId, List<String> statuses) async {
    final db = await LocalDatabase.instance;
    final marks = statuses.map((_) => '?').join(',');
    final rows = await db.query(
      'events',
      where: 'userId = ? AND syncStatus IN ($marks)',
      whereArgs: [userId, ...statuses],
    );
    return rows.map(EventItem.fromMap).toList();
  }

  Future<void> upsert(EventItem item) async {
    final db = await LocalDatabase.instance;
    await db.insert('events', item.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> setStatus(String eventId, String status) async {
    final db = await LocalDatabase.instance;
    await db.update('events', {'syncStatus': status},
        where: 'eventId = ?', whereArgs: [eventId]);
  }

  Future<void> hardDelete(String eventId) async {
    final db = await LocalDatabase.instance;
    await db.delete('events', where: 'eventId = ?', whereArgs: [eventId]);
  }

  /// Refreshes the cache from Firestore. Local changes that have not been
  /// pushed yet win over the remote copy.
  Future<void> applyRemote(String userId, List<EventItem> remote) async {
    final db = await LocalDatabase.instance;
    await db.transaction((txn) async {
      final rows = await txn.query('events',
          columns: ['eventId', 'syncStatus'],
          where: 'userId = ?',
          whereArgs: [userId]);
      final local = {
        for (final r in rows) r['eventId'] as String: r['syncStatus'] as String
      };
      final remoteIds = remote.map((e) => e.eventId).toSet();

      for (final e in remote) {
        final status = local[e.eventId];
        if (status == null || status == SyncStatus.synced) {
          await txn.insert(
            'events',
            e.copyWith(syncStatus: SyncStatus.synced).toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
      // Synced rows that no longer exist in the cloud were deleted elsewhere.
      for (final entry in local.entries) {
        if (entry.value == SyncStatus.synced &&
            !remoteIds.contains(entry.key)) {
          await txn.delete('events',
              where: 'eventId = ?', whereArgs: [entry.key]);
        }
      }
    });
  }
}