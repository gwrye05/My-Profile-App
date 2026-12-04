import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/event_firestore_service.dart';
import '../data/event_repository_impl.dart';
import '../data/event_sqlite_service.dart';
import '../domain/event_item.dart';
import '../domain/event_repository.dart';

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  return EventRepositoryImpl(
    EventSqliteService(),
    EventFirestoreService(FirebaseFirestore.instance),
  );
});

/// When the last successful cloud sync finished (shown on the Today screen).
final lastSyncProvider = StateProvider<DateTime?>((ref) => null);

final eventsProvider =
    AsyncNotifierProvider<EventsNotifier, List<EventItem>>(EventsNotifier.new);

class EventsNotifier extends AsyncNotifier<List<EventItem>> {
  String? _uid;
  EventRepository get _repo => ref.read(eventRepositoryProvider);

  @override
  Future<List<EventItem>> build() async {
    // Rebuilds (and drops old data) only when the signed-in user changes.
    final uid = ref.watch(authStateProvider.select((s) => s.valueOrNull?.uid));
    _uid = uid;
    if (uid == null) return [];

    // Sync again whenever the connection comes back.
    final sub = Connectivity().onConnectivityChanged.listen((results) {
      if (!results.contains(ConnectivityResult.none)) _sync();
    });
    ref.onDispose(sub.cancel);

    final local = await _repo.getLocal(uid); // instant, from SQLite
    unawaited(Future<void>(_sync)); // then refresh from the cloud
    return local;
  }

  Future<void> _sync() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _repo.sync(uid);
      ref.read(lastSyncProvider.notifier).state = DateTime.now();
      state = AsyncData(await _repo.getLocal(uid));
    } catch (_) {
      // Offline, timed out, or provider disposed: items stay pending.
    }
  }

  Future<void> refresh() => _sync();

  Future<void> save(EventItem item) async {
    await _repo.save(item);
    state = AsyncData(await _repo.getLocal(item.userId));
    unawaited(_sync());
  }

  Future<void> remove(EventItem item) async {
    await _repo.delete(item.userId, item.eventId);
    state = AsyncData(await _repo.getLocal(item.userId));
    unawaited(_sync());
  }
}