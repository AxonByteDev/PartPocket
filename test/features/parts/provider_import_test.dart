import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/api_failure.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/models/info_provider.dart';
import 'package:partpocket/core/api/models/part.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/core/util/version.dart';
import 'package:partpocket/features/parts/data/provider_import_repository.dart';

import '../../helpers/fake_http.dart';

Object? _body(RequestOptions r) =>
    r.data is String ? jsonDecode(r.data as String) : r.data;

const _result = ProviderSearchResult(
  providerKey: 'lcsc',
  providerId: 'C2040',
  name: 'RP2040',
  mpn: 'RP2040',
);

void main() {
  group('Version', () {
    test('Mindestversion', () {
      expect(versionAtLeast('2.21.0', '2.21.0'), isTrue);
      expect(versionAtLeast('2.21.3', '2.21.0'), isTrue);
      expect(versionAtLeast('3.0.0-dev', '2.21.0'), isTrue);
      expect(versionAtLeast('2.20.7', '2.21.0'), isFalse);
      expect(versionAtLeast('2.15.0', '2.21.0'), isFalse);
      expect(versionAtLeast('v2.21', '2.21.0'), isTrue);
      expect(versionAtLeast(null, '2.21.0'), isFalse);
      expect(versionAtLeast('?', '2.21.0'), isFalse);
    });
  });

  group('Händler-Barcodes', () {
    test('ECIA-DataMatrix (DigiKey/Mouser): Feld 1P', () {
      const gs = '\u001d';
      const rs = '\u001e';
      expect(
        keywordFromVendorBarcode(
          '[)>${rs}06${gs}PRP2040TR7CT-ND${gs}1PRP2040TR7${gs}Q10$rs\u0004',
        ),
        'RP2040TR7',
      );
    });

    test('LCSC-QR-Code: pm, sonst pc', () {
      expect(
        keywordFromVendorBarcode(
          '{pbn:PICK1,on:SO1,pc:C2040,pm:RP2040,qty:10,mc:,cc:1}',
        ),
        'RP2040',
      );
      expect(keywordFromVendorBarcode('{pbn:X,pc:C2040,qty:10}'), 'C2040');
    });

    test('anderes unverändert', () {
      expect(keywordFromVendorBarcode(' 4006381333931 '), '4006381333931');
    });
  });

  test('Kategorie-Vorschlag aus Anbieter-Kategorie', () {
    const cats = [
      EntityRef(id: 1, name: 'Passiv'),
      EntityRef(id: 2, name: 'Resistors', fullPath: 'Passiv → Resistors'),
      EntityRef(id: 3, name: 'Microcontrollers'),
    ];
    expect(
      suggestCategory('Resistors > Chip Resistor - Surface Mount', cats)?.id,
      2,
    );
    expect(suggestCategory('Embedded | MICROCONTROLLERS', cats)?.id, 3);
    expect(suggestCategory('Capacitors', cats), isNull);
    expect(suggestCategory(null, cats), isNull);
  });

  test('Plan für fehlende Kategorie', () {
    const cats = [
      EntityRef(id: 1, name: 'Passive Components'),
      EntityRef(
        id: 2,
        name: 'Resistors',
        fullPath: 'Passive Components → Resistors',
      ),
    ];
    // Mouser liefert nur die unterste Ebene: anlegen, Oberkategorie wählbar
    var plan = planCategory('Thick Film Resistors - SMD', cats)!;
    expect(plan.parent, isNull);
    expect(plan.names, ['Thick Film Resistors - SMD']);
    // Mit Pfad: unter der tiefsten vorhandenen Ebene anlegen
    plan = planCategory('Resistors > SMD > Thick Film', cats)!;
    expect(plan.parent?.id, 2);
    expect(plan.names, ['SMD', 'Thick Film']);
    // „/“ trennt keine Ebenen
    plan = planCategory('AC/DC Converters', cats)!;
    expect(plan.names, ['AC/DC Converters']);
    // DigiKey/LCSC trennen mit „->“
    plan = planCategory('Resistors -> Chip Resistor - Surface Mount', cats)!;
    expect(plan.parent?.id, 2);
    expect(plan.names, ['Chip Resistor - Surface Mount']);
    plan = planCategory(' -> Thick Film', cats)!;
    expect(plan.names, ['Thick Film']);
    plan = planCategory('Capacitors -> Ceramic', cats)!;
    expect(plan.parent, isNull);
    expect(plan.names, ['Capacitors', 'Ceramic']);
    // gibt es schon
    expect(planCategory('Passive > Resistors', cats), isNull);
    expect(planCategory(null, cats), isNull);
  });

  group('API', () {
    late FakeAdapter http;
    late ProviderImportRepository repo;

    setUp(() {
      http = FakeAdapter();
      repo = ProviderImportRepository(
        PartDbApi(
          createDio(
            baseUrl: Uri.parse('https://parts.example.com'),
            adapter: http,
          ),
        ),
      );
    });

    test('Suche: POST mit keyword, Liste von Treffern', () async {
      http.on('POST', '/api/info_providers/search', (req) async {
        expect(_body(req), {'keyword': 'RP2040'});
        return FakeResponse(201, [
          {
            'provider_key': 'lcsc',
            'provider_id': 'C2040',
            'name': 'RP2040',
            'description': 'MCU',
            'manufacturer': 'Raspberry Pi',
            'mpn': 'RP2040',
            'category': 'Microcontrollers',
          },
          {'name': 'ohne Schlüssel'},
        ]);
      });
      final r = (await repo.search(' RP2040 ')).results;
      expect(r, hasLength(1));
      expect(r.single.providerId, 'C2040');
      expect(r.single.manufacturer, 'Raspberry Pi');
    });

    test('mehrere Anbieter einzeln: fehlerhafter wird übersprungen', () async {
      http.on('POST', '/api/info_providers/search', (req) async {
        final providers = (_body(req)! as Map)['providers'];
        if (providers case ['tme']) {
          return FakeResponse(500, {'title': 'Internal Server Error'});
        }
        expect(providers, ['mouser']);
        return FakeResponse(201, [
          {
            'provider_key': 'mouser',
            'provider_id': '667-ERJ-UP3F1R50V',
            'name': 'ERJ-UP3F1R50V',
          },
        ]);
      });
      final r = await repo.search(
        '667-ERJ-UP3F1R50V',
        providers: ['mouser', 'tme'],
      );
      expect(r.results.single.providerKey, 'mouser');
      expect(r.failures.keys, ['tme']);
      expect(r.failures['tme'], isA<ServerErrorFailure>());
    });

    test('alle Anbieter scheitern: Fehler', () async {
      http.onJson('POST', '/api/info_providers/search', 500, {
        'title': 'Internal Server Error',
      });
      await expectLater(
        repo.search('x', providers: ['mouser', 'tme']),
        throwsA(isA<ServerErrorFailure>()),
      );
    });

    test('Anlegen mit Kategorie, danach Bestand am Lagerort', () async {
      http.on('POST', '/api/info_providers/create_part', (req) async {
        expect(_body(req), {
          'provider_key': 'lcsc',
          'provider_id': 'C2040',
          'category_id': 7,
        });
        return FakeResponse(200, {
          'status': 'created',
          'dry_run': false,
          'changes': [],
          'part_id': 99,
        });
      });
      http.on('POST', '/api/part_lots', (req) async {
        expect(_body(req), {
          'part': '/api/parts/99',
          'storage_location': '/api/storage_locations/4',
          'amount': 10.0,
        });
        return FakeResponse(201, {'id': 500, 'amount': 10});
      });
      final id = await repo.create(
        _result,
        category: const EntityRef(id: 7, name: 'MCU'),
        location: const EntityRef(id: 4, name: 'Fach'),
        amount: 10,
      );
      expect(id, 99);
    });

    test('ohne Lagerort kein Bestand', () async {
      http.onJson('POST', '/api/info_providers/create_part', 200, {
        'status': 'created',
        'part_id': 5,
      });
      await repo.create(_result, category: const EntityRef(id: 7, name: 'MCU'));
      expect(http.requests.map((r) => r.uri.path), [
        '/api/info_providers/create_part',
      ]);
    });

    test('Bestand scheitert: Bauteil-ID trotzdem bekannt', () async {
      http.onJson('POST', '/api/info_providers/create_part', 200, {
        'part_id': 5,
      });
      http.onJson('POST', '/api/part_lots', 403, {'status': 403});
      await expectLater(
        repo.create(
          _result,
          category: const EntityRef(id: 7, name: 'MCU'),
          location: const EntityRef(id: 4, name: 'Fach'),
        ),
        throwsA(
          isA<LotAfterCreateFailure>()
              .having((e) => e.partId, 'partId', 5)
              .having((e) => e.cause, 'cause', isA<ForbiddenFailure>()),
        ),
      );
    });

    test('keine Berechtigung: ForbiddenFailure', () async {
      http.onJson('POST', '/api/info_providers/create_part', 403, {
        'status': 403,
      });
      await expectLater(
        repo.create(_result, category: const EntityRef(id: 7, name: 'MCU')),
        throwsA(isA<ForbiddenFailure>()),
      );
    });

    test('vorhandene Bauteile: exakte Herstellernummer', () async {
      http.on('GET', '/api/parts', (req) async {
        expect(req.queryParameters['manufacturer_product_number'], 'RP2040');
        return FakeResponse(200, [
          {'id': 1, 'name': 'RP2040'},
        ]);
      });
      expect((await repo.existingParts(_result)).single.id, 1);
    });

    test('Kategorie mit mehreren Ebenen anlegen', () async {
      final bodies = <Object?>[];
      http.on('POST', '/api/categories', (req) async {
        bodies.add(_body(req));
        final id = 10 + bodies.length;
        final name = (_body(req)! as Map)['name'];
        return FakeResponse(201, {'id': id, 'name': name, 'full_path': name});
      });
      final leaf = await repo.createCategoryPath([
        'SMD',
        'Thick Film',
      ], parent: const EntityRef(id: 2, name: 'Resistors'));
      expect(leaf.id, 12);
      expect(bodies, [
        {'name': 'SMD', 'parent': '/api/categories/2'},
        {'name': 'Thick Film', 'parent': '/api/categories/11'},
      ]);
    });

    test('vorhandene Ebenen werden wiederverwendet', () async {
      final bodies = <Object?>[];
      http.on('POST', '/api/categories', (req) async {
        bodies.add(_body(req));
        return FakeResponse(201, {'id': 50, 'name': 'Thick Film'});
      });
      final leaf = await repo.createCategoryPath(
        ['Passive Components', 'Resistors', 'Thick Film'],
        existing: const [
          EntityRef(id: 1, name: 'Passive Components'),
          EntityRef(id: 2, name: 'resistors', parentId: 1),
          // gleicher Name, aber andere Oberkategorie: nicht verwenden
          EntityRef(id: 9, name: 'Thick Film', parentId: 7),
        ],
      );
      expect(leaf.id, 50);
      expect(bodies, [
        {'name': 'Thick Film', 'parent': '/api/categories/2'},
      ]);
    });

    test('Kategorie auf oberster Ebene ohne parent', () async {
      http.on('POST', '/api/categories', (req) async {
        expect(_body(req), {'name': 'Neu'});
        return FakeResponse(201, {'id': 3, 'name': 'Neu'});
      });
      expect((await repo.createCategoryPath(['Neu'])).id, 3);
    });
  });
}
