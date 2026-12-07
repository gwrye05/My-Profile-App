import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import '../domain/map_location.dart';

class LocationService {
  final Geocoding _geocoding = Geocoding();

  Future<Position> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationFailure('Location is turned off on this device.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationFailure('Location permission was denied.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationFailure(
          'Location permission is blocked. Enable it in device Settings.');
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  Future<({double lat, double lng})?> geocode(String address) async {
    final results = await _geocoding.locationFromAddress(address);
    if (results.isEmpty) return null;
    return (lat: results.first.latitude, lng: results.first.longitude);
  }

  Future<String> reverse(double lat, double lng) async {
    final marks = await _geocoding.placemarkFromCoordinates(lat, lng);
    if (marks.isEmpty) return '';
    final p = marks.first;
    final parts = <String>[
      p.street ?? '',
      p.locality ?? '',
      p.administrativeArea ?? '',
      p.postalCode ?? '',
    ].where((s) => s.isNotEmpty);
    return parts.join(', ');
  }
}