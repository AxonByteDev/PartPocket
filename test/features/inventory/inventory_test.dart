import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/ui/code_scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:partpocket/app.dart';
import 'package:partpocket/core/api/api_cache.dart';
import 'package:partpocket/core/api/api_providers.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/models/part.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/core/auth/credentials.dart';
import 'package:partpocket/core/auth/session_controller.dart';
import 'package:partpocket/core/auth/session_store.dart';
import 'package:partpocket/core/config/server_profile.dart';
import 'package:partpocket/core/router/app_router.dart';
import 'package:partpocket/core/ui/image_viewer.dart';
import 'package:partpocket/features/inventory/application/inventory_controller.dart';
import 'package:partpocket/features/inventory/data/inventory_repository.dart';

import '../../helpers/fake_http.dart';

class MemoryInventoryStore implements InventoryStore {
  final Map<String, DateTime> starts = {};
  @override
  Future<DateTime?> loadFullInventoryStart(String profileId) async =>
      starts[profileId];
  @override
  Future<void> saveFullInventoryStart(
    String profileId,
    DateTime? start,
  ) async =>
      start == null ? starts.remove(profileId) : starts[profileId] = start;
}

const _root = EntityRef(id: 1, name: 'Werkstatt', fullPath: 'Werkstatt');
const _boxA = EntityRef(id: 2, name: 'A', fullPath: 'Werkstatt → A');
const _boxB = EntityRef(id: 3, name: 'B', fullPath: 'Werkstatt → B');
const _other = EntityRef(id: 4, name: 'Werkstatt2', fullPath: 'Werkstatt2');

PartLot _lot(
  int id,
  EntityRef loc,
  String part, {
  DateTime? counted,
  double amount = 5,
}) => PartLot(
  id: id,
  amount: amount,
  storageLocation: loc,
  part: EntityRef(id: id * 10, name: part, fullPath: part),
  lastStocktakeAt: counted,
);

Map<String, dynamic> _lotJson(
  int id,
  String loc,
  String part, {
  String? counted,
  double amount = 5,
}) => {
  'id': id,
  'amount': amount,
  'instock_unknown': false,
  'storage_location': {'id': id, 'name': loc, 'full_path': 'Werkstatt → $loc'},
  'part': {'id': id * 10, 'name': part},
  'last_stocktake_at': ?counted,
};

void main() {
  group('Sortierung und Filter', () {
    final lots = [
      _lot(1, _boxB, 'Widerstand', counted: DateTime.utc(2026, 3)),
      _lot(2, _boxA, 'Kondensator', counted: DateTime.utc(2025, 1)),
      _lot(3, _boxB, 'Diode'),
      _lot(4, _boxA, 'LED'),
      _lot(5, _other, 'Schraube', counted: DateTime.utc(2026, 1)),
    ];

    test('Stichprobe: nie gezählt zuerst, dann älteste Zählung', () {
      expect(sortForSpotCheck(lots).map((l) => l.id), [4, 3, 2, 5, 1]);
    });

    test('Vollinventur: nach Lagerort, dann Name', () {
      expect(sortForFullInventory(lots).map((l) => l.id), [2, 4, 3, 1, 5]);
    });

    test('Lagerort inkl. Unterorte, aber kein Namens-Präfix', () {
      expect(lots.where((l) => isInLocation(l, _root)).map((l) => l.id), [
        1,
        2,
        3,
        4,
      ]);
      expect(lots.where((l) => isInLocation(l, _boxA)).map((l) => l.id), [
        2,
        4,
      ]);
    });

    test('Zustand Vollinventur: gezählte ausblenden und zählen', () {
      final start = DateTime.utc(2026, 2);
      final s = InventoryState(lots: lots, fullStart: start, location: _root);
      expect(s.totalInScope, 4);
      expect(s.countedInScope, 1); // nur Lot 1 (März 2026)
      expect(s.visible.map((l) => l.id), [2, 4, 3]);
      expect(
        InventoryState(lots: lots, fullStart: start, showCounted: true).visible,
        hasLength(5),
      );
    });
  });

  group('Zählung über die API', () {
    test('PATCH setzt Menge, unbekannt=false und Zähldatum', () async {
      final http = FakeAdapter();
      late Map<String, dynamic> body;
      late RequestOptions request;
      http.on('PATCH', '/api/part_lots/7', (req) async {
        request = req;
        body =
            (req.data is String ? jsonDecode(req.data as String) : req.data)
                as Map<String, dynamic>;
        return FakeResponse(200, {
          'id': 7,
          'amount': 3,
          'instock_unknown': false,
          'last_stocktake_at': '2026-12-05T10:00:00+00:00',
        });
      });
      final repo = InventoryRepository(
        PartDbApi(
          createDio(
            baseUrl: Uri.parse('https://parts.example.com'),
            adapter: http,
          ),
        ),
        MemoryInventoryStore(),
      );
      final before = _lot(7, _boxA, 'LED');
      final after = await repo.count(
        before,
        3,
        comment: 'Inventur',
        at: DateTime.utc(2026, 12, 5, 10),
      );

      expect(body, {
        'amount': 3.0,
        'instock_unknown': false,
        'last_stocktake_at': '2026-12-05T10:00:00.000Z',
      });
      expect(request.contentType, 'application/merge-patch+json');
      expect(request.queryParameters['_comment'], 'Inventur');
      expect(after.amount, 3);
      expect(after.lastStocktakeAt, DateTime.utc(2026, 12, 5, 10));
      // Felder, die der Server nicht liefert, bleiben erhalten
      expect(after.part!.name, 'LED');
      expect(after.storageLocation, _boxA);
    });

    test('negative Menge wird abgelehnt', () {
      final repo = InventoryRepository(
        PartDbApi(createDio(baseUrl: Uri.parse('https://x.example'))),
        MemoryInventoryStore(),
      );
      expect(() => repo.count(_lot(1, _boxA, 'X'), -1), throwsArgumentError);
    });
  });

  testWidgets('Inventur-Tab: Vollinventur starten, zählen, Fortschritt', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('de');
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final http = FakeAdapter();
    final base = Uri.parse('https://parts.example.com');
    http.onJson('GET', '/api/parts', 200, []);
    http.onJson('GET', '/api/part_lots', 200, [
      _lotJson(1, 'A', 'Kondensator', counted: '2025-01-01T00:00:00+00:00'),
      _lotJson(2, 'B', 'Diode'),
    ]);
    http.on('PATCH', '/api/part_lots/2', (req) async {
      final body =
          (req.data is String ? jsonDecode(req.data as String) : req.data)
              as Map;
      return FakeResponse(200, {
        ..._lotJson(
          2,
          'B',
          'Diode',
          amount: (body['amount'] as num).toDouble(),
        ),
        'last_stocktake_at': body['last_stocktake_at'],
      });
    });

    final store = MemorySessionStore()
      ..session = Session(
        profile: ServerProfile(id: 'x', baseUrl: base, userName: 'admin'),
        credentials: const ApiTokenCredentials('tcp_test'),
      );
    final invStore = MemoryInventoryStore();
    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        apiCacheFactoryProvider.overrideWithValue((_) => MemoryApiCache()),
        authenticatedDioProvider.overrideWithValue(
          createDio(baseUrl: base, adapter: http),
        ),
        inventoryStoreProvider.overrideWithValue(invStore),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PartPocketApp(),
      ),
    );
    await tester.pumpAndSettle();

    container.read(appRouterProvider).go('/inventory');
    await tester.pumpAndSettle();

    // Stichprobe: nie gezählte Diode steht oben
    final diode = tester.getTopLeft(find.text('Diode'));
    final kondensator = tester.getTopLeft(find.text('Kondensator'));
    expect(diode.dy, lessThan(kondensator.dy));
    expect(find.textContaining('Noch nie gezählt'), findsOneWidget);

    await tester.tap(find.byKey(const Key('inventory.start')));
    await tester.pumpAndSettle();
    expect(invStore.starts['x'], isNotNull);
    expect(find.text('0 von 2 gezählt'), findsOneWidget);

    // Diode zählen: 5 → 4 (korrigieren)
    await tester.tap(find.text('Diode'));
    await tester.pumpAndSettle();
    expect(find.text('Laut Part-DB: 5'), findsOneWidget);
    expect(find.text('Stimmt'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('count.amount')), '4');
    await tester.pump();
    expect(find.text('Abweichung: −1'), findsOneWidget);
    expect(find.text('Korrigieren'), findsOneWidget);
    await tester.tap(find.byKey(const Key('count.submit')));
    await tester.pumpAndSettle();

    expect(find.text('Zählung gespeichert'), findsOneWidget);
    expect(find.text('1 von 2 gezählt'), findsOneWidget);
    expect(find.text('Diode'), findsNothing); // gezählt → ausgeblendet
    final patch = http.requests.singleWhere((r) => r.method == 'PATCH');
    expect(patch.queryParameters['_comment'], 'Inventur');

    // Beenden mit Rückfrage
    await tester.tap(find.byKey(const Key('inventory.finish')));
    await tester.pumpAndSettle();
    expect(find.text('Vollinventur beenden?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Beenden'));
    await tester.pumpAndSettle();
    expect(invStore.starts, isEmpty);
    expect(find.byKey(const Key('inventory.start')), findsOneWidget);
    expect(
      GoRouter.of(
        tester.element(find.byKey(const Key('inventory.start'))),
      ).state.matchedLocation,
      '/inventory',
    );
  });

  testWidgets('Inventur: Etikett scannen öffnet direkt das Zählen', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('de');
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final http = FakeAdapter();
    final base = Uri.parse('https://parts.example.com');
    http.onJson('GET', '/api/parts', 200, []);
    http.onJson('GET', '/api/part_lots', 200, [
      _lotJson(1, 'A', 'Kondensator'),
      _lotJson(2, 'B', 'Diode'),
    ]);
    // Part-DB-Etikett "L0002" = Bestand 2
    http.onJson('GET', '/api/part_lots/2', 200, {..._lotJson(2, 'B', 'Diode')});

    final store = MemorySessionStore()
      ..session = Session(
        profile: ServerProfile(id: 'x', baseUrl: base, userName: 'admin'),
        credentials: const ApiTokenCredentials('tcp_test'),
      );
    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        apiCacheFactoryProvider.overrideWithValue((_) => MemoryApiCache()),
        authenticatedDioProvider.overrideWithValue(
          createDio(baseUrl: base, adapter: http),
        ),
        inventoryStoreProvider.overrideWithValue(MemoryInventoryStore()),
        cameraScannerEnabledProvider.overrideWithValue(false),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PartPocketApp(),
      ),
    );
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go('/inventory');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('inventory.scan')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('scan.manual')), 'L0002');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    // Zähl-Dialog für den gescannten Bestand
    expect(find.text('Laut Part-DB: 5'), findsOneWidget);
    expect(find.byKey(const Key('count.submit')), findsOneWidget);
    expect(find.text('Werkstatt → B'), findsWidgets);
  });

  testWidgets('Inventur: Vorschaubild antippen öffnet die Großansicht', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('de');
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final http = FakeAdapter();
    final base = Uri.parse('https://parts.example.com');
    http.on('GET', '/api/parts', (r) async {
      final props = r.queryParameters['properties[]'];
      if (props is List && props.contains('master_picture_attachment')) {
        return FakeResponse(200, [
          {
            'id': 20,
            'master_picture_attachment': {
              'id': 5,
              'name': 'Bild',
              'thumbnail_url': '//parts.example.com/media/cache/t/d.png',
              'media_url': '/media/part/d.png',
            },
          },
        ]);
      }
      return FakeResponse(200, []);
    });
    http.onJson('GET', '/api/part_lots', 200, [_lotJson(2, 'B', 'Diode')]);

    final store = MemorySessionStore()
      ..session = Session(
        profile: ServerProfile(id: 'x', baseUrl: base, userName: 'admin'),
        credentials: const ApiTokenCredentials('tcp_test'),
      );
    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        apiCacheFactoryProvider.overrideWithValue((_) => MemoryApiCache()),
        authenticatedDioProvider.overrideWithValue(
          createDio(baseUrl: base, adapter: http),
        ),
        inventoryStoreProvider.overrideWithValue(MemoryInventoryStore()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PartPocketApp(),
      ),
    );
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go('/inventory');
    await tester.pumpAndSettle();

    final pic = container
        .read(inventoryProvider)
        .pictureOf(container.read(inventoryProvider).lots.single);
    expect(pic!.mediaUrl, '/media/part/d.png');

    await tester.tap(find.byType(AttachmentThumbnail));
    await tester.pumpAndSettle();
    final viewer = tester.widget<ImageViewerScreen>(
      find.byType(ImageViewerScreen),
    );
    expect(viewer.url.toString(), 'https://parts.example.com/media/part/d.png');
    expect(viewer.title, 'Diode');
  });
}
