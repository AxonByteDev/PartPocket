import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/auth/presentation/token_scan_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../auth/session_controller.dart';

/// Brücke zwischen Riverpod-Sitzungszustand und go_router-Refresh.
class _SessionListenable extends ChangeNotifier {
  _SessionListenable(Ref ref) {
    ref.listen(sessionControllerProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _SessionListenable(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionControllerProvider);
      if (session.isLoading) return '/splash';
      final loggedIn = session.value?.isLoggedIn ?? false;
      final loc = state.matchedLocation;
      final inAuth = loc.startsWith('/onboarding') || loc.startsWith('/login');

      if (!loggedIn) return inAuth ? null : '/onboarding';
      if (inAuth || loc == '/splash') return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
        routes: [
          GoRoute(path: 'scan', builder: (_, _) => const TokenScanScreen()),
        ],
      ),
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
    ],
  );
});
