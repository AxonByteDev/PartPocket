import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/models/part.dart';
import 'package:partpocket/core/api/models/project.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/features/projects/application/projects_providers.dart';
import 'package:partpocket/features/projects/data/projects_repository.dart';
import 'package:partpocket/features/shopping/data/shopping_repository.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fixtures.dart';

void main() {
  test(
    'Einkaufsliste: unter Mindestbestand + Nachfüllen, mit Lieferant',
    () async {
      final http = FakeAdapter();
      final p1 = {
        ...fixture('part_1.json') as Map<String, dynamic>,
        'minamount': 100,
        'total_instock': 49,
      };
      http.on('GET', '/api/parts', (req) async {
        expect(req.queryParameters['minamount[gt]'], 0);
        return FakeResponse(200, [
          {
            ...p1,
            'orderdetails': [
              {'id': 1},
            ],
          },
          {'id': 2, 'name': 'Genug', 'minamount': 5, 'total_instock': 9},
        ]);
      });
      http.on('GET', '/api/part_lots', (req) async {
        expect(req.queryParameters['needs_refill'], 'true');
        return FakeResponse(200, [
          {
            'id': 221,
            'amount': 3,
            'needs_refill': true,
            'storage_location': {
              'id': 5,
              'name': 'SB4',
              'full_path': 'Werkstatt → SB4',
            },
            'part': {'id': 226, 'name': 'D1 Mini'},
          },
        ]);
      });
      http.onJson('GET', '/api/parts/1', 200, p1);
      http.onJson('GET', '/api/parts/226', 200, fixture('part_226.json'));

      final api = PartDbApi(
        createDio(
          baseUrl: Uri.parse('https://parts.example.com'),
          adapter: http,
        ),
      );
      final items = await ShoppingRepository(api).load();
      expect(items.map((i) => i.part.id), [226, 1]); // nach Name sortiert
      final r = items.firstWhere((i) => i.part.id == 1);
      expect(r.missing, 51);
      expect(r.order!.supplier!.name, 'Mouser');
      final d1 = items.firstWhere((i) => i.part.id == 226);
      expect(d1.belowMinimum, isFalse);
      expect(d1.refillLots.single.storageLocation!.name, 'SB4');

      final text = shoppingListText(items, amount: (i) => i.missing.toString());
      expect(
        text,
        contains('RC1206FR-070RL (51.0) · Mouser · 603-RC1206FR-070RL'),
      );
      expect(text, contains('https://www.mouser.de/'));
    },
  );

  test('Fehlteile eines Projekts als Text', () {
    Part part(int id, String name, double stock) => Part(
      id: id,
      name: name,
      lots: [PartLot(id: id, amount: stock)],
      totalInstock: stock,
    );
    final b = ProjectBuild(
      project: const Project(id: 1, name: 'LED'),
      buildCount: 3,
      lines: [
        BomLine(
          const BomEntry(id: 1, quantity: 2, mountnames: 'R1, R2'),
          part(10, 'R 10k', 4),
        ),
        BomLine(const BomEntry(id: 2, quantity: 1), part(11, 'LED rot', 5)),
        const BomLine(BomEntry(id: 3, quantity: 1, name: 'Kabel'), null),
      ],
    );
    expect(
      missingPartsText(
        b,
        title: 'Fehlt',
        amount: (_, v) => v.toStringAsFixed(0),
      ),
      'Fehlt\n- R 10k: 2 (R1, R2)',
    );
  });
}
