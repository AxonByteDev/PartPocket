import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/app.dart';
import 'package:partpocket/core/api/api_cache.dart';
import 'package:partpocket/core/api/api_providers.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/auth/credentials.dart';
import 'package:partpocket/core/auth/session_controller.dart';
import 'package:partpocket/core/auth/session_store.dart';
import 'package:partpocket/core/config/server_profile.dart';
import 'package:partpocket/features/parts/presentation/part_detail_screen.dart';
import 'package:partpocket/features/parts/presentation/parts_search_screen.dart';

import '../helpers/fake_http.dart';
import '../helpers/fixtures.dart';

void main() {
  late FakeAdapter http;
  final base = Uri.parse('https://parts.example.com');

  Future<void> pumpLoggedIn(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localeTestValue = const Locale('de');
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final store = MemorySessionStore()
      ..session = Session(
        profile: ServerProfile(id: 'x', baseUrl: base, userName: 'admin'),
        credentials: const ApiTokenCredentials('tcp_test'),
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStoreProvider.overrideWithValue(store),
          apiCacheFactoryProvider.overrideWithValue((_) => MemoryApiCache()),
          authenticatedDioProvider.overrideWithValue(
            createDio(baseUrl: base, adapter: http),
          ),
        ],
        child: const PartPocketApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    http = FakeAdapter();
    final p226 = fixture('part_226.json') as Map<String, dynamic>;
    http.onJson('GET', '/api/parts', 200, [p226]);
    http.onJson('GET', '/api/parts/226', 200, p226);
    http.onJson('GET', '/api/part_lots/221', 200, fixture('part_lot_221.json'));
  });

  testWidgets('Liste → Detail → Entnehmen', (tester) async {
    await pumpLoggedIn(tester);

    // Startseite = Bauteilsuche mit Navigationsleiste
    expect(find.byType(PartsSearchScreen), findsOneWidget);
    expect(find.text('Scannen'), findsOneWidget);
    final title = find.text('D1 Mini NodeMcu mit ESP8266-12F mit USB-C');
    expect(title, findsOneWidget);

    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(find.byType(PartDetailScreen), findsOneWidget);
    expect(find.text('SB4'), findsOneWidget);
    expect(find.text('Abmessungen'), findsOneWidget);
    expect(find.text('25 x 35 x 6 mm'), findsOneWidget);

    var patched = false;
    http.on('PATCH', '/api/part_lots/221', (req) async {
      final body = req.data is String
          ? jsonDecode(req.data as String)
          : req.data;
      expect(body, {'amount': 2.0});
      expect(req.queryParameters['_comment'], 'Test');
      patched = true;
      return FakeResponse(200, {
        ...fixture('part_lot_221.json') as Map<String, dynamic>,
        'amount': 2,
      });
    });

    await tester.tap(find.text('Entnehmen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Entnehmen – SB4'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Kommentar (optional)'),
      'Test',
    );
    await tester.tap(find.byKey(const Key('stock.submit')));
    await tester.pumpAndSettle();

    expect(patched, isTrue);
    expect(find.text('Bestand aktualisiert: 2'), findsOneWidget);
  });

  testWidgets('Entnehmen von mehr als vorhanden zeigt Fehler', (tester) async {
    await pumpLoggedIn(tester);
    await tester.tap(find.text('D1 Mini NodeMcu mit ESP8266-12F mit USB-C'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entnehmen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('stock.amount')), '5');
    await tester.tap(find.byKey(const Key('stock.submit')));
    await tester.pumpAndSettle();
    expect(find.text('Nicht genug Bestand (verfügbar: 3).'), findsOneWidget);
    expect(http.requests.where((r) => r.method == 'PATCH'), isEmpty);
  });

  testWidgets('Detailansicht zeigt Einkauf, Details und Kommentar-Links', (
    tester,
  ) async {
    final p1 = fixture('part_1.json') as Map<String, dynamic>;
    http.onJson('GET', '/api/parts', 200, [p1]);
    http.onJson('GET', '/api/parts/1', 200, {
      ...p1,
      'comment': 'Quelle: https://example.com/x',
      'tags': 'smd,1206',
      'manufacturing_status': 'active',
    });
    http.onJson('GET', '/api/info', 200, {
      'version': '2.15.0',
      'title': 'P',
      'base_currency': 'EUR',
    });
    await pumpLoggedIn(tester);
    await tester.tap(find.text('RC1206FR-070RL'));
    await tester.pumpAndSettle();

    expect(find.text('Aktiv'), findsOneWidget);
    expect(find.text('Mouser'), findsOneWidget);
    expect(find.text('Bestellnr. 603-RC1206FR-070RL'), findsOneWidget);
    // einheitlich 3 Nachkommastellen (intl setzt ein geschütztes Leerzeichen)
    expect(find.text('0,095\u00A0€'), findsOneWidget);
    expect(find.text('0,010\u00A0€'), findsOneWidget);

    final detailScroll = find
        .descendant(
          of: find.byType(PartDetailScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Part-DB-ID'),
      300,
      scrollable: detailScroll,
    );
    expect(find.text('Gewicht'), findsOneWidget);
    expect(find.text('0,016 g'), findsOneWidget);
    expect(find.text('Infoquelle'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Kommentar'),
      300,
      scrollable: detailScroll,
    );
    expect(find.text('smd'), findsOneWidget);
    expect(
      find.textContaining('https://example.com/x', findRichText: true),
      findsOneWidget,
    );
  });
}
