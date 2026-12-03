import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_config.dart';

/// Overridden in main() with the loaded config.
final appConfigProvider = Provider<AppConfig>(
  (ref) => throw UnimplementedError('appConfigProvider must be overridden'),
);

Future<AppConfig> loadAppConfig() async {
  final raw = await rootBundle.loadString('assets/config/app_config.json');
  return AppConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}