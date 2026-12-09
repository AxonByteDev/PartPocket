import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/models/part.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/features/parts/presentation/entity_picker_sheet.dart';
import 'package:partpocket/l10n/app_localizations.dart';

const _shelf = EntityRef(id: 1, name: 'Regal A');
const _drawer = EntityRef(id: 2, name: 'Fach 1', fullPath: 'Regal A → Fach 1');
const _box = EntityRef(
  id: 3,
  name: 'Box 7',
  fullPath: 'Regal A → Fach 1 → Box 7',
);
const _drawer2 = EntityRef(id: 4, name: 'Fach 2', fullPath: 'Regal A → Fach 2');
const _cellar = EntityRef(id: 5, name: 'Keller');

final _items = FutureProvider<List<EntityRef>>(
  (ref) async => const [_shelf, _drawer, _box, _drawer2, _cellar],
);

void main() {
  group('EntityTree', () {
    final tree = EntityTree(const [_shelf, _drawer, _box, _drawer2, _cellar]);

    test('Hierarchie aus full_path', () {
      expect(tree.roots.map((n) => n.entity), [_shelf, _cellar]);
      expect(tree.roots.first.children.map((n) => n.entity), [
        _drawer,
        _drawer2,
      ]);
      expect(tree.ancestorIds(_box), {1, 2});
      expect(tree.ancestorIds(_shelf), isEmpty);
    });

    test('nur aufgeklappte Ebenen sind sichtbar', () {
      expect(tree.visibleRows({}).map((r) => r.node.entity), [_shelf, _cellar]);
      final rows = tree.visibleRows({1});
      expect(rows.map((r) => r.node.entity), [
        _shelf,
        _drawer,
        _drawer2,
        _cellar,
      ]);
      expect(rows.map((r) => r.depth), [0, 1, 1, 0]);
    });

    test('Hierarchie über parent, auch ohne full_path', () {
      final items = [
        EntityRef.fromJson({'id': 1, 'name': 'Regal A', 'parent': null})!,
        EntityRef.fromJson({
          'id': 2,
          'name': 'Fach 1',
          'parent': '/api/storage_locations/1',
        })!,
        EntityRef.fromJson({
          'id': 3,
          'name': 'Box 7',
          'parent': {'id': 2},
        })!,
      ];
      final t = EntityTree(items);
      expect(t.roots.map((n) => n.entity.id), [1]);
      expect(t.ancestorIds(items[2]), {1, 2});
    });

    test('Pfad aus parent zusammensetzen (Antwort wie vom Server)', () {
      final raw = [
        {'name': 'Keller', 'id': 1},
        {'name': 'Werkstatt', 'id': 2},
        {'parent': '/api/storage_locations/1', 'name': 'B1', 'id': 3},
        {'parent': '/api/storage_locations/3', 'name': 'Fach 2', 'id': 4},
      ];
      final items = PartDbApi.withComputedPaths(
        raw.map(EntityRef.fromJson).whereType<EntityRef>().toList(),
      );
      expect(items.map((e) => e.fullPath), [
        'Keller',
        'Werkstatt',
        'Keller → B1',
        'Keller → B1 → Fach 2',
      ]);
      final t = EntityTree(items);
      expect(t.roots.map((n) => n.entity.name), ['Keller', 'Werkstatt']);
      expect(EntityTree.parentPath(items[3]), 'Keller → B1');
    });

    test('fehlender Elterneintrag: Eintrag landet oben', () {
      final t = EntityTree(const [_box]);
      expect(t.roots.map((n) => n.entity), [_box]);
    });
  });

  group('Auswahlliste', () {
    /// Öffnet die Auswahl; liefert die (noch offene) Auswahl als Future.
    Future<Future<EntityPick?>> open(
      WidgetTester tester, {
      EntityRef? selected,
    }) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (c) {
                ctx = c;
                return const Scaffold();
              },
            ),
          ),
        ),
      );
      final result = showEntityPicker(
        ctx,
        title: 'Lagerort',
        provider: _items,
        selected: selected,
      );
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('startet zugeklappt, Aufklappen zeigt Unterebenen', (
      tester,
    ) async {
      final result = await open(tester);
      expect(find.text('Regal A'), findsOneWidget);
      expect(find.text('Keller'), findsOneWidget);
      expect(find.text('Fach 1'), findsNothing);
      expect(find.text('2 Unterelemente'), findsOneWidget);

      // Tippen auf einen Eintrag mit Unterebenen klappt auf (wählt nicht).
      await tester.tap(find.text('Regal A'));
      await tester.pumpAndSettle();
      expect(find.text('Fach 1'), findsOneWidget);
      expect(find.text('Box 7'), findsNothing);

      await tester.tap(find.byKey(const Key('picker.2.toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Box 7'));
      await tester.pumpAndSettle();
      expect((await result)?.entity, _box);
    });

    testWidgets('übergeordneten Eintrag über den Knopf wählen', (tester) async {
      final result = await open(tester);
      await tester.tap(find.byKey(const Key('picker.1.select')));
      await tester.pumpAndSettle();
      expect((await result)?.entity, _shelf);
    });

    testWidgets('Weg zur aktuellen Auswahl ist aufgeklappt', (tester) async {
      await open(tester, selected: _box);
      expect(find.text('Box 7'), findsOneWidget);
      expect(find.text('Fach 2'), findsOneWidget);
    });

    testWidgets('Suche zeigt flache Trefferliste', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'box');
      await tester.pumpAndSettle();
      expect(find.text('Box 7'), findsOneWidget);
      expect(find.text('Regal A → Fach 1'), findsOneWidget);
      expect(find.text('Keller'), findsNothing);
    });
  });
}
