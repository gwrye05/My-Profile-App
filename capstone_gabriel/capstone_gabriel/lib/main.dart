import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/config_provider.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final config = await loadAppConfig();

  runApp(ProviderScope(
    overrides: [appConfigProvider.overrideWithValue(config)],
    child: const CampusDayApp(),
  ));
}

class CampusDayApp extends ConsumerWidget {
  const CampusDayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: ref.watch(appConfigProvider).appName,
      theme: buildTheme(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}