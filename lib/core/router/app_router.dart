import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../features/account/presentation/account_screen.dart';
import '../../features/account/presentation/server_info_watcher.dart';
import '../demo/screenshot_tour.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/auth/presentation/token_scan_screen.dart';
import '../../features/inventory/presentation/inventory_screen.dart';
import '../../features/parts/presentation/part_detail_screen.dart';
import '../../features/parts/presentation/parts_search_screen.dart';
import '../../features/parts/presentation/provider_import_screen.dart';
import '../../features/projects/presentation/project_build_screen.dart';
import '../../features/projects/presentation/projects_screen.dart';
import '../../features/scanner/presentation/scan_screen.dart';
import '../../features/shopping/presentation/shopping_list_screen.dart';
import '../../l10n/app_localizations.dart';
import '../api/api_providers.dart';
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
    initialLocation: '/parts',
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionControllerProvider);
      final loc = state.matchedLocation;
      if (session.isLoading) {
        // Ursprüngliches Ziel merken, damit es nach dem Laden erhalten bleibt.
        return loc == '/splash'
            ? null
            : Uri(
                path: '/splash',
                queryParameters: {'from': state.uri.toString()},
              ).toString();
      }
      final loggedIn = session.value?.isLoggedIn ?? false;
      final inAuth = loc.startsWith('/onboarding') || loc.startsWith('/login');

      if (!loggedIn) return inAuth ? null : '/onboarding';
      if (loc == '/splash') {
        final from = state.uri.queryParameters['from'];
        final valid =
            from != null &&
            from.startsWith('/') &&
            !from.startsWith('/splash') &&
            !from.startsWith('/onboarding') &&
            !from.startsWith('/login') &&
            from != '/';
        return valid ? from : '/parts';
      }
      if (inAuth && ref.read(addServerModeProvider)) return null;
      if (inAuth || loc == '/') return '/parts';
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
      ShellRoute(
        builder: (context, state, child) => ServerInfoWatcher(
          child: _MainShell(location: state.matchedLocation, child: child),
        ),
        routes: [
          GoRoute(
            path: '/parts',
            builder: (_, _) => const PartsSearchScreen(),
            routes: [
              GoRoute(
                path: 'shopping',
                builder: (_, _) => const ShoppingListScreen(),
              ),
              // Vor ':id', sonst würde „new“ als ID gelesen.
              GoRoute(
                path: 'new',
                builder: (_, state) => ProviderImportScreen(
                  initialKeyword: state.uri.queryParameters['q'],
                ),
              ),
              GoRoute(
                path: ':id',
                builder: (_, state) => PartDetailScreen(
                  partId: int.parse(state.pathParameters['id']!),
                  highlightLotId: int.tryParse(
                    state.uri.queryParameters['lot'] ?? '',
                  ),
                ),
              ),
            ],
          ),
          // Eigene Route (nicht IndexedStack), damit die Kamera nur läuft,
          // solange der Scan-Tab sichtbar ist.
          GoRoute(
            path: '/projects',
            builder: (_, _) => const ProjectsScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => ProjectBuildScreen(
                  projectId: int.parse(state.pathParameters['id']!),
                ),
              ),
            ],
          ),
          GoRoute(path: '/scan', builder: (_, _) => const ScanScreen()),
          GoRoute(
            path: '/inventory',
            builder: (_, _) => const InventoryScreen(),
          ),
          GoRoute(path: '/account', builder: (_, _) => const AccountScreen()),
        ],
      ),
    ],
  );
});

class _MainShell extends ConsumerWidget {
  const _MainShell({required this.location, required this.child});

  final String location;
  final Widget child;

  static const _tabs = [
    '/parts',
    '/projects',
    '/scan',
    '/inventory',
    '/account',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final offline = ref.watch(offlineStatusProvider);
    // Für Store-Screenshots ohne Demo-Leiste.
    final demo = ref.watch(isDemoProvider) && !screenshotTour;
    final index = _tabs
        .indexWhere(location.startsWith)
        .clamp(0, _tabs.length - 1);
    return Scaffold(
      body: offline == null && !demo
          ? child
          : Column(
              children: [
                if (offline != null)
                  _OfflineBar(cachedAt: offline)
                else
                  const _DemoBar(),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: child,
                  ),
                ),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => context.go(_tabs[i]),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.search),
            label: l.navParts,
          ),
          NavigationDestination(
            icon: const Icon(Icons.developer_board_outlined),
            selectedIcon: const Icon(Icons.developer_board),
            label: l.navProjects,
          ),
          NavigationDestination(
            icon: const Icon(Icons.qr_code_scanner),
            label: l.navScan,
          ),
          NavigationDestination(
            icon: const Icon(Icons.fact_check_outlined),
            selectedIcon: const Icon(Icons.fact_check),
            label: l.navInventory,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l.navAccount,
          ),
        ],
      ),
    );
  }
}

class _OfflineBar extends StatelessWidget {
  const _OfflineBar({required this.cachedAt});
  final DateTime cachedAt;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Material(
      color: scheme.tertiaryContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Icon(
                Icons.cloud_off,
                size: 18,
                color: scheme.onTertiaryContainer,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.offlineBanner(
                    DateFormat.yMd(locale).add_Hm().format(cachedAt.toLocal()),
                  ),
                  key: const Key('offline.banner'),
                  style: TextStyle(color: scheme.onTertiaryContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoBar extends StatelessWidget {
  const _DemoBar();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.secondaryContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Icon(
                Icons.science_outlined,
                size: 18,
                color: scheme.onSecondaryContainer,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.demoBanner,
                  key: const Key('demo.banner'),
                  style: TextStyle(color: scheme.onSecondaryContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
