import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/event_item.dart';

class EventFirestoreService {
  final FirebaseFirestore _db;
  EventFirestoreService(this._db);

  CollectionReference<Map<String, dynamic>> _col(String userId) =>
      _db.collection('users').doc(userId).collection('events');

  /// Forces a server read so being offline throws instead of returning cache.
  Future<List<EventItem>> fetchAll(String userId) async {
    final snap = await _col(userId).get(const GetOptions(source: Source.server));
    return snap.docs.map((d) => EventItem.fromMap(d.data())).toList();
  }

  Future<void> upsert(EventItem item) =>
      _col(item.userId).doc(item.eventId).set(item.toRemoteMap());

  Future<void> delete(String userId, String eventId) =>
      _col(userId).doc(eventId).delete();
}