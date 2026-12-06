import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/ui/document_viewer.dart';
import 'package:partpocket/app.dart';
import 'package:partpocket/core/api/api_cache.dart';
import 'package:partpocket/core/api/api_providers.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/models/part.dart';
import 'package:partpocket/core/api/models/project.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/core/auth/credentials.dart';
import 'package:partpocket/core/auth/session_controller.dart';
import 'package:partpocket/core/auth/session_store.dart';
import 'package:partpocket/core/config/server_profile.dart';
import 'package:partpocket/core/router/app_router.dart';
import 'package:partpocket/features/projects/application/projects_providers.dart';
import 'package:partpocket/features/projects/data/projects_repository.dart';

import '../../helpers/fake_http.dart';

final base = Uri.parse('https://parts.example.com');

Map<String, dynamic> _loc(int id, String name) => {
  'id': id,
  'name': name,
  'full_path': 'Werkstatt → $name',
};

Map<String, dynamic> _lot(int id, double amount, Map<String, dynamic> loc) => {
  'id': id,
  'amount': amount,
  'instock_unknown': false,
  'storage_location': loc,
};

Map<String, dynamic> _part(
  int id,
  String name,
  List<Map<String, dynamic>> lots,
) => {'id': id, 'name': name, 'partLots': lots};

/// Antworten wie Part-DB 2.15 (Felder wie auf der echten Instanz).
void _project(FakeAdapter http) {
  http.onJson('GET', '/api/projects', 200, [
    {
      'id': 4,
      'name': 'LED-Steuerung',
      'status': 'planning',
      'description': 'WLED-Steuerung',
      'comment': '',
    },
    {'id': 1, 'name': 'IR-Diode', 'description': '', 'comment': ''},
  ]);
  http.onJson('GET', '/api/projects/4', 200, {
    'id': 4,
    'name': 'LED-Steuerung',
    'status': 'planning',
    'description': 'WLED-Steuerung',
    'comment': '',
  });
  final project = {
    'id': 4,
    'name': 'LED-Steuerung',
    'full_path': 'LED-Steuerung',
  };
  http.onJson('GET', '/api/projects/4/bom', 200, [
    {
      'id': 24,
      'quantity': 1.0,
      'mountnames': 'R1, R2',
      'name': '',
      'comment': '',
      'project': project,
      'part': {'id': 10, 'name': 'R 10k'},
    },
    {
      'id': 25,
      'quantity': 1.0,
      'mountnames': 'U1',
      'name': '',
      'comment': 'gesteckt',
      'project': project,
      'part': {'id': 11, 'name': 'D1 Mini'},
    },
    {
      'id': 26,
      'quantity': 2.0,
      'mountnames': '',
      'name': 'Kabelbinder',
      'comment': '',
      'project': project,
    },
  ]);
  http.onJson(
    'GET',
    '/api/parts/10',
    200,
    _part(10, 'R 10k', [_lot(100, 50, _loc(2, 'B-Kiste'))]),
  );
  http.onJson(
    'GET',
    '/api/parts/11',
    200,
    _part(11, 'D1 Mini', [_lot(110, 0, _loc(1, 'A-Kiste'))]),
  );
}

void main() {
  test('BOM-Eintrag: Bestückungsname vor Name, Bauteil optional', () {
    final a = BomEntry.fromJson({
      'id': 1,
      'quantity': 2,
      'mountnames': ' U1 ',
      'name': 'x',
    })!;
    expect(a.label, 'U1');
    expect(a.part, isNull);
    final b = BomEntry.fromJson({
      'id': 2,
      'quantity': 1,
      'mountnames': '',
      'name': 'D1',
    })!;
    expect(b.label, 'D1');
    expect(ProjectStatus.fromApi('in_production'), ProjectStatus.inProduction);
    expect(ProjectStatus.fromApi(null), isNull);
  });

  test('Projekt laden: Bauteile parallel, Pickliste nach Lagerort', () async {
    final http = FakeAdapter();
    _project(http);
    final repo = ProjectsRepository(
      PartDbApi(createDio(baseUrl: base, adapter: http)),
    );
    final (project, lines) = await repo.loadBuild(4);
    expect(project.status, ProjectStatus.planning);
    expect(lines, hasLength(3));
    expect(lines.where((l) => l.part != null), hasLength(2));
    // D1 Mini ohne Bestand → nach hinten, Position ohne Bauteil ganz hinten
    expect(sortForPicking(lines).map((l) => l.entry.id), [24, 25, 26]);
    final r = lines.firstWhere((l) => l.entry.id == 24);
    expect(r.enoughFor(50), isTrue);
    expect(r.enoughFor(51), isFalse);
    expect(lines.firstWhere((l) => l.entry.id == 25).enoughFor(1), isFalse);
    // Jedes Bauteil genau einmal geladen
    expect(
      http.requests.where((r) => r.uri.path.startsWith('/api/parts/')),
      hasLength(2),
    );
  });

  testWidgets('Projekt-Dokumente öffnen sich in der App', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localeTestValue = const Locale('de');
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final http = FakeAdapter();
    http.onJson('GET', '/api/parts', 200, []);
    _project(http);
    http.onJson('GET', '/api/projects/4', 200, {
      'id': 4,
      'name': 'LED-Steuerung',
      'description': '',
      'comment': '',
      'attachments': [
        {
          'id': 7,
          'name': 'Schaltplan',
          'media_url': '/media/project/4/schaltplan.pdf',
        },
        {'id': 8, 'name': 'Gerber', 'media_url': '/media/project/4/gerber.zip'},
        {'id': 9, 'name': 'Intern'},
      ],
    });
    // Antwort ist kein PDF: der Viewer zeigt den Hinweis (ohne PDFium).
    http.on(
      'GET',
      '/media/project/4/schaltplan.pdf',
      (_) => FakeResponse(200, '<html></html>'),
    );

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
    container.read(appRouterProvider).go('/projects/4');
    await tester.pumpAndSettle();

    expect(find.text('Dokumente (3)'), findsOneWidget);
    expect(find.text('Gerber'), findsOneWidget);
    expect(find.text('Nur in der Weboberfläche abrufbar'), findsOneWidget);
    await tester.tap(find.text('Schaltplan'));
    await tester.pumpAndSettle();
    expect(find.byType(DocumentViewerScreen), findsOneWidget);
    expect(
      http.requests.map((r) => r.uri.path),
      contains('/media/project/4/schaltplan.pdf'),
    );
  });

  testWidgets('Projekt bauen: Anzahl, Entnahme mit Kommentar, abgehakt', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localeTestValue = const Locale('de');
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final http = FakeAdapter();
    http.onJson('GET', '/api/parts', 200, []);
    _project(http);
    http.onJson(
      'GET',
      '/api/part_lots/100',
      200,
      _lot(100, 50, _loc(2, 'B-Kiste')),
    );
    Map<String, dynamic>? patchBody;
    String? comment;
    http.on('PATCH', '/api/part_lots/100', (req) async {
      patchBody =
          (req.data is String ? jsonDecode(req.data as String) : req.data)
              as Map<String, dynamic>;
      comment = req.queryParameters['_comment'] as String?;
      http.onJson(
        'GET',
        '/api/parts/10',
        200,
        _part(10, 'R 10k', [_lot(100, 48, _loc(2, 'B-Kiste'))]),
      );
      return FakeResponse(200, _lot(100, 48, _loc(2, 'B-Kiste')));
    });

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

    // Projekte-Tab
    await tester.tap(find.text('Projekte'));
    await tester.pumpAndSettle();
    expect(find.text('LED-Steuerung'), findsOneWidget);
    expect(find.textContaining('In Planung'), findsOneWidget);

    await tester.tap(find.text('LED-Steuerung'));
    await tester.pumpAndSettle();
    expect(find.text('Stückliste · 3 Positionen'), findsOneWidget);
    expect(find.text('1 Position hat zu wenig Bestand'), findsOneWidget);
    expect(find.text('Benötigt 1 · Vorrat 50'), findsOneWidget);
    expect(find.text('Kein Bauteil in Part-DB verknüpft'), findsOneWidget);

    // Zwei Stück bauen → Bedarf verdoppelt
    await tester.tap(find.byKey(const Key('build.inc')));
    await tester.pumpAndSettle();
    expect(find.text('Benötigt 2 · Vorrat 50'), findsOneWidget);

    // R1, R2: nur ein Bestand → direkt Entnahme-Dialog, Menge/Kommentar vorbelegt
    await tester.tap(find.text('R1, R2 · R 10k'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '2'), findsOneWidget);
    expect(find.text('Projekt: LED-Steuerung (2×)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('stock.submit')));
    await tester.pumpAndSettle();

    expect(patchBody, {'amount': 48.0});
    expect(comment, 'Projekt: LED-Steuerung (2×)');
    expect(find.text('Benötigt 2 · Vorrat 48'), findsOneWidget);
    expect(find.text('1 von 3 gepickt'), findsOneWidget);

    // Position ohne Bauteil: Antippen hakt ab
    await tester.tap(find.text('Kabelbinder'));
    await tester.pumpAndSettle();
    expect(find.text('2 von 3 gepickt'), findsOneWidget);
    expect(container.read(projectBuildProvider(4)).value!.picked, {24, 26});
    expect(
      container.read(appRouterProvider).state.matchedLocation,
      '/projects/4',
    );
  });

  group('Ausbuchen planen', () {
    Part part(int id, List<PartLot> lots, {bool integer = true}) => Part(
      id: id,
      name: 'P$id',
      lots: lots,
      totalInstock: lots.fold(0, (s, l) => s + l.amount),
      unit: integer
          ? null
          : const MeasurementUnitRef(
              name: 'Meter',
              unit: 'm',
              isInteger: false,
            ),
    );
    PartLot lot(int id, double amount, String loc) => PartLot(
      id: id,
      amount: amount,
      storageLocation: EntityRef(id: id, name: loc, fullPath: loc),
    );

    test('über mehrere Bestände, nach Lagerort', () {
      final line = BomLine(
        const BomEntry(id: 1, quantity: 4),
        part(1, [lot(2, 3, 'B'), lot(1, 2, 'A')]),
      );
      final plan = planBookOut([line], 1).single;
      expect(plan.possible, isTrue);
      expect(plan.allocations.map((a) => (a.lot.id, a.amount)), [
        (1, 2.0),
        (2, 2.0),
      ]);
    });

    test('gleiches Bauteil in zwei Positionen teilt sich den Bestand', () {
      final p = part(1, [lot(1, 5, 'A')]);
      final plans = planBookOut([
        BomLine(const BomEntry(id: 1, quantity: 3), p),
        BomLine(const BomEntry(id: 2, quantity: 3), p),
      ], 1);
      expect(plans[0].possible, isTrue);
      expect(plans[1].possible, isFalse); // nur noch 2 übrig
      expect(plans[1].allocated, 2);
    });

    test('Bau-Anzahl, ganze Stück aufrunden, ohne Bauteil ignoriert', () {
      final plans = planBookOut([
        BomLine(
          const BomEntry(id: 1, quantity: 0.5),
          part(1, [lot(1, 9, 'A')]),
        ),
        const BomLine(BomEntry(id: 2, quantity: 1, name: 'Kabel'), null),
      ], 3);
      expect(plans, hasLength(1));
      expect(plans.single.needed, 2); // 1,5 → 2 Stück
    });
  });

  testWidgets('Gepickte ausbuchen nur nach Übersicht und Bestätigung', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localeTestValue = const Locale('de');
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final http = FakeAdapter();
    http.onJson('GET', '/api/parts', 200, []);
    _project(http);
    http.onJson(
      'GET',
      '/api/part_lots/100',
      200,
      _lot(100, 50, _loc(2, 'B-Kiste')),
    );
    final patches = <Object?>[];
    http.on('PATCH', '/api/part_lots/100', (req) async {
      patches.add(
        req.data is String ? jsonDecode(req.data as String) : req.data,
      );
      return FakeResponse(200, _lot(100, 49, _loc(2, 'B-Kiste')));
    });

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
    container.read(appRouterProvider).go('/projects/4');
    await tester.pumpAndSettle();

    // R1,R2 und U1 abhaken (U1 hat keinen Bestand)
    final ctrl = container.read(projectBuildProvider(4).notifier);
    ctrl.setPicked(24, true);
    ctrl.setPicked(25, true);
    await tester.pumpAndSettle();
    expect(find.text('Gepickte ausbuchen (2)'), findsOneWidget);

    // 1. Übersicht → Abbrechen: nichts passiert
    await tester.tap(find.byKey(const Key('build.bookOut')));
    await tester.pumpAndSettle();
    expect(find.text('Ausbuchen prüfen'), findsOneWidget);
    expect(find.text('1 aus Werkstatt → B-Kiste'), findsOneWidget);
    expect(find.textContaining('Wird übersprungen'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Abbrechen'));
    await tester.pumpAndSettle();
    expect(patches, isEmpty);

    // 2. Übersicht → Weiter → Rückfrage abbrechen: nichts passiert
    await tester.tap(find.byKey(const Key('build.bookOut')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('build.bookOut.review')));
    await tester.pumpAndSettle();
    expect(find.text('Jetzt ausbuchen?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Abbrechen'));
    await tester.pumpAndSettle();
    expect(patches, isEmpty);

    // 3. bestätigen → genau eine Buchung
    await tester.tap(find.byKey(const Key('build.bookOut')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('build.bookOut.review')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('build.bookOut.confirm')));
    await tester.pumpAndSettle();
    expect(patches, [
      {'amount': 49.0},
    ]);
    final patch = http.requests.singleWhere((r) => r.method == 'PATCH');
    expect(patch.queryParameters['_comment'], 'Projekt: LED-Steuerung (1×)');
    expect(find.text('1 Position ausgebucht'), findsOneWidget);
    expect(find.text('Ausgebucht'), findsOneWidget);
    expect(container.read(projectBuildProvider(4)).value!.withdrawn, {24});
    // U1 bleibt offen
    expect(find.text('Gepickte ausbuchen (1)'), findsOneWidget);
  });
}
