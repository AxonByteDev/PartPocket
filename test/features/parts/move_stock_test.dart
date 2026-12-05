import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/models/part.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/features/parts/data/parts_repository.dart';

import '../../helpers/fake_http.dart';

Map<String, dynamic> _loc(int id, String name) => {
  'id': id,
  'name': name,
  'full_path': 'Werkstatt → $name',
};

Map<String, dynamic> _lot(int id, double amount, int loc) => {
  'id': id,
  'amount': amount,
  'instock_unknown': false,
  'storage_location': _loc(loc, 'L$loc'),
};

Map<String, dynamic> _body(RequestOptions r) =>
    (r.data is String ? jsonDecode(r.data as String) : r.data)
        as Map<String, dynamic>;

void main() {
  late FakeAdapter http;
  late PartsRepository repo;
  const target = EntityRef(id: 2, name: 'L2', fullPath: 'Werkstatt → L2');

  setUp(() {
    http = FakeAdapter();
    repo = PartsRepository(
      PartDbApi(
        createDio(
          baseUrl: Uri.parse('https://parts.example.com'),
          adapter: http,
        ),
      ),
    );
    http.onJson('GET', '/api/part_lots/10', 200, _lot(10, 20, 1));
  });

  void partWith(List<Map<String, dynamic>> lots) => http.onJson(
    'GET',
    '/api/parts/5',
    200,
    {'id': 5, 'name': 'X', 'partLots': lots},
  );

  test('ganzer Bestand ohne Ziel-Bestand → Lagerort per IRI ändern', () async {
    partWith([_lot(10, 20, 1)]);
    late RequestOptions req;
    http.on('PATCH', '/api/part_lots/10', (r) async {
      req = r;
      return FakeResponse(200, _lot(10, 20, 2));
    });
    final to = await repo.moveStock(
      partId: 5,
      fromLotId: 10,
      target: target,
      amount: 20,
      integerOnly: true,
      comment: 'Umgelagert',
    );
    expect(_body(req), {'storage_location': '/api/storage_locations/2'});
    expect(req.contentType, 'application/merge-patch+json');
    expect(req.queryParameters['_comment'], 'Umgelagert');
    expect(to.storageLocation!.id, 2);
  });

  test(
    'Teilmenge ohne Ziel-Bestand → neuer Bestand, Quelle verringert',
    () async {
      partWith([_lot(10, 20, 1)]);
      late Map<String, dynamic> created;
      late String createType;
      http.on('POST', '/api/part_lots', (r) async {
        created = _body(r);
        createType = r.contentType!;
        return FakeResponse(201, _lot(11, 5, 2));
      });
      final patches = <Map<String, dynamic>>[];
      http.on('PATCH', '/api/part_lots/10', (r) async {
        patches.add(_body(r));
        return FakeResponse(200, _lot(10, 15, 1));
      });
      final to = await repo.moveStock(
        partId: 5,
        fromLotId: 10,
        target: target,
        amount: 5,
        integerOnly: true,
      );
      expect(created, {
        'part': '/api/parts/5',
        'storage_location': '/api/storage_locations/2',
        'amount': 5.0,
      });
      expect(createType, 'application/json');
      expect(patches, [
        {'amount': 15.0},
      ]);
      expect(to.id, 11);
    },
  );

  test(
    'Ziel hat schon einen Bestand → erst dort erhöhen, dann abziehen',
    () async {
      partWith([_lot(10, 20, 1), _lot(12, 3, 2)]);
      final order = <String>[];
      http.on('PATCH', '/api/part_lots/12', (r) async {
        order.add('12:${_body(r)['amount']}');
        return FakeResponse(200, _lot(12, 8, 2));
      });
      http.on('PATCH', '/api/part_lots/10', (r) async {
        order.add('10:${_body(r)['amount']}');
        return FakeResponse(200, _lot(10, 15, 1));
      });
      await repo.moveStock(
        partId: 5,
        fromLotId: 10,
        target: target,
        amount: 5,
        integerOnly: true,
      );
      expect(order, ['12:8.0', '10:15.0']);
    },
  );

  test('Fehler: gleicher Lagerort, zu viel, halbe Stück', () async {
    partWith([_lot(10, 20, 1)]);
    const same = EntityRef(id: 1, name: 'L1');
    Future<void> move(EntityRef t, double a) => repo.moveStock(
      partId: 5,
      fromLotId: 10,
      target: t,
      amount: a,
      integerOnly: true,
    );
    await expectLater(
      move(same, 1),
      throwsA(
        isA<StockChangeException>().having(
          (e) => e.error,
          'error',
          StockChangeError.sameLocation,
        ),
      ),
    );
    await expectLater(
      move(target, 21),
      throwsA(
        isA<StockChangeException>().having(
          (e) => e.error,
          'error',
          StockChangeError.insufficient,
        ),
      ),
    );
    await expectLater(
      move(target, 1.5),
      throwsA(
        isA<StockChangeException>().having(
          (e) => e.error,
          'error',
          StockChangeError.invalidAmount,
        ),
      ),
    );
    expect(http.requests.where((r) => r.method != 'GET'), isEmpty);
  });
}
