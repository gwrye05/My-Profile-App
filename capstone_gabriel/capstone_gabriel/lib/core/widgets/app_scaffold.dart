import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/auth_providers.dart';
import 'app_drawer.dart';
import 'app_logo.dart';

class AppScaffold extends ConsumerWidget {
  final String title;
  final Widget body;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final bool showBottomNav;

  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.floatingActionButton,
    this.showBottomNav = true,
  });

  static const _tabs = ['/today', '/calendar', '/places', '/settings'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final username = ref.watch(displayNameProvider);
    final location = GoRouterState.of(context).uri.path;
    final tabIndex = _tabs.indexWhere(location.startsWith);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            const AppLogo(),
            const SizedBox(width: 8),
            Flexible(
              child: Text(title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        actions: [
          ...actions,
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: const Icon(Icons.person, size: 16),
              label: Text(username),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ), // the hamburger icon appears automatically because a drawer is set
      drawer: const AppDrawer(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640), // tablet-friendly
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: body,
            ),
          ),
        ),
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: showBottomNav
          ? NavigationBar(
              selectedIndex: tabIndex < 0 ? 0 : tabIndex,
              onDestinationSelected: (i) => context.go(_tabs[i]),
              destinations: const [
                NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Today'),
                NavigationDestination(
                    icon: Icon(Icons.calendar_today_outlined),
                    selectedIcon: Icon(Icons.calendar_today),
                    label: 'Calendar'),
                NavigationDestination(
                    icon: Icon(Icons.place_outlined),
                    selectedIcon: Icon(Icons.place),
                    label: 'Places'),
                NavigationDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings),
                    label: 'Settings'),
              ],
            )
          : null,
    );
  }
}