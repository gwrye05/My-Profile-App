import 'saved_photo.dart';

abstract class PhotoRepository {
  Future<List<SavedPhoto>> getLocal(String userId);

  /// Copies the captured image into app storage and saves the place.
  Future<void> save(SavedPhoto photo, String capturedImagePath);

  /// Deletes the image file and the place (cloud copy is removed on next sync).
  Future<void> delete(SavedPhoto photo);

  /// Backs up pending places to Firestore. Throws when offline.
  Future<void> sync(String userId);
}