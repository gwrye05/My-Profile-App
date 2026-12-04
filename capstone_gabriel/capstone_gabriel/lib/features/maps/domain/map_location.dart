class MapLocation {
  final String label;
  final String address;
  final double latitude;
  final double longitude;
  const MapLocation({
    required this.label,
    required this.address,
    required this.latitude,
    required this.longitude,
  });
}

class LocationFailure implements Exception {
  final String message;
  const LocationFailure(this.message);
  @override
  String toString() => message;
}