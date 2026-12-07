import 'dart:math';
import 'package:path/path.dart' as p;

enum StorageMode { device, cloud }

class PhotoSync {
  static const local = 'local'; // device only, never pushed
  static const pending = 'pending';
  static const synced = 'synced';
  static const pendingDelete = 'pendingDelete';
}

String newPhotoId() {
  final r = Random.secure();
  return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${r.nextInt(0x7fffffff).toRadixString(36)}';
}

class SavedPhoto {
  final String photoId;
  final String userId;
  final String name;
  final String address;
  final double? latitude;
  final double? longitude;
  final String note;
  final String imagePath; // file on this device
  final StorageMode storage;
  final DateTime createdAt; // UTC
  final String syncStatus;

  const SavedPhoto({
    required this.photoId,
    required this.userId,
    required this.name,
    required this.address,
    this.latitude,
    this.longitude,
    this.note = '',
    required this.imagePath,
    required this.storage,
    required this.createdAt,
    required this.syncStatus,
  });

  SavedPhoto copyWith({String? imagePath, String? syncStatus}) => SavedPhoto(
        photoId: photoId,
        userId: userId,
        name: name,
        address: address,
        latitude: latitude,
        longitude: longitude,
        note: note,
        imagePath: imagePath ?? this.imagePath,
        storage: storage,
        createdAt: createdAt,
        syncStatus: syncStatus ?? this.syncStatus,
      );

  /// What goes to Firestore: details only, never the image file.
  Map<String, dynamic> toRemoteMap() => {
        'photoId': photoId,
        'userId': userId,
        'name': name,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'note': note,
        'imageFile': p.basename(imagePath),
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  Map<String, dynamic> toMap() => {
        'photoId': photoId,
        'userId': userId,
        'name': name,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'note': note,
        'imagePath': imagePath,
        'storage': storage.name,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'syncStatus': syncStatus,
      };

  factory SavedPhoto.fromMap(Map<String, dynamic> m) => SavedPhoto(
        photoId: m['photoId'] as String,
        userId: m['userId'] as String,
        name: m['name'] as String,
        address: (m['address'] as String?) ?? '',
        latitude: (m['latitude'] as num?)?.toDouble(),
        longitude: (m['longitude'] as num?)?.toDouble(),
        note: (m['note'] as String?) ?? '',
        imagePath: m['imagePath'] as String,
        storage: StorageMode.values.firstWhere(
          (s) => s.name == m['storage'],
          orElse: () => StorageMode.device,
        ),
        createdAt: DateTime.parse(m['createdAt'] as String).toUtc(),
        syncStatus: (m['syncStatus'] as String?) ?? PhotoSync.local,
      );
}