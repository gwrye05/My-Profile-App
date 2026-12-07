import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/config_provider.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/camera_service.dart';
import '../data/photo_firestore_service.dart';
import '../data/photo_repository_impl.dart';
import '../data/photo_sqlite_service.dart';
import '../domain/photo_repository.dart';
import '../domain/saved_photo.dart';

final cameraServiceProvider = Provider<CameraService>((ref) => CameraService());

final photoRepositoryProvider = Provider<PhotoRepository>((ref) {
  return PhotoRepositoryImpl(
    PhotoSqliteService(),
    PhotoFirestoreService(FirebaseFirestore.instance),
    ref.watch(appConfigProvider).photoFolderName,
  );
});

final photosProvider =
    AsyncNotifierProvider<PhotosNotifier, List<SavedPhoto>>(PhotosNotifier.new);

class PhotosNotifier extends AsyncNotifier<List<SavedPhoto>> {
  String? _uid;
  PhotoRepository get _repo => ref.read(photoRepositoryProvider);

  @override
  Future<List<SavedPhoto>> build() async {
    final uid = ref.watch(authStateProvider.select((s) => s.valueOrNull?.uid));
    _uid = uid;
    if (uid == null) return [];

    final sub = Connectivity().onConnectivityChanged.listen((results) {
      if (!results.contains(ConnectivityResult.none)) _sync();
    });
    ref.onDispose(sub.cancel);

    final local = await _repo.getLocal(uid);
    unawaited(Future<void>(_sync));
    return local;
  }

  Future<void> _sync() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _repo.sync(uid);
      state = AsyncData(await _repo.getLocal(uid));
    } catch (_) {
      // Offline or timed out: places stay pending and retry later.
    }
  }

  Future<void> save(SavedPhoto photo, String capturedImagePath) async {
    await _repo.save(photo, capturedImagePath);
    state = AsyncData(await _repo.getLocal(photo.userId));
    unawaited(_sync());
  }

  Future<void> remove(SavedPhoto photo) async {
    await _repo.delete(photo);
    state = AsyncData(await _repo.getLocal(photo.userId));
    unawaited(_sync());
  }
}