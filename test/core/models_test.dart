import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/models/part.dart';
import 'package:partpocket/core/api/parts_query.dart';

import '../helpers/fixtures.dart';

void main() {
  group('Part.fromJson (echte Antworten Part-DB 2.15)', () {
    test('Bauteil mit Parametern, Bestand und Lagerort', () {
      final p = Part.fromJson(fixture('part_226.json') as Map<String, dynamic>);
      expect(p.id, 226);
      expect(p.name, contains('ESP8266'));
      expect(p.parameters, isNotEmpty);
      final abm = p.parameters.firstWhere((x) => x.name == 'Abmessungen');
      expect(abm.formatted, '25 x 35 x 6 mm');
      expect(p.lots, hasLength(greaterThan(0)));
      expect(p.lots.first.storageLocation!.name, 'SB4');
      expect(p.lots.first.storageLocation!.fullPath, 'Werkstatt → SB4');
      expect(p.unit, isNull);
      expect(p.usesIntegerAmounts, isTrue);
    });

    test('Bauteil mit internen Anhängen (PDF + Bild)', () {
      final p = Part.fromJson(fixture('part_179.json') as Map<String, dynamic>);
      expect(p.masterPicture, isNotNull);
      expect(
        p.previewPicture!.thumbnailUrl,
        startsWith('//parts.example.com/media/cache/'),
      );
      expect(p.datasheet!.name, 'CHONGCD11XSERIES.pdf');
      expect(p.datasheet!.mediaUrl, startsWith('/media/part/'));
    });

    test('Liste', () {
      final list = (fixture('parts_list.json') as List)
          .map((e) => Part.fromJson(e as Map<String, dynamic>))
          .toList();
      expect(list, hasLength(3));
      expect(list.every((p) => p.name.isNotEmpty), isTrue);
    });

    test('Einkauf, Infoquelle, Gewicht, Datum (Bauteil 1)', () {
      final p = Part.fromJson(fixture('part_1.json') as Map<String, dynamic>);
      expect(p.mass, 0.016);
      expect(p.addedDate, DateTime.utc(2025, 1, 4, 7, 32, 59));
      expect(p.providerReference!.providerKey, 'mouser');
      expect(p.providerReference!.url, startsWith('https://www.mouser.de/'));
      expect(p.manufacturingStatus, isNull); // "" = nicht gesetzt
      expect(p.orderDetails, hasLength(1));
      final o = p.orderDetails.single;
      expect(o.supplier!.name, 'Mouser');
      expect(o.supplierPartNumber, '603-RC1206FR-070RL');
      expect(o.prices.map((x) => x.minQuantity), [1, 10, 100, 500, 2500, 5000]);
      expect(o.prices.first.pricePerUnit, closeTo(0.095, 1e-9));
      expect(o.prices.first.currencyIso, isNull); // = Basiswährung
    });

    test('Listenansicht: Orderdetails nur als Referenz → ausgeblendet', () {
      final p = Part.fromJson({
        'id': 1,
        'name': 'X',
        'orderdetails': [
          {'id': 1},
        ],
      });
      expect(p.orderDetails, isEmpty);
    });

    test('Status, Tags, Bestandsfelder', () {
      final p = Part.fromJson({
        'id': 1,
        'name': 'X',
        'manufacturing_status': 'nrfnd',
        'tags': 'smd, 0805,,  rot ',
        'partLots': [
          {
            'id': 1,
            'amount': 1,
            'user_barcode': 'ABC',
            'expiration_date': '2020-01-01T00:00:00+00:00',
            'last_stocktake_at': '2026-01-01T10:00:00+00:00',
            'owner': {'id': 3, 'name': 'max'},
          },
        ],
      });
      expect(p.manufacturingStatus, ManufacturingStatus.nrfnd);
      expect(p.tagList, ['smd', '0805', 'rot']);
      final lot = p.lots.single;
      expect(lot.userBarcode, 'ABC');
      expect(lot.isExpired(DateTime.utc(2026)), isTrue);
      expect(lot.owner!.name, 'max');
      expect(lot.lastStocktakeAt, isNotNull);
    });

    test('Bestand mit Bauteil-Referenz', () {
      final lot = PartLot.fromJson(fixture('part_lot_221.json'))!;
      expect(lot.id, 221);
      expect(lot.amount, 3.0);
      expect(lot.part!.id, 226);
    });

    test('tolerant gegenüber fehlenden Feldern', () {
      final p = Part.fromJson({
        'id': 1,
        'name': 'X',
        'partLots': [
          {'id': 2, 'amount': '4.5'},
          {'id': 3, 'amount': 1, 'instock_unknown': true},
        ],
      });
      expect(p.totalInstock, 4.5); // unbekannte Mengen nicht mitgezählt
      expect(p.lots.first.storageLocation, isNull);
      expect(p.parameters, isEmpty);
      expect(p.datasheet, isNull);
    });

    test('Parameter ohne formatted', () {
      final p = PartParameter.fromJson({
        'id': 1,
        'name': 'U',
        'value_typical': 5,
        'unit': 'V',
      })!;
      expect(p.formatted, '5 V');
    });

    test('Mindestbestand', () {
      final p = Part.fromJson({
        'id': 1,
        'name': 'X',
        'total_instock': 2,
        'minamount': 5,
      });
      expect(p.isBelowMinimum, isTrue);
    });
  });

  group('PartsQuery', () {
    test('Textsuche als "enthält", Unterelemente mit ++', () {
      final q = const PartsQuery(
        text: ' esp ',
        categoryId: 4,
        storageLocationId: 21,
      ).toQueryParameters(page: 2, itemsPerPage: 30);
      expect(q, {
        'page': 2,
        'itemsPerPage': 30,
        'order[name]': 'asc',
        'name': '%esp%',
        'category': '4++',
        'storage_location': '21++',
      });
    });

    test('exakte IPN-Suche ohne Unterelemente', () {
      final q = const PartsQuery(
        text: 'IPN-1',
        textField: PartTextField.ipn,
        exact: true,
        includeChildren: false,
        categoryId: 1,
      ).toQueryParameters(page: 1, itemsPerPage: 1);
      expect(q['ipn'], 'IPN-1');
      expect(q['category'], '1');
      expect(q.containsKey('name'), isFalse);
    });
  });
}
