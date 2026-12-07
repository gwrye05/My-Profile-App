import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../domain/event_item.dart';

/// Stable 31-bit notification id derived from the event id (FNV-1a hash).
int notificationIdFor(String eventId) {
  var h = 0x811c9dc5;
  for (final unit in eventId.codeUnits) {
    h ^= unit;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h & 0x7FFFFFFF;
}

class ReminderService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> _ensureReady() async {
    if (!_supported) return false;
    if (_ready) return true;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
    return true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<bool> notificationsAllowed() async {
    try {
      if (!await _ensureReady()) return false;
      return await _android?.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestPermission() async {
    try {
      if (!await _ensureReady()) return false;
      return await _android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'Reminders',
      channelDescription: 'Alerts for your appointments, events, and deadlines',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  String _label(EventType t) {
    switch (t) {
      case EventType.appointment:
        return 'Appointment';
      case EventType.event:
        return 'Event';
      case EventType.deadline:
        return 'Deadline';
    }
  }

  String _body(EventItem e) {
    final time = DateFormat.jm().format(e.timeInfo.toLocal());
    final where = e.location.isEmpty ? '' : ' · ${e.location}';
    return '${_label(e.type)} · $time$where';
  }

  /// Schedules (or replaces) the reminder for one item. Never throws, so a
  /// notification problem can't block saving.
  Future<void> schedule(EventItem item) async {
    try {
      if (!await _ensureReady()) return;
      final id = notificationIdFor(item.eventId);
      final at = item.reminderAt;
      if (at == null || !at.isAfter(DateTime.now().toUtc())) {
        await _plugin.cancel(id: id);
        return;
      }
      // Scheduling an absolute instant, so UTC is enough (no device zone lookup).
      final when = tz.TZDateTime.from(at, tz.UTC);

      Future<void> go(AndroidScheduleMode mode) => _plugin.zonedSchedule(
            id: id,
            title: item.title,
            body: _body(item),
            scheduledDate: when,
            notificationDetails: _details,
            androidScheduleMode: mode,
            payload: item.eventId,
          );

      try {
        await go(AndroidScheduleMode.exactAllowWhileIdle);
      } on PlatformException {
        // Exact alarms not allowed on this device: use the inexact fallback.
        await go(AndroidScheduleMode.inexactAllowWhileIdle);
      }
    } catch (_) {}
  }

  Future<void> cancel(String eventId) async {
    try {
      if (!await _ensureReady()) return;
      await _plugin.cancel(id: notificationIdFor(eventId));
    } catch (_) {}
  }

  Future<void> cancelAll() async {
    try {
      if (!await _ensureReady()) return;
      await _plugin.cancelAll();
    } catch (_) {}
  }

  /// Makes the scheduled alerts match [items]: schedules future reminders
  /// and cancels any that no longer belong to an item.
  Future<void> syncAll(List<EventItem> items) async {
    try {
      if (!await _ensureReady()) return;
      final now = DateTime.now().toUtc();
      final wanted = <int>{};
      for (final e in items) {
        final at = e.reminderAt;
        if (at != null && at.isAfter(now)) {
          wanted.add(notificationIdFor(e.eventId));
          await schedule(e);
        }
      }
      final pending = await _plugin.pendingNotificationRequests();
      for (final p in pending) {
        if (!wanted.contains(p.id)) await _plugin.cancel(id: p.id);
      }
    } catch (_) {}
  }
}