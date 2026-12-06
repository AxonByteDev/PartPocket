import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/projects/application/projects_providers.dart';
import '../auth/session_controller.dart';
import '../router/app_router.dart';
import '../ui/document_viewer.dart';
import 'demo_server.dart';

/// Nur für App-Store-Screenshots: `--dart-define=SCREENSHOT_TOUR=true`.
/// Startet die Demo und zeigt nacheinander die wichtigsten Seiten. In
/// normalen Builds ist das abgeschaltet und wird wegoptimiert.
const screenshotTour = bool.fromEnvironment('SCREENSHOT_TOUR');

/// Sekunden je Seite.
const screenshotStepSeconds = 8;

Future<void> runScreenshotTour(ProviderContainer container) async {
  if (!screenshotTour) return;
  await container.read(sessionControllerProvider.future);
  container.read(sessionControllerProvider.notifier).startDemo();
  final router = container.read(appRouterProvider);
  Future<void> step(FutureOr<void> Function() action) async {
    await action();
    await Future<void>.delayed(const Duration(seconds: screenshotStepSeconds));
  }

  // Erste Seite etwas länger (App-Start).
  await Future<void>.delayed(const Duration(seconds: 6));
  await step(() => router.go('/parts'));
  await step(() => router.go('/parts/1'));
  await step(() async {
    router.go('/projects/1');
    // Einige Positionen abhaken, damit der Fortschritt sichtbar ist.
    final build = container.read(projectBuildProvider(1).notifier);
    await container.read(projectBuildProvider(1).future);
    for (final id in [1, 2, 6]) {
      build.setPicked(id, true);
    }
  });
  await step(() => router.go('/inventory'));
  await step(() => router.go('/parts/shopping'));
  await step(() {
    final context = router.routerDelegate.navigatorKey.currentContext;
    if (context != null) {
      showDocumentViewer(
        context,
        DemoServer.baseUrl.resolve('/media/demo/Schematic.pdf'),
        title: 'NE555',
      );
    }
  });
}
