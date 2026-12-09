import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/parts/application/parts_providers.dart';
import '../../features/parts/presentation/entity_picker_sheet.dart';
import '../../features/projects/application/projects_providers.dart';
import '../../l10n/app_localizations.dart';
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
  BuildContext? rootContext() =>
      router.routerDelegate.navigatorKey.currentContext;
  var number = 0;
  Future<void> step(String name, FutureOr<void> Function() action) async {
    await action();
    // Für tool/take_screenshots.sh: Seite steht, jetzt fotografieren.
    number++;
    // ignore: avoid_print
    print('SCREENSHOT_TOUR $number $name');
    await Future<void>.delayed(const Duration(seconds: screenshotStepSeconds));
  }

  // Erste Seite etwas länger (App-Start).
  await Future<void>.delayed(const Duration(seconds: 6));
  await step('bauteile', () => router.go('/parts'));
  await step('detail', () => router.go('/parts/1'));
  await step('anbieter', () => router.go('/parts/new?q=LM358'));
  await step('projekt', () async {
    router.go('/projects/1');
    // Einige Positionen abhaken, damit der Fortschritt sichtbar ist.
    final build = container.read(projectBuildProvider(1).notifier);
    await container.read(projectBuildProvider(1).future);
    for (final id in [1, 2, 6]) {
      build.setPicked(id, true);
    }
  });
  await step('inventur', () => router.go('/inventory'));
  await step('filter', () async {
    router.go('/parts');
    await Future<void>.delayed(const Duration(seconds: 1));
    final context = rootContext();
    if (context != null && context.mounted) {
      final locations = await container.read(storageLocationsProvider.future);
      if (!context.mounted) return;
      // Auswahl „Fach 1“: der Weg dorthin ist aufgeklappt.
      unawaited(
        showEntityPicker(
          context,
          title: AppLocalizations.of(context).filterLocation,
          provider: storageLocationsProvider,
          selected: locations.where((e) => e.id == 3).firstOrNull,
        ),
      );
    }
  });
  await step('einkauf', () {
    final context = rootContext();
    if (context != null) Navigator.of(context).maybePop();
    router.go('/parts/shopping');
  });
  await step('datenblatt', () {
    final context = rootContext();
    if (context != null) {
      showDocumentViewer(
        context,
        DemoServer.baseUrl.resolve('/media/demo/Schematic.pdf'),
        title: 'NE555',
      );
    }
  });
}
