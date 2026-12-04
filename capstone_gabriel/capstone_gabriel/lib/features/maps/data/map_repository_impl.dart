import '../domain/map_location.dart';
import '../domain/map_repository.dart';
import 'location_service.dart';

class MapRepositoryImpl implements MapRepository {
  final LocationService _service;
  MapRepositoryImpl(this._service);

  @override
  Future<MapLocation> currentLocation() async {
    try {
      final p = await _service.currentPosition();
      return describe(p.latitude, p.longitude, label: 'My location');
    } on LocationFailure {
      rethrow;
    } catch (_) {
      throw const LocationFailure('Could not get a GPS fix. Try again.');
    }
  }

  @override
  Future<MapLocation?> search(String query) async {
    try {
      final hit = await _service.geocode(query);
      if (hit == null) return null;
      return MapLocation(
        label: query.trim(),
        address: query.trim(),
        latitude: hit.lat,
        longitude: hit.lng,
      );
    } catch (_) {
      return null; // no match, or offline
    }
  }

  @override
  Future<MapLocation> describe(double latitude, double longitude,
      {String label = 'Dropped pin'}) async {
    var address = '';
    try {
      address = await _service.reverse(latitude, longitude);
    } catch (_) {}
    if (address.isEmpty) {
      address = '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
    }
    return MapLocation(
      label: label,
      address: address,
      latitude: latitude,
      longitude: longitude,
    );
  }
}