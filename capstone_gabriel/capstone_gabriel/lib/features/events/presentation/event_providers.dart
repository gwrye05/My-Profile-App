import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/event_firestore_service.dart';
import '../data/event_repository_impl.dart';
import '../data/event_sqlite_service.dart';
import '../data/reminder_service.dart';
import '../domain/event_item.dart';
import '../domain/event_repository.dart';

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  return EventRepositoryImpl(
    EventSqliteService(),
    EventFirestoreService(FirebaseFirestore.instance),
  );
});

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => ReminderService(),
);

/// When the last successful cloud sync finished (shown on the Today screen).
final lastSyncProvider = StateProvider<DateTime?>((ref) => null);

final eventsProvider =
    AsyncNotifierProvider<EventsNotifier, List<EventItem>>(EventsNotifier.new);

class EventsNotifier extends AsyncNotifier<List<EventItem>> {
  String? _uid;
  EventRepository get _repo => ref.read(eventRepositoryProvider);
  ReminderService get _reminders => ref.read(reminderServiceProvider);

  @override
  Future<List<EventItem>> build() async {
    // Rebuilds (and drops old data) only when the signed-in user changes.
    final who = ref.watch(authStateProvider
        .select((s) => (loading: s.isLoading, uid: s.valueOrNull?.uid)));
    final uid = who.uid;
    _uid = uid;
    if (uid == null) {
      // Signed out: remove this session's scheduled alerts.
      if (!who.loading) unawaited(_reminders.cancelAll());
      return [];
    }

    // Sync again whenever the connection comes back.
    final sub = Connectivity().onConnectivityChanged.listen((results) {
      if (!results.contains(ConnectivityResult.none)) _sync();
    });
    ref.onDispose(sub.cancel);

    final local = await _repo.getLocal(uid); // instant, from SQLite
    unawaited(_reminders.syncAll(local));
    unawaited(Future<void>(_sync)); // then refresh from the cloud
    return local;
  }

  Future<void> _sync() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _repo.sync(uid);
      ref.read(lastSyncProvider.notifier).state = DateTime.now();
      final items = await _repo.getLocal(uid);
      state = AsyncData(items);
      unawaited(_reminders.syncAll(items));
    } catch (_) {
      // Offline, timed out, or provider disposed: items stay pending.
    }
  }

  Future<void> refresh() => _sync();

  Future<void> save(EventItem item) async {
    await _repo.save(item);
    state = AsyncData(await _repo.getLocal(item.userId));
    unawaited(_reminders.schedule(item));
    unawaited(_sync());
  }

  Future<void> remove(EventItem item) async {
    await _repo.delete(item.userId, item.eventId);
    state = AsyncData(await _repo.getLocal(item.userId));
    unawaited(_reminders.cancel(item.eventId));
    unawaited(_sync());
  }
}