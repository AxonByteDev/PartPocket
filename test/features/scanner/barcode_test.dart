import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/features/scanner/data/barcode_resolver.dart';
import 'package:partpocket/features/scanner/domain/barcode_parser.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fixtures.dart';

void main() {
  group('parseInternalBarcode (wie Part-DB BarcodeScanHelper)', () {
    final cases = <String, ScanTarget?>{
      // QR-Code-URLs (Host egal, auch partdb.changeme.invalid)
      'https://parts.example.com/scan/part/42': const PartTarget(42),
      'https://partdb.changeme.invalid/scan/lot/7/': const PartLotTarget(7),
      'http://x/sub/dir/scan/location/3': const StorageLocationTarget(3),
      'https://x/scan/Part/5': const PartTarget(5),
      'https://x/scan/unknown/5': null,
      // Code39
      'P0042': const PartTarget(42),
      'L0012': const PartLotTarget(12),
      'S0003': const StorageLocationTarget(3),
      'P000123456': const PartTarget(123456),
      'X0001': null, // unbekanntes Präfix
      'P001': null, // zu wenige Ziffern
      // Entwicklungsformat, inkl. ß statt - (Scanner mit dt. Layout)
      'L-000001': const PartLotTarget(1),
      'Lß000001': const PartLotTarget(1),
      // Altformate
      r'$L00336': const StorageLocationTarget(336),
      '0000123': const PartTarget(123),
      '00001234': const PartTarget(123), // 8. Ziffer = Prüfziffer
      // Kein internes Format
      'IPN-4711': null,
      '': null,
      '  P0042  ': const PartTarget(42),
    };
    cases.forEach((input, expected) {
      test(
        '"$input" → $expected',
        () => expect(parseInternalBarcode(input), expected),
      );
    });
  });

  group('BarcodeResolver', () {
    late FakeAdapter http;
    late BarcodeResolver resolver;

    setUp(() {
      http = FakeAdapter();
      resolver = BarcodeResolver(
        PartDbApi(
          createDio(
            baseUrl: Uri.parse('https://parts.example.com'),
            adapter: http,
          ),
        ),
      );
    });

    test('Bauteil-Etikett', () async {
      final d = await resolver.resolve('P0226');
      expect(d, isA<OpenPart>().having((d) => d.partId, 'id', 226));
      expect(http.requests, isEmpty); // keine API-Abfrage nötig
    });

    test(
      'Bestands-Etikett springt zum Bauteil und markiert den Bestand',
      () async {
        http.onJson(
          'GET',
          '/api/part_lots/221',
          200,
          fixture('part_lot_221.json'),
        );
        final d = await resolver.resolve(
          'https://parts.example.com/scan/lot/221',
        );
        expect(
          d,
          isA<OpenPart>()
              .having((d) => d.partId, 'part', 226)
              .having((d) => d.highlightLotId, 'lot', 221),
        );
      },
    );

    test('Lagerort-Etikett', () async {
      http.onJson('GET', '/api/storage_locations/32', 200, {
        'id': 32,
        'name': 'SB4',
        'full_path': 'Werkstatt → SB4',
      });
      final d = await resolver.resolve('S0032');
      expect(
        d,
        isA<OpenStorageLocation>().having(
          (d) => d.location.fullPath,
          'path',
          'Werkstatt → SB4',
        ),
      );
    });

    test('Benutzer-Barcode eines Bestands', () async {
      http.on('GET', '/api/part_lots', (req) async {
        expect(req.queryParameters['user_barcode'], 'ABC-123');
        return FakeResponse(200, [
          {'id': 221, 'amount': 3},
        ]);
      });
      http.onJson(
        'GET',
        '/api/part_lots/221',
        200,
        fixture('part_lot_221.json'),
      );
      final d = await resolver.resolve('ABC-123');
      expect(d, isA<OpenPart>().having((d) => d.partId, 'part', 226));
    });

    test('IPN (exakt)', () async {
      http.onJson('GET', '/api/part_lots', 200, []);
      http.on('GET', '/api/parts', (req) async {
        expect(req.queryParameters['ipn'], 'IPN-4711');
        return FakeResponse(200, [
          {'id': 9, 'name': 'X'},
        ]);
      });
      final d = await resolver.resolve('IPN-4711');
      expect(d, isA<OpenPart>().having((d) => d.partId, 'part', 9));
    });

    test('unbekannter Code', () async {
      http.onJson('GET', '/api/part_lots', 200, []);
      http.onJson('GET', '/api/parts', 200, []);
      await expectLater(
        resolver.resolve('nope'),
        throwsA(isA<UnknownBarcodeException>()),
      );
    });
  });
}
