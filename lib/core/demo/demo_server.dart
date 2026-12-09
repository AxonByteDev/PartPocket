import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../auth/credentials.dart';
import '../auth/session_store.dart';
import '../config/server_profile.dart';
import 'demo_data.dart';

/// Demo-Server: beantwortet die Part-DB-Anfragen der App mit eingebauten
/// Beispieldaten, komplett im Speicher. Nichts verlässt das Gerät,
/// Änderungen sind nach dem Beenden der Demo verworfen.
///
/// Bildet nur die Endpunkte und Filter nach, die die App verwendet (siehe
/// `PartDbApi`), mit denselben JSON-Feldern wie Part-DB 2.15.
class DemoServer implements HttpClientAdapter {
  DemoServer({required bool german}) : data = DemoData(german: german);

  /// Host der Demo; `.invalid` ist laut RFC 2606 nie auflösbar.
  static const host = 'demo.partpocket.invalid';
  static final baseUrl = Uri.parse('https://$host/');

  /// Hochgeladene Fotos (Pfad → Bytes), für die Bildanzeige.
  static final uploads = <String, Uint8List>{};

  final DemoData data;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    // Etwas Verzögerung, damit Ladeanzeigen wie im echten Betrieb wirken.
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final uri = options.uri;
    if (uri.host != host) return _status(404);
    final path = uri.path.replaceFirst(RegExp('^/'), '');
    final q = options.queryParameters;
    final body = _body(options.data);

    try {
      return switch ((options.method, path.split('/'))) {
        ('GET', ['api', 'info']) => _json(data.info),
        ('GET', ['api', 'tokens', 'current']) => _json(data.token),
        ('GET', ['api', 'parts']) => _json(_page(data.findParts(q), q)),
        ('GET', ['api', 'parts', final id]) => _json(
          data.partJson(data.part(int.parse(id))),
        ),
        ('DELETE', ['api', 'parts', final id]) => _deleted(
          () => data.deletePart(int.parse(id)),
        ),
        ('GET', ['api', 'part_lots']) => _json(_page(data.findLots(q), q)),
        ('GET', ['api', 'part_lots', final id]) => _json(
          data.lotJson(data.lot(int.parse(id)), withPart: true),
        ),
        ('PATCH', ['api', 'part_lots', final id]) => _json(
          data.lotJson(data.patchLot(int.parse(id), body), withPart: true),
        ),
        ('DELETE', ['api', 'part_lots', final id]) => _deleted(
          () => data.deleteLot(int.parse(id)),
        ),
        ('POST', ['api', 'part_lots']) => _json(
          data.lotJson(data.createLot(body), withPart: true),
          201,
        ),
        ('GET', ['api', 'attachment_types']) => _json(data.attachmentTypes),
        ('POST', ['api', 'attachments']) => _json(_upload(body), 201),
        ('GET', ['api', 'projects']) => _json(
          _page(data.projects.map(data.projectJson).toList(), q),
        ),
        ('GET', ['api', 'projects', final id]) => _json(
          data.projectJson(data.project(int.parse(id))),
        ),
        ('GET', ['api', 'projects', final id, 'bom']) => _json(
          _page(data.bomJson(int.parse(id)), q),
        ),
        ('GET', ['api', 'info_providers']) => _json(data.infoProviders),
        ('POST', ['api', 'info_providers', 'search']) => _json(
          data.searchOffers(body),
          201,
        ),
        ('POST', ['api', 'info_providers', 'create_part']) => _json(
          data.createFromOffer(body),
        ),
        ('POST', ['api', 'categories']) => _json(
          data.createCategory(body),
          201,
        ),
        ('GET', ['api', 'categories']) => _json(
          _page(data.categories.map(data.entityJson).toList(), q),
        ),
        ('GET', ['api', 'storage_locations']) => _json(
          _page(data.locations.map(data.entityJson).toList(), q),
        ),
        ('GET', ['api', 'storage_locations', final id]) => _json(
          data.entityJson(data.location(int.parse(id))),
        ),
        ('GET', ['media', 'demo', final file]) => _media(file),
        _ => _status(404),
      };
    } on DemoNotFound {
      return _status(404);
    } on FormatException {
      return _status(400);
    }
  }

  Map<String, dynamic> _upload(Map<String, dynamic> body) {
    final upload = body['upload'];
    final dataUri = upload is Map ? upload['data'] : null;
    final match = dataUri is String
        ? RegExp(
            r'^data:([\w/+.-]+);base64,(.*)$',
            dotAll: true,
          ).firstMatch(dataUri)
        : null;
    if (match == null) throw const FormatException('upload');
    final bytes = base64Decode(match.group(2)!);
    final ext = match.group(1)!.contains('png') ? 'png' : 'jpg';
    final path = '/media/demo/upload_${uploads.length + 1}.$ext';
    uploads[path] = bytes;
    return data.addPhoto(
      partIri: body['element'] as String? ?? '',
      name: body['name'] as String? ?? 'Foto',
      mediaPath: path,
      becomePreview: upload is Map && upload['becomePreviewIfEmpty'] == true,
    );
  }

  ResponseBody _media(String file) {
    if (file.endsWith('.pdf')) {
      return ResponseBody.fromBytes(
        demoPdf(data.documentTitle(file)),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/pdf'],
        },
      );
    }
    if (file.endsWith('.zip')) {
      // Leeres ZIP-Archiv (End-of-central-directory-Record).
      return ResponseBody.fromBytes(
        Uint8List.fromList([0x50, 0x4B, 0x05, 0x06, ...List.filled(18, 0)]),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/zip'],
        },
      );
    }
    return _status(404);
  }

  static List<Map<String, dynamic>> _page(
    List<Map<String, dynamic>> all,
    Map<String, dynamic> q,
  ) {
    final per = int.tryParse('${q['itemsPerPage'] ?? 30}') ?? 30;
    final page = int.tryParse('${q['page'] ?? 1}') ?? 1;
    final start = (page - 1) * per;
    if (start >= all.length) return const [];
    return all.sublist(start, (start + per).clamp(0, all.length));
  }

  static Map<String, dynamic> _body(Object? data) => switch (data) {
    Map m => m.cast<String, dynamic>(),
    String s when s.isNotEmpty => (jsonDecode(s) as Map).cast(),
    _ => const {},
  };

  static ResponseBody _json(Object value, [int status = 200]) =>
      ResponseBody.fromString(
        jsonEncode(value),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );

  static ResponseBody _deleted(void Function() action) {
    action();
    return ResponseBody.fromString('', 204);
  }

  static ResponseBody _status(int status) => ResponseBody.fromString(
    jsonEncode({'title': 'Not Found', 'status': status}),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/problem+json'],
    },
  );

  @override
  void close({bool force = false}) {}
}

/// Profil-ID der Demo-Sitzung.
const demoProfileId = 'demo';

/// Sitzung der Demo; wird nie gespeichert.
final demoSession = Session(
  profile: ServerProfile(
    id: demoProfileId,
    baseUrl: DemoServer.baseUrl,
    displayName: 'PartPocket Demo',
    userName: 'demo',
    serverVersion: '2.21.3',
  ),
  credentials: const ApiTokenCredentials('demo'),
);

class DemoNotFound implements Exception {
  const DemoNotFound();
}

/// Ein einseitiges PDF mit [title], für Datenblätter und Schaltpläne der
/// Demo.
Uint8List demoPdf(String title) {
  String esc(String s) =>
      s.replaceAll(r'\', r'\\').replaceAll('(', r'\(').replaceAll(')', r'\)');
  final lines = [
    'BT /F1 28 Tf 60 740 Td (${esc(title)}) Tj ET',
    'BT /F1 14 Tf 60 705 Td (PartPocket Demo) Tj ET',
    '0.18 0.49 0.42 RG 3 w 60 690 m 552 690 l S',
    'BT /F1 12 Tf 60 660 Td (Sample document - not a real datasheet.) Tj ET',
    'BT /F1 12 Tf 60 640 Td (Beispieldokument - kein echtes Datenblatt.) Tj ET',
    '0.9 0.9 0.9 rg 60 300 492 300 re f',
    'BT /F1 12 Tf 250 445 Td (Diagram / Abbildung) Tj ET',
  ];
  final content = lines.join('\n');
  final objs = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R '
        '/Resources << /Font << /F1 5 0 R >> >> >>',
    '<< /Length ${latin1.encode(content).length} >>\nstream\n$content\nendstream',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica '
        '/Encoding /WinAnsiEncoding >>',
  ];
  final b = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objs.length; i++) {
    offsets.add(latin1.encode(b.toString()).length);
    b.write('${i + 1} 0 obj\n${objs[i]}\nendobj\n');
  }
  final xref = latin1.encode(b.toString()).length;
  b.write('xref\n0 ${objs.length + 1}\n0000000000 65535 f \n');
  for (final o in offsets) {
    b.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  b.write(
    'trailer\n<< /Size ${objs.length + 1} /Root 1 0 R >>\n'
    'startxref\n$xref\n%%EOF\n',
  );
  return Uint8List.fromList(latin1.encode(b.toString()));
}
