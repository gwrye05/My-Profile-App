import '../domain/event_item.dart';
import '../domain/event_repository.dart';
import 'event_firestore_service.dart';
import 'event_sqlite_service.dart';

class EventRepositoryImpl implements EventRepository {
  final EventSqliteService _local;
  final EventFirestoreService _remote;
  EventRepositoryImpl(this._local, this._remote);

  // Offline Firestore writes can wait for the network indefinitely.
  static const _timeout = Duration(seconds: 10);

  @override
  Future<List<EventItem>> getLocal(String userId) => _local.getAll(userId);

  @override
  Future<void> save(EventItem item) =>
      _local.upsert(item.copyWith(syncStatus: SyncStatus.pending));

  @override
  Future<void> delete(String userId, String eventId) =>
      _local.setStatus(eventId, SyncStatus.pendingDelete);

  @override
  Future<void> sync(String userId) async {
    final waiting = await _local.getByStatus(
        userId, [SyncStatus.pending, SyncStatus.pendingDelete]);

    for (final item in waiting) {
      if (item.syncStatus == SyncStatus.pendingDelete) {
        await _remote.delete(userId, item.eventId).timeout(_timeout);
        await _local.hardDelete(item.eventId);
      } else {
        await _remote.upsert(item).timeout(_timeout);
        await _local.setStatus(item.eventId, SyncStatus.synced);
      }
    }

    final remote = await _remote.fetchAll(userId).timeout(_timeout);
    await _local.applyRemote(userId, remote);
  }
}