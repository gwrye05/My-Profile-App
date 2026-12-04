import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/location_service.dart';
import '../data/map_repository_impl.dart';
import '../domain/map_repository.dart';

final mapRepositoryProvider = Provider<MapRepository>(
  (ref) => MapRepositoryImpl(LocationService()),
);