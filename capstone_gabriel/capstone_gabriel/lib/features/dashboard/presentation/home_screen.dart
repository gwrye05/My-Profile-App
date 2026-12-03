import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/auth_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final username = ref.watch(displayNameProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Today')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Welcome, $username'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.read(authControllerProvider).signOut(),
              child: const Text('Log out'),
            ),
          ],
        ),
      ),
    );
  }
}