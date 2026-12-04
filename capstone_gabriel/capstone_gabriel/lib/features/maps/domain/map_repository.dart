import 'map_location.dart';

abstract class MapRepository {
  /// GPS position plus a best-effort street address.
  Future<MapLocation> currentLocation();

  /// Address or place text to coordinates; null when nothing matches.
  Future<MapLocation?> search(String query);

  /// Coordinates to a readable address (falls back to the coordinates).
  Future<MapLocation> describe(double latitude, double longitude);
}