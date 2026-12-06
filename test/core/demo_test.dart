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
import 'package:partpocket/features/auth/presentation/onboarding_screen.dart';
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

    final created = await api.createPart(name: 'Test', categoryId: 2);
    await api.createPartLot(
      partId: created.id,
      storageLocationId: 4,
      amount: 7,
    );
    expect((await api.getPart(created.id)).totalInstock, 7);

    await api.uploadPartAttachment(
      partId: created.id,
      attachmentTypeId: 1,
      name: 'Foto',
      bytes: [1, 2, 3],
      filename: 'foto.jpg',
      mimeType: 'image/jpeg',
    );
    final withPhoto = await api.getPart(created.id);
    expect(withPhoto.masterPicture, isNotNull);
    expect(DemoServer.uploads[withPhoto.masterPicture!.mediaUrl], isNotNull);

    // neue Demo = frische Daten
    expect((await _api().getPart(5)).totalInstock, 6);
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
