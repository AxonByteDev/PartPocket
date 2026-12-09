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

  Future<void> pumpLoggedIn(
    WidgetTester tester, {
    String? serverVersion,
  }) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localeTestValue = const Locale('de');
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final store = MemorySessionStore()
      ..session = Session(
        profile: ServerProfile(
          id: 'x',
          baseUrl: base,
          userName: 'admin',
          serverVersion: serverVersion,
        ),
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

  testWidgets('Entnehmen auf 0 bietet an, den leeren Bestand zu entfernen', (
    tester,
  ) async {
    await pumpLoggedIn(tester);
    await tester.tap(find.text('D1 Mini NodeMcu mit ESP8266-12F mit USB-C'));
    await tester.pumpAndSettle();

    final p226 = fixture('part_226.json') as Map<String, dynamic>;
    final emptyLot = {
      ...fixture('part_lot_221.json') as Map<String, dynamic>,
      'amount': 0,
    };
    // Vor dem Entnehmen 3 Stück, danach leer.
    var lotAmount = 3;
    http.on('PATCH', '/api/part_lots/221', (_) async {
      lotAmount = 0;
      return FakeResponse(200, emptyLot);
    });
    // Nach der Änderung liefert der Server den leeren Bestand.
    http.onJson('GET', '/api/parts/226', 200, {
      ...p226,
      'partLots': [
        for (final l in p226['partLots'] as List)
          {...(l as Map<String, dynamic>), 'amount': 0},
      ],
    });
    http.on(
      'GET',
      '/api/part_lots/221',
      (_) async => FakeResponse(200, {...emptyLot, 'amount': lotAmount}),
    );
    var deleted = false;
    http.on('DELETE', '/api/part_lots/221', (_) async {
      deleted = true;
      return FakeResponse(204);
    });

    await tester.tap(find.text('Entnehmen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('stock.amount')), '3');
    await tester.tap(find.byKey(const Key('stock.submit')));
    await tester.pumpAndSettle();

    expect(find.text('Bestand ist jetzt leer – entfernen?'), findsOneWidget);
    expect(find.text('Behalten'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lot.delete.confirm')));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
  });

  testWidgets('leeren Bestand behalten: nichts wird gelöscht', (tester) async {
    await pumpLoggedIn(tester);
    await tester.tap(find.text('D1 Mini NodeMcu mit ESP8266-12F mit USB-C'));
    await tester.pumpAndSettle();
    final p226 = fixture('part_226.json') as Map<String, dynamic>;
    http.onJson('PATCH', '/api/part_lots/221', 200, {
      ...fixture('part_lot_221.json') as Map<String, dynamic>,
      'amount': 0,
    });
    http.onJson('GET', '/api/parts/226', 200, {
      ...p226,
      'partLots': [
        for (final l in p226['partLots'] as List)
          {...(l as Map<String, dynamic>), 'amount': 0},
      ],
    });
    await tester.tap(find.text('Entnehmen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('stock.amount')), '3');
    await tester.tap(find.byKey(const Key('stock.submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lot.delete.cancel')));
    await tester.pumpAndSettle();
    expect(http.requests.where((r) => r.method == 'DELETE'), isEmpty);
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

  group('Bauteil aus Anbieterdaten', () {
    testWidgets('erst ab Part-DB 2.21.0 sichtbar', (tester) async {
      await pumpLoggedIn(tester, serverVersion: '2.15.0');
      expect(find.byKey(const Key('parts.newFromProvider')), findsNothing);
    });

    testWidgets('suchen, Kategorie vorgeschlagen, anlegen, Bauteil öffnen', (
      tester,
    ) async {
      http.on('POST', '/api/info_providers/search', (req) async {
        // Aktive Anbieter werden immer mitgegeben.
        final body = req.data is String
            ? jsonDecode(req.data as String)
            : req.data;
        expect(body, {
          'keyword': 'RP2040',
          'providers': ['lcsc'],
        });
        return FakeResponse(201, [
          {
            'provider_key': 'lcsc',
            'provider_id': 'C2040',
            'name': 'RP2040',
            'description': 'Mikrocontroller',
            'manufacturer': 'Raspberry Pi',
            'mpn': 'RP2040',
            'category': 'Embedded > Microcontrollers',
          },
        ]);
      });
      http.onJson('GET', '/api/info_providers', 200, [
        {'key': 'lcsc', 'name': 'LCSC'},
      ]);
      http.onJson('GET', '/api/categories', 200, [
        {'id': 7, 'name': 'Microcontrollers', 'full_path': 'Microcontrollers'},
      ]);
      Object? created;
      http.on('POST', '/api/info_providers/create_part', (req) async {
        created = req.data is String
            ? jsonDecode(req.data as String)
            : req.data;
        return FakeResponse(200, {'status': 'created', 'part_id': 226});
      });

      await pumpLoggedIn(tester, serverVersion: '2.21.3');
      await tester.tap(find.byKey(const Key('parts.newFromProvider')));
      await tester.pumpAndSettle();
      expect(find.text('LCSC'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('providerImport.search')),
        'RP2040',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('providerImport.result.0')));
      await tester.pumpAndSettle();

      // Kategorie aus „Embedded > Microcontrollers“ vorgeschlagen
      expect(find.text('Microcontrollers'), findsOneWidget);
      await tester.tap(find.byKey(const Key('providerImport.create')));
      await tester.pumpAndSettle();

      expect(created, {
        'provider_key': 'lcsc',
        'provider_id': 'C2040',
        'category_id': 7,
      });
      expect(find.byType(PartDetailScreen), findsOneWidget);
      expect(find.text('Bauteil angelegt'), findsOneWidget);
    });
  });

  testWidgets('Hinweis, wenn Part-DB aktualisiert wurde', (tester) async {
    http.onJson('GET', '/api/info', 200, {
      'version': '2.21.3',
      'title': 'Part-DB',
    });
    await pumpLoggedIn(tester, serverVersion: '2.15.0');
    expect(
      find.text('Part-DB wurde auf 2.21.3 aktualisiert (vorher 2.15.0).'),
      findsOneWidget,
    );
    // Danach steht die neue Version im Konto, und die neue Funktion ist da.
    expect(find.byKey(const Key('parts.newFromProvider')), findsOneWidget);
  });

  testWidgets('Anbieter-Auswahl bleibt beim erneuten Öffnen erhalten', (
    tester,
  ) async {
    http.onJson('GET', '/api/info_providers', 200, [
      {'key': 'mouser', 'name': 'Mouser'},
      {'key': 'tme', 'name': 'TME'},
    ]);
    final searched = <Object?>[];
    http.on('POST', '/api/info_providers/search', (req) async {
      searched.add(
        (req.data is String ? jsonDecode(req.data as String) : req.data) as Map,
      );
      return FakeResponse(201, []);
    });
    await pumpLoggedIn(tester, serverVersion: '2.21.3');
    await tester.tap(find.byKey(const Key('parts.newFromProvider')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('providerImport.provider.tme')));
    await tester.pumpAndSettle();
    // Seite verlassen und erneut öffnen
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('parts.newFromProvider')));
    await tester.pumpAndSettle();
    final tme = tester.widget<FilterChip>(
      find.byKey(const Key('providerImport.provider.tme')),
    );
    expect(tme.selected, isFalse);
    await tester.enterText(
      find.byKey(const Key('providerImport.search')),
      'X1',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(searched, [
      {
        'keyword': 'X1',
        'providers': ['mouser'],
      },
    ]);
  });

  testWidgets('Bauteil löschen: Bestätigung, DELETE, zurück zur Liste', (
    tester,
  ) async {
    var deleted = false;
    http.on('DELETE', '/api/parts/226', (_) async {
      deleted = true;
      return FakeResponse(204);
    });
    await pumpLoggedIn(tester);
    const name = 'D1 Mini NodeMcu mit ESP8266-12F mit USB-C';
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('part.more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('part.delete')));
    await tester.pumpAndSettle();
    expect(find.text('Bauteil löschen?'), findsOneWidget);
    expect(find.textContaining('Es sind noch 1 Bestand'), findsOneWidget);
    await tester.tap(find.byKey(const Key('part.delete.confirm')));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
    expect(find.byType(PartDetailScreen), findsNothing);
    expect(find.text('„$name“ gelöscht'), findsOneWidget);
    // aus der Trefferliste entfernt
    expect(find.text(name), findsNothing);
  });
}
