import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/api_failure.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/models/label.dart';
import 'package:partpocket/core/api/partdb_api.dart';

import '../helpers/fake_http.dart';

void main() {
  late FakeAdapter http;
  late PartDbApi api;

  setUp(() {
    http = FakeAdapter();
    api = PartDbApi(
      createDio(baseUrl: Uri.parse('https://parts.example.com'), adapter: http),
    );
  });

  test('Profile: ID aus @id der JSON-LD-Antwort, Filter nach Typ', () async {
    http.on('GET', '/api/label_profiles', (r) async {
      expect(r.headers['Accept'], 'application/ld+json');
      expect(r.queryParameters['options.supported_element'], 'storelocation');
      return FakeResponse(200, {
        'hydra:member': [
          {'@id': '/api/label_profiles/2', 'name': 'Lager-Dymo', 'options': []},
        ],
      }, 'application/ld+json');
    });
    final p = await api.getLabelProfiles(
      supporting: LabelElementType.storageLocation,
    );
    expect(p.single.id, 2);
    expect(p.single.name, 'Lager-Dymo');
  });

  test('PDF erzeugen: Anfrage wie von Part-DB 2.15 erwartet', () async {
    http.on('POST', '/api/labels/generate', (r) async {
      expect(r.headers['Accept'], 'application/json');
      final body = r.data is String ? jsonDecode(r.data as String) : r.data;
      expect(body, {
        'profileId': 1,
        'elementIds': '221',
        'elementType': 'part_lot',
      });
      return FakeResponse(200, '%PDF-1.7 test', 'application/pdf');
    });
    final pdf = await api.generateLabelPdf(
      profileId: 1,
      type: LabelElementType.partLot,
      ids: [221],
    );
    expect(utf8.decode(pdf), startsWith('%PDF-'));
  });

  test('kein PDF in der Antwort → Fehler', () async {
    http.on(
      'POST',
      '/api/labels/generate',
      (_) async => FakeResponse(200, '<html></html>'),
    );
    await expectLater(
      api.generateLabelPdf(profileId: 1, type: LabelElementType.part, ids: [1]),
      throwsA(isA<UnknownFailure>()),
    );
  });
}
