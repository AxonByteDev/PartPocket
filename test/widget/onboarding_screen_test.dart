import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/app.dart';
import 'package:partpocket/core/api/api_providers.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/auth/session_controller.dart';
import 'package:partpocket/features/auth/presentation/onboarding_screen.dart';

import '../helpers/fake_http.dart';
import '../features/auth/oauth_metadata_test.dart' show realMetadata;

void main() {
  late FakeAdapter http;

  Future<void> pumpApp(WidgetTester tester) async {
    tester.platformDispatcher.localeTestValue = const Locale('de');
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStoreProvider.overrideWithValue(MemorySessionStore()),
          plainDioProvider.overrideWithValue(createDio(adapter: http)),
        ],
        child: const PartPocketApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() => http = FakeAdapter());

  testWidgets('zeigt Onboarding, wenn nicht angemeldet', (tester) async {
    await pumpApp(tester);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Mit deiner Part-DB verbinden'), findsOneWidget);
  });

  testWidgets('leere Eingabe zeigt Fehlermeldung', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(OnboardingScreen.connectButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Bitte gib eine Server-Adresse ein.'), findsOneWidget);
  });

  testWidgets('http:// wird abgelehnt', (tester) async {
    await pumpApp(tester);
    await tester.enterText(
      find.byKey(OnboardingScreen.serverFieldKey),
      'http://parts.example.com',
    );
    await tester.tap(find.byKey(OnboardingScreen.connectButtonKey));
    await tester.pumpAndSettle();
    expect(find.textContaining('nur HTTPS'), findsOneWidget);
    expect(http.requests, isEmpty);
  });

  testWidgets('keine Part-DB unter der Adresse', (tester) async {
    await pumpApp(tester);
    await tester.enterText(
      find.byKey(OnboardingScreen.serverFieldKey),
      'example.com',
    );
    await tester.tap(find.byKey(OnboardingScreen.connectButtonKey));
    await tester.pumpAndSettle();
    expect(find.textContaining('keine Part-DB-Instanz'), findsOneWidget);
  });

  testWidgets('gültiger Server führt zur Anmeldung mit OAuth-Button', (
    tester,
  ) async {
    http.onJson('GET', '/api/info', 401, {'title': 'Unauthorized'});
    http.onJson(
      'GET',
      '/.well-known/oauth-authorization-server',
      200,
      realMetadata,
    );

    await pumpApp(tester);
    await tester.enterText(
      find.byKey(OnboardingScreen.serverFieldKey),
      'parts.example.com/',
    );
    await tester.tap(find.byKey(OnboardingScreen.connectButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Mit Part-DB anmelden'), findsOneWidget);
    expect(find.text('parts.example.com'), findsOneWidget);
    // http://-Metadaten -> Hinweis für Admins
    expect(find.textContaining('TRUSTED_PROXIES'), findsOneWidget);
    expect(
      http.requests.first.uri.toString(),
      startsWith('https://parts.example.com/'),
    );
  });

  testWidgets('Server ohne OAuth zeigt API-Token-Formular', (tester) async {
    http.onJson('GET', '/api/info', 401, {'title': 'Unauthorized'});
    await pumpApp(tester);
    await tester.enterText(
      find.byKey(OnboardingScreen.serverFieldKey),
      'parts.example.com',
    );
    await tester.tap(find.byKey(OnboardingScreen.connectButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Mit API-Token anmelden'), findsOneWidget);
    expect(find.text('QR-Code scannen'), findsOneWidget);
  });
}
