import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/demo/screenshot_tour.dart';

void main() {
  final container = ProviderContainer();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const PartPocketApp(),
    ),
  );
  if (screenshotTour) runScreenshotTour(container);
}
