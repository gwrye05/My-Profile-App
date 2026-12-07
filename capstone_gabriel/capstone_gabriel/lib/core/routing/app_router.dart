import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/registration_screen.dart';
import '../../features/dashboard/presentation/home_screen.dart';
import '../../features/events/presentation/calendar_screen.dart';
import '../../features/events/presentation/event_form_screen.dart';
import '../../features/maps/presentation/map_screen.dart';
import '../widgets/placeholder_screen.dart';
import '../../features/dashboard/presentation/settings_screen.dart';
import '../../features/photos/presentation/places_screen.dart';
import '../../features/events/presentation/alarm_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/login', // first launch always starts at login
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      if (auth.isLoading) return null;
      final loggedIn = auth.valueOrNull != null;
      final onAuthPage = const ['/login', '/register', '/forgot']
          .contains(state.uri.path);
      if (!loggedIn && !onAuthPage) return '/login';
      if (loggedIn && onAuthPage) return '/today';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegistrationScreen()),
      GoRoute(path: '/forgot', builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(path: '/today', builder: (_, __) => const HomeScreen()),
      GoRoute(path: '/calendar', builder: (_, __) => const CalendarScreen()),
      GoRoute(path: '/map', builder: (_, __) => const MapScreen()),
            GoRoute(
        path: '/alarm',
        builder: (_, s) => s.extra is AlarmArgs
            ? AlarmScreen(args: s.extra as AlarmArgs)
            : const HomeScreen(),
      ),
      GoRoute(
        path: '/map/pick',
        builder: (_, __) => const MapScreen(pickMode: true),
      ),
            GoRoute(path: '/places', builder: (_, _) => const PlacesScreen()),
      GoRoute(
        path: '/settings',
        builder: (_, __) => const SettingsScreen(),
      ),
      // '/event/new' must stay above '/event/:id' or "new" is read as an id.
            GoRoute(
        path: '/event/new',
        builder: (_, s) {
          final q = s.uri.queryParameters;
          return EventFormScreen(
            initialDate: DateTime.tryParse(q['date'] ?? ''),
            initialTitle: q['title'],
            initialLocation: q['location'],
            initialLat: double.tryParse(q['lat'] ?? ''),
            initialLng: double.tryParse(q['lng'] ?? ''),
          );
        },
      ),
      GoRoute(
        path: '/event/:id',
        builder: (_, s) => EventFormScreen(eventId: s.pathParameters['id']),
      ),
    ],
  );
});