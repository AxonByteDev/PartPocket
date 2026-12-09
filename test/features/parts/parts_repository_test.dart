import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/api_failure.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/models/part.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/core/api/parts_query.dart';
import 'package:partpocket/features/parts/data/parts_repository.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fixtures.dart';

Map<String, dynamic> part(int id, String name) => {'id': id, 'name': name};

void main() {
  late FakeAdapter http;
  late PartDbApi api;
  late PartsRepository repo;

  setUp(() {
    http = FakeAdapter();
    api = PartDbApi(
      createDio(baseUrl: Uri.parse('https://parts.example.com'), adapter: http),
    );
    repo = PartsRepository(api, pageSize: 2);
  });

  group('Suche', () {
    test('ohne Text: eine Abfrage, sortiert nach Name, mit Filtern', () async {
      http.on('GET', '/api/parts', (req) async {
        expect(req.queryParameters, {
          'page': 1,
          'itemsPerPage': 2,
          'order[name]': 'asc',
          'storage_location': '21++',
        });
        return FakeResponse(200, [part(1, 'A'), part(2, 'B')]);
      });
      const filter = PartSearchFilter(
        storageLocation: EntityRef(id: 21, name: 'Buch'),
      );
      final batch = await repo.search(filter, repo.initialCursor(filter));
      expect(batch.items.map((p) => p.name), ['A', 'B']);
      expect(batch.cursor.hasMore, isTrue); // Seite war voll
      expect(batch.cursor.nextPages, {PartTextField.name: 2});
    });

    test(
      'mit Text: Name/Beschreibung/MPN/IPN zusammengeführt ohne Duplikate',
      () async {
        http.on('GET', '/api/parts', (req) async {
          final q = req.queryParameters;
          if (q['name'] == '%esp%') {
            return FakeResponse(200, [part(1, 'ESP32'), part(2, 'ESP8266')]);
          }
          if (q['description'] == '%esp%') {
            return FakeResponse(200, [part(2, 'ESP8266'), part(3, 'Board')]);
          }
          if (q['manufacturer_product_number'] == '%esp%') {
            return FakeResponse(200, []);
          }
          if (q['ipn'] == '%esp%') return FakeResponse(200, [part(1, 'ESP32')]);
          fail('unexpected query $q');
        });
        const filter = PartSearchFilter(text: 'esp');
        final batch = await repo.search(filter, repo.initialCursor(filter));
        expect(batch.items.map((p) => p.id), [
          3,
          1,
          2,
        ]); // Board, ESP32, ESP8266
        expect(http.requests, hasLength(4));
        // Nur volle Seiten werden fortgesetzt
        expect(batch.cursor.nextPages, {
          PartTextField.name: 2,
          PartTextField.description: 2,
        });

        // Nächste Seite: bereits gesehene IDs werden ausgefiltert
        http.requests.clear();
        http.on(
          'GET',
          '/api/parts',
          (req) async =>
              FakeResponse(200, [part(3, 'Board'), part(4, 'ESP-Cam')]),
        );
        final next = await repo.search(
          filter,
          batch.cursor,
          seenIds: {1, 2, 3},
        );
        expect(next.items.map((p) => p.id), [4]);
        expect(http.requests, hasLength(2));
      },
    );
  });

  group('Bestand ändern', () {
    void lotAmount(double amount, {bool unknown = false}) =>
        http.onJson('GET', '/api/part_lots/221', 200, {
          ...fixture('part_lot_221.json') as Map<String, dynamic>,
          'amount': amount,
          'instock_unknown': unknown,
        });

    test(
      'Entnehmen: frischer Bestand, PATCH mit Merge-Patch und Kommentar',
      () async {
        lotAmount(10); // inzwischen am PC geändert (App zeigte z. B. 3)
        http.on('PATCH', '/api/part_lots/221', (req) async {
          expect(req.contentType, 'application/merge-patch+json');
          expect(req.queryParameters['_comment'], 'Projekt X');
          final body = req.data is String
              ? jsonDecode(req.data as String)
              : req.data;
          expect(body, {'amount': 8.0});
          return FakeResponse(200, {
            ...fixture('part_lot_221.json') as Map<String, dynamic>,
            'amount': 8,
          });
        });
        final lot = await repo.changeStock(
          lotId: 221,
          delta: -2,
          integerOnly: true,
          comment: ' Projekt X ',
        );
        expect(lot.amount, 8);
      },
    );

    test('Hinzufügen ohne Kommentar sendet keinen _comment', () async {
      lotAmount(3);
      http.on('PATCH', '/api/part_lots/221', (req) async {
        expect(req.queryParameters.containsKey('_comment'), isFalse);
        return FakeResponse(200, {'id': 221, 'amount': 8});
      });
      await repo.changeStock(
        lotId: 221,
        delta: 5,
        integerOnly: true,
        comment: '  ',
      );
    });

    test('nicht genug Bestand → kein PATCH', () async {
      lotAmount(1);
      await expectLater(
        repo.changeStock(lotId: 221, delta: -2, integerOnly: true),
        throwsA(
          isA<StockChangeException>()
              .having((e) => e.error, 'error', StockChangeError.insufficient)
              .having((e) => e.available, 'available', 1),
        ),
      );
      expect(http.requests.where((r) => r.method == 'PATCH'), isEmpty);
    });

    test('unbekannte Menge → kein PATCH', () async {
      lotAmount(0, unknown: true);
      await expectLater(
        repo.changeStock(lotId: 221, delta: 1, integerOnly: true),
        throwsA(
          isA<StockChangeException>().having(
            (e) => e.error,
            'error',
            StockChangeError.amountUnknown,
          ),
        ),
      );
    });

    test(
      'Bruchteile bei Stückzahlen und 0 werden abgelehnt (ohne Netzwerk)',
      () async {
        for (final d in [0.5, 0.0]) {
          await expectLater(
            repo.changeStock(lotId: 221, delta: d, integerOnly: true),
            throwsA(
              isA<StockChangeException>().having(
                (e) => e.error,
                'error',
                StockChangeError.invalidAmount,
              ),
            ),
          );
        }
        expect(http.requests, isEmpty);
      },
    );

    test('Dezimalmengen bei Maßeinheiten erlaubt', () async {
      lotAmount(2.5);
      http.onJson('PATCH', '/api/part_lots/221', 200, {
        'id': 221,
        'amount': 2.0,
      });
      final lot = await repo.changeStock(
        lotId: 221,
        delta: -0.5,
        integerOnly: false,
      );
      expect(lot.amount, 2.0);
    });

    test(
      'fehlende Berechtigung (Token nur Lesen) → ForbiddenFailure',
      () async {
        lotAmount(3);
        http.onJson('PATCH', '/api/part_lots/221', 403, {
          'title': 'An error occurred',
          'detail': 'Access Denied.',
          'status': 403,
        });
        await expectLater(
          repo.changeStock(lotId: 221, delta: -1, integerOnly: true),
          throwsA(isA<ForbiddenFailure>()),
        );
      },
    );
  });

  group('PartDbApi', () {
    test('resolveMediaUrl', () {
      expect(
        api.resolveMediaUrl('/media/part/x.pdf').toString(),
        'https://parts.example.com/media/part/x.pdf',
      );
      expect(
        api.resolveMediaUrl('//parts.example.com/media/cache/a.jpg').toString(),
        'https://parts.example.com/media/cache/a.jpg',
      );
      expect(
        api.resolveMediaUrl('https://www.mouser.com/a.jpg').toString(),
        'https://www.mouser.com/a.jpg',
      );
      expect(api.resolveMediaUrl(null), isNull);
    });

    test('Kategorien: alle Seiten, sortiert nach Pfad', () async {
      final big = PartsRepository(api).api; // gleiche API
      var calls = 0;
      http.on('GET', '/api/categories', (req) async {
        calls++;
        expect(req.queryParameters['properties[]'], [
          'id',
          'name',
          'full_path',
          'parent',
        ]);
        return FakeResponse(200, [
          {'id': 2, 'name': 'B', 'full_path': 'Z → B'},
          {'id': 1, 'name': 'A', 'full_path': 'A'},
        ]);
      });
      final cats = await big.getAllCategories();
      expect(cats.map((c) => c.id), [1, 2]);
      expect(calls, 1);
    });
  });

  group('Leeren Bestand entfernen', () {
    void lotAmount(double amount, {bool unknown = false}) =>
        http.onJson('GET', '/api/part_lots/221', 200, {
          ...fixture('part_lot_221.json') as Map<String, dynamic>,
          'amount': amount,
          'instock_unknown': unknown,
        });

    test(
      'Menge 0: DELETE auf den Bestand, Lagerort bleibt unberührt',
      () async {
        lotAmount(0);
        http.onJson('DELETE', '/api/part_lots/221', 204, null);
        await repo.deleteEmptyLot(221);
        expect(http.requests.map((r) => '${r.method} ${r.uri.path}'), [
          'GET /api/part_lots/221',
          'DELETE /api/part_lots/221',
        ]);
      },
    );

    test('inzwischen wieder befüllt: nichts löschen', () async {
      lotAmount(4);
      await expectLater(
        repo.deleteEmptyLot(221),
        throwsA(
          isA<StockChangeException>()
              .having((e) => e.error, 'error', StockChangeError.notEmpty)
              .having((e) => e.available, 'available', 4),
        ),
      );
      expect(http.requests.where((r) => r.method == 'DELETE'), isEmpty);
    });

    test('Menge unbekannt: nichts löschen', () async {
      lotAmount(0, unknown: true);
      await expectLater(
        repo.deleteEmptyLot(221),
        throwsA(
          isA<StockChangeException>().having(
            (e) => e.error,
            'error',
            StockChangeError.amountUnknown,
          ),
        ),
      );
      expect(http.requests.where((r) => r.method == 'DELETE'), isEmpty);
    });

    test('keine Berechtigung: ForbiddenFailure', () async {
      lotAmount(0);
      http.onJson('DELETE', '/api/part_lots/221', 403, {
        'title': 'Forbidden',
        'status': 403,
      });
      await expectLater(
        repo.deleteEmptyLot(221),
        throwsA(isA<ForbiddenFailure>()),
      );
    });
  });
}
