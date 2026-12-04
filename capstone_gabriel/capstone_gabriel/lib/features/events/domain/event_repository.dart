import 'event_item.dart';

abstract class EventRepository {
  /// Reads from SQLite (instant, works offline).
  Future<List<EventItem>> getLocal(String userId);

  /// Add or update: writes to SQLite first, marked as pending.
  Future<void> save(EventItem item);

  /// Marks the item for deletion; it is removed everywhere after the next sync.
  Future<void> delete(String userId, String eventId);

  /// Pushes pending changes to Firestore, then refreshes the local cache from it.
  /// Throws if offline; callers treat that as "try again later".
  Future<void> sync(String userId);
}