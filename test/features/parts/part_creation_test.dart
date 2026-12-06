import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/api_failure.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/models/attachment_type.dart';
import 'package:partpocket/core/api/models/part.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/features/parts/data/part_creation_repository.dart';

import '../../helpers/fake_http.dart';

Map<String, dynamic> _body(RequestOptions r) =>
    (r.data is String ? jsonDecode(r.data as String) : r.data)
        as Map<String, dynamic>;

/// Anhangstypen wie auf der Test-Instanz (Part-DB 2.15).
const _types = [
  {'filetype_filter': 'image/*', 'name': 'Footprints', 'id': 1000},
  {'filetype_filter': '.x3d', 'name': 'Footprints (3D)', 'id': 1001},
  {'filetype_filter': 'image/*', 'name': 'Image', 'id': 1002},
  {
    'filetype_filter': 'application/pdf,image/*',
    'name': 'Datenblatt',
    'id': 1003,
  },
  {'filetype_filter': 'application/pdf', 'name': 'Datasheet', 'id': 1006},
];

void main() {
  test('Anhangstyp für Fotos: Name + nur Bilder bevorzugt', () {
    final types = _types
        .map(AttachmentTypeRef.fromJson)
        .whereType<AttachmentTypeRef>()
        .toList();
    expect(pickPhotoAttachmentType(types)!.id, 1002);
    expect(
      pickPhotoAttachmentType(types.where((t) => t.id != 1002).toList())!.id,
      1000,
    );
    expect(
      pickPhotoAttachmentType([
        const AttachmentTypeRef(
          id: 1,
          name: 'PDF',
          filetypeFilter: 'application/pdf',
        ),
      ]),
      isNull,
    );
  });

  test('Anhangstyp: beliebige Namen, nur der Dateifilter zählt', () {
    AttachmentTypeRef t(int id, String name, String filter) =>
        AttachmentTypeRef(id: id, name: name, filetypeFilter: filter);
    // Fantasienamen, Typ per Endung
    expect(
      pickPhotoAttachmentType([
        t(1, 'Unterlagen', 'application/pdf'),
        t(2, 'Sonstiges XY', '.JPG, .png'),
      ])!.id,
      2,
    );
    // leerer Filter = alles erlaubt
    expect(pickPhotoAttachmentType([t(5, 'Anhang', '')])!.id, 5);
    // PNG-only nimmt kein JPEG, aber ein PNG
    expect(pickPhotoAttachmentType([t(6, 'Bilder', 'image/png')]), isNull);
    expect(
      pickPhotoAttachmentType(
        [t(6, 'Bilder', 'image/png')],
        mimeType: 'image/png',
        extension: '.png',
      )!.id,
      6,
    );
    // Name bevorzugt, aber nur wenn der Filter passt
    expect(
      pickPhotoAttachmentType([
        t(7, 'Foto', 'application/pdf'),
        t(8, 'Kram', '*/*'),
      ])!.id,
      8,
    );
  });

  group('Bauteil anlegen', () {
    late FakeAdapter http;
    late PartCreationRepository repo;
    final requests = <String, Map<String, dynamic>>{};

    setUp(() {
      requests.clear();
      http = FakeAdapter();
      repo = PartCreationRepository(
        PartDbApi(
          createDio(
            baseUrl: Uri.parse('https://parts.example.com'),
            adapter: http,
          ),
        ),
      );
      http.on('POST', '/api/parts', (r) async {
        requests['part'] = _body(r);
        return FakeResponse(201, {'id': 77, 'name': 'Neu'});
      });
      http.on('POST', '/api/part_lots', (r) async {
        requests['lot'] = _body(r);
        return FakeResponse(201, {'id': 300, 'amount': 10});
      });
      http.onJson('GET', '/api/attachment_types', 200, _types);
    });

    test(
      'mit Bestand und Foto (Relationen als IRI, Foto als Data-URI)',
      () async {
        http.on('POST', '/api/attachments', (r) async {
          requests['att'] = _body(r);
          return FakeResponse(201, {'id': 900, 'name': 'foto.jpg'});
        });
        final result = await repo.createPart(
          const NewPartDraft(
            name: ' Neu ',
            category: EntityRef(id: 4, name: 'ICs'),
            description: 'Test',
            minAmount: 5,
            storageLocation: EntityRef(id: 21, name: 'Kiste'),
            amount: 10,
            photo: PhotoData(
              bytes: [1, 2, 3],
              filename: 'foto.jpg',
              mimeType: 'image/jpeg',
            ),
          ),
        );
        expect(result.part.id, 77);
        expect(result.lotError, isNull);
        expect(result.photoError, isNull);
        expect(requests['part'], {
          'name': 'Neu',
          'category': '/api/categories/4',
          'description': 'Test',
          'minamount': 5.0,
        });
        expect(requests['lot'], {
          'part': '/api/parts/77',
          'storage_location': '/api/storage_locations/21',
          'amount': 10.0,
        });
        expect(requests['att'], {
          'name': 'foto.jpg',
          'attachment_type': '/api/attachment_types/1002',
          'element': '/api/parts/77',
          'upload': {
            'data': 'data:image/jpeg;base64,AQID',
            'filename': 'foto.jpg',
            'becomePreviewIfEmpty': true,
          },
        });
      },
    );

    test('ohne Bestand/Foto: nur das Bauteil', () async {
      await repo.createPart(
        const NewPartDraft(
          name: 'X',
          category: EntityRef(id: 1, name: 'A'),
        ),
      );
      expect(requests.keys, ['part']);
    });

    test('Foto-Fehler: Bauteil trotzdem angelegt, Fehler gemeldet', () async {
      http.onJson('POST', '/api/attachments', 403, {'detail': 'Access Denied'});
      final result = await repo.createPart(
        const NewPartDraft(
          name: 'X',
          category: EntityRef(id: 1, name: 'A'),
          photo: PhotoData(
            bytes: [1],
            filename: 'a.jpg',
            mimeType: 'image/jpeg',
          ),
        ),
      );
      expect(result.part.id, 77);
      expect(result.photoError, isA<ForbiddenFailure>());
    });

    test('ohne Bauteil-Berechtigung: Fehler, nichts weiter', () async {
      http.onJson('POST', '/api/parts', 403, {'detail': 'Access Denied'});
      await expectLater(
        repo.createPart(
          const NewPartDraft(
            name: 'X',
            category: EntityRef(id: 1, name: 'A'),
            amount: 3,
          ),
        ),
        throwsA(isA<ForbiddenFailure>()),
      );
      expect(
        http.requests.where((r) => r.uri.path == '/api/part_lots'),
        isEmpty,
      );
    });
  });
}
