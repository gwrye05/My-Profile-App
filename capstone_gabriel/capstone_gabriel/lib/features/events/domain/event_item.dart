import 'dart:math';

enum EventType { event, appointment, deadline }

class SyncStatus {
  static const pending = 'pending';
  static const synced = 'synced';
  static const pendingDelete = 'pendingDelete';
}

String newEventId() {
  final r = Random.secure();
  return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${r.nextInt(0x7fffffff).toRadixString(36)}';
}

class EventItem {
  final String eventId;
  final String title;
  final EventType type;
  final String location; // full street address, used for mapping
  final DateTime timeInfo; // always UTC
  final String userId;
  final double? latitude;
  final double? longitude;
  final DateTime? reminderAt; // UTC
  final String syncStatus;

  const EventItem({
    required this.eventId,
    required this.title,
    required this.type,
    required this.location,
    required this.timeInfo,
    required this.userId,
    this.latitude,
    this.longitude,
    this.reminderAt,
    this.syncStatus = SyncStatus.pending,
  });

  EventItem copyWith({
    String? title,
    EventType? type,
    String? location,
    DateTime? timeInfo,
    double? latitude,
    double? longitude,
    DateTime? reminderAt,
    String? syncStatus,
  }) =>
      EventItem(
        eventId: eventId,
        title: title ?? this.title,
        type: type ?? this.type,
        location: location ?? this.location,
        timeInfo: timeInfo ?? this.timeInfo,
        userId: userId,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        reminderAt: reminderAt ?? this.reminderAt,
        syncStatus: syncStatus ?? this.syncStatus,
      );

  /// What is stored in Firestore (no local-only sync flag).
  Map<String, dynamic> toRemoteMap() => {
        'eventId': eventId,
        'title': title,
        'type': type.name,
        'location': location,
        'timeInfo': timeInfo.toUtc().toIso8601String(),
        'userId': userId,
        'latitude': latitude,
        'longitude': longitude,
        'reminderAt': reminderAt?.toUtc().toIso8601String(),
      };

  /// What is stored in SQLite.
  Map<String, dynamic> toMap() => {...toRemoteMap(), 'syncStatus': syncStatus};

  factory EventItem.fromMap(Map<String, dynamic> m) => EventItem(
        eventId: m['eventId'] as String,
        title: m['title'] as String,
        type: EventType.values.firstWhere(
          (t) => t.name == m['type'],
          orElse: () => EventType.event,
        ),
        location: (m['location'] as String?) ?? '',
        timeInfo: DateTime.parse(m['timeInfo'] as String).toUtc(),
        userId: m['userId'] as String,
        latitude: (m['latitude'] as num?)?.toDouble(),
        longitude: (m['longitude'] as num?)?.toDouble(),
        reminderAt: m['reminderAt'] == null
            ? null
            : DateTime.parse(m['reminderAt'] as String).toUtc(),
        syncStatus: (m['syncStatus'] as String?) ?? SyncStatus.synced,
      );
}