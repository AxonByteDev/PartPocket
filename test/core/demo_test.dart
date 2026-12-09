import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/app.dart';
import 'package:partpocket/core/api/api_cache.dart';
import 'package:partpocket/core/api/api_providers.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/parts_query.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/core/auth/session_controller.dart';
import 'package:partpocket/core/demo/demo_server.dart';
import 'package:partpocket/core/ui/document_viewer.dart';
import 'package:partpocket/core/api/models/part.dart';
import 'package:partpocket/features/auth/presentation/onboarding_screen.dart';
import 'package:partpocket/features/parts/data/provider_import_repository.dart';
import 'package:partpocket/features/projects/data/projects_repository.dart';
import 'package:partpocket/features/shopping/data/shopping_repository.dart';

import '../helpers/fake_http.dart';

PartDbApi _api({bool german = true}) => PartDbApi(
  createDio(
    baseUrl: DemoServer.baseUrl,
    adapter: DemoServer(german: german),
  ),
);

void main() {
  test('Demo beantwortet alle Abfragen der App', () async {
    final api = _api();
    expect((await api.getInfo()).title, 'PartPocket Demo');

    final all = await api.getParts(const PartsQuery());
    expect(all.length, 8);
    final search = await api.getParts(const PartsQuery(text: 'widerstand'));
    expect(search.map((p) => p.id), containsAll([1, 2]));
    // Lagerort inkl. Unterorten: Regal A (2) enthält Fach 1 und 2
    final shelf = await api.getParts(const PartsQuery(storageLocationId: 2));
    expect(shelf.map((p) => p.id), isNot(contains(4 + 3))); // ESP32 in Kiste
    expect(shelf.map((p) => p.id), contains(5));

    final part = await api.getPart(1);
    expect(part.lots.single.storageLocation!.fullPath, contains('Fach 1'));
    expect(part.attachments.where((a) => a.isPdf), isNotEmpty);
    expect(part.orderDetails.single.prices, hasLength(2));

    expect((await api.getAllPartLots()).length, 9);
    expect((await api.getLotsNeedingRefill()).single.part!.id, 7);
    expect(await api.getPartPictures(), contains(1));
    expect((await api.getAllStorageLocations()).length, 6);
    expect((await api.getAllCategories()).length, 8);
    expect((await api.getStorageLocation(3)).name, 'Fach 1');

    final shopping = await ShoppingRepository(api).load();
    expect(shopping.map((i) => i.part.id), containsAll([2, 7]));

    final (project, lines) = await ProjectsRepository(api).loadBuild(1);
    expect(project.attachments.length, 4);
    expect(lines.where((l) => l.part == null), hasLength(1));

    final pdf = await api.downloadDocument(
      DemoServer.baseUrl.resolve('/media/demo/Schematic.pdf'),
    );
    expect(isPdfData(pdf), isTrue);
  });

  test('Demo: Änderungen wirken bis zum Ende der Demo', () async {
    final api = _api(german: false);
    final lot = await api.updatePartLotAmount(6, 4, comment: 'Test');
    expect(lot.amount, 4);
    expect((await api.getPart(5)).totalInstock, 4);

    await api.moveWholePartLot(6, 3);
    expect((await api.getPartLot(6)).storageLocation!.name, 'Drawer 1');

    await api.createPartLot(partId: 8, storageLocationId: 4, amount: 7);
    final before = (await _api().getPart(8)).totalInstock;
    expect((await api.getPart(8)).totalInstock, before + 7);

    // Leeren Bestand entfernen (Lagerort bleibt bestehen)
    final empty = await api.createPartLot(
      partId: 8,
      storageLocationId: 4,
      amount: 0,
    );
    final lotsBefore = (await api.getPart(8)).lots.length;
    await api.deletePartLot(empty.id);
    expect((await api.getPart(8)).lots.length, lotsBefore - 1);
    expect((await api.getStorageLocation(4)).id, 4);

    await api.uploadPartAttachment(
      partId: 8,
      attachmentTypeId: 1,
      name: 'Foto',
      bytes: [1, 2, 3],
      filename: 'foto.jpg',
      mimeType: 'image/jpeg',
    );
    final withPhoto = await api.getPart(8);
    expect(withPhoto.masterPicture, isNotNull);
    expect(DemoServer.uploads[withPhoto.masterPicture!.mediaUrl], isNotNull);

    // neue Demo = frische Daten
    expect((await _api().getPart(5)).totalInstock, 6);
  });

  test('Demo: Bauteil aus Beispiel-Anbieterdaten anlegen', () async {
    final api = _api();
    final repo = ProviderImportRepository(api);

    final providers = await repo.providers();
    expect(providers.map((p) => p.key), ['demo-dist', 'demo-catalog']);

    // Je Anbieter einzeln gesucht, wie in der App
    var r = await repo.search(
      'lm358',
      providers: ['demo-dist', 'demo-catalog'],
    );
    expect(r.failures, isEmpty);
    expect(r.results.single.mpn, 'LM358P');
    r = await repo.search('esp32', providers: ['demo-dist', 'demo-catalog']);
    expect(r.results.single.providerKey, 'demo-catalog');
    r = await repo.search('xyz', providers: ['demo-dist', 'demo-catalog']);
    expect(r.results, isEmpty);

    // vorhandenes Bauteil wird erkannt
    final resistor = (await repo.search('RC0805')).results.single;
    expect((await repo.existingParts(resistor)).single.id, 1);

    // fehlende Kategorie samt Oberkategorie anlegen
    final lm358 = (await repo.search('LM358P')).results.single;
    final cats = await api.getAllCategories();
    final plan = planCategory(lm358.category, cats)!;
    expect(plan.names, ['Amplifier ICs', 'Operational Amplifiers']);
    final cat = await repo.createCategoryPath(
      plan.names,
      parent: plan.parent,
      existing: cats,
    );
    final after = await api.getAllCategories();
    expect(
      after.firstWhere((c) => c.id == cat.id).fullPath,
      'Amplifier ICs → Operational Amplifiers',
    );
    expect(after.firstWhere((c) => c.id == cat.id).parentId, isNotNull);

    final id = await repo.create(
      lm358,
      category: cat,
      location: const EntityRef(id: 3, name: 'Fach 1'),
      amount: 10,
    );
    final part = await api.getPart(id);
    expect(part.name, 'LM358P');
    expect(part.category?.id, cat.id);
    expect(part.totalInstock, 10);
    expect(part.attachments, isNotEmpty);
  });

  testWidgets('Demo starten, ansehen und beenden', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localeTestValue = const Locale('de');
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final store = MemorySessionStore();
    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        apiCacheFactoryProvider.overrideWithValue((_) => MemoryApiCache()),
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

    await tester.tap(find.byKey(OnboardingScreen.demoButtonKey));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('demo.banner')), findsOneWidget);
    expect(find.text('NE555 Timer'), findsOneWidget);
    // Bauteil aus Anbieterdaten gibt es auch in der Demo
    expect(find.byKey(const Key('parts.newFromProvider')), findsOneWidget);
    // Demo wird nicht gespeichert
    expect(store.sessions, isEmpty);

    await tester.tap(find.text('NE555 Timer'));
    await tester.pumpAndSettle();
    expect(find.text('Texas Instruments'), findsWidgets);
    expect(find.byTooltip('In Part-DB öffnen'), findsNothing);

    await tester.tap(find.text('Konto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('demo.end')));
    await tester.pumpAndSettle();
    expect(find.byKey(OnboardingScreen.serverFieldKey), findsOneWidget);
  });
}
