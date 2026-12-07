import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/saved_photo.dart';

class PhotoFirestoreService {
  final FirebaseFirestore _db;
  PhotoFirestoreService(this._db);

  CollectionReference<Map<String, dynamic>> _col(String userId) =>
      _db.collection('users').doc(userId).collection('places');

  Future<void> upsert(SavedPhoto photo) =>
      _col(photo.userId).doc(photo.photoId).set(photo.toRemoteMap());

  Future<void> delete(String userId, String photoId) =>
      _col(userId).doc(photoId).delete();
}