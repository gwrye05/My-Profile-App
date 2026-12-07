import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../domain/photo_repository.dart';
import '../domain/saved_photo.dart';
import 'photo_firestore_service.dart';
import 'photo_sqlite_service.dart';

class PhotoRepositoryImpl implements PhotoRepository {
  final PhotoSqliteService _local;
  final PhotoFirestoreService _remote;
  final String _folderName; // from app_config.json
  PhotoRepositoryImpl(this._local, this._remote, this._folderName);

  static const _timeout = Duration(seconds: 10);

  @override
  Future<List<SavedPhoto>> getLocal(String userId) => _local.getAll(userId);

  @override
  Future<void> save(SavedPhoto photo, String capturedImagePath) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, _folderName));
    if (!await dir.exists()) await dir.create(recursive: true);

    final dest = p.join(dir.path, '${photo.photoId}.jpg');
    await File(capturedImagePath).copy(dest);

    await _local.upsert(photo.copyWith(
      imagePath: dest,
      syncStatus: photo.storage == StorageMode.cloud
          ? PhotoSync.pending
          : PhotoSync.local,
    ));
  }

  @override
  Future<void> delete(SavedPhoto photo) async {
    final file = File(photo.imagePath);
    if (await file.exists()) await file.delete();
    if (photo.storage == StorageMode.cloud) {
      await _local.setStatus(photo.photoId, PhotoSync.pendingDelete);
    } else {
      await _local.hardDelete(photo.photoId);
    }
  }

  @override
  Future<void> sync(String userId) async {
    final waiting = await _local
        .getByStatus(userId, [PhotoSync.pending, PhotoSync.pendingDelete]);
    for (final photo in waiting) {
      if (photo.syncStatus == PhotoSync.pendingDelete) {
        await _remote.delete(userId, photo.photoId).timeout(_timeout);
        await _local.hardDelete(photo.photoId);
      } else {
        await _remote.upsert(photo).timeout(_timeout);
        await _local.setStatus(photo.photoId, PhotoSync.synced);
      }
    }
  }
}