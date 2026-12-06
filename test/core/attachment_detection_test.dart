import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/models/part.dart';

Attachment _a(int id, String name, {String? url, String? path, bool? pic}) =>
    Attachment.fromJson({
      'id': id,
      'name': name,
      'media_url': ?url,
      'internal_path': ?path,
      'picture': ?pic,
    })!;

Part _part(List<Map<String, dynamic>> attachments) =>
    Part.fromJson({'id': 1, 'name': 'X', 'attachments': attachments});

void main() {
  test('Anhänge mit frei gewählten Namen werden erkannt', () {
    // Name ohne Endung, PDF nur am Pfad erkennbar
    expect(_a(1, 'Unterlagen', url: '/media/x/abc.PDF').isPdf, isTrue);
    expect(_a(2, 'Doku', path: '/media/x/doc.pdf?v=2').isPdf, isTrue);
    // Bild: Part-DB meldet es selbst
    expect(
      _a(3, 'Ansicht vorne', url: '/media/x/1', pic: true).looksLikeImage,
      isTrue,
    );
    expect(
      _a(4, 'foto', url: '/media/x/1.jpg', pic: false).looksLikeImage,
      isFalse,
    );
  });

  test('Datenblatt-Knopf: PDF bevorzugt, unabhängig vom Namen', () {
    final p = _part([
      {'id': 1, 'name': 'Bild', 'media_url': '/m/1.jpg', 'picture': true},
      {'id': 2, 'name': 'Hersteller-Link', 'media_url': 'https://x.de/p'},
      {'id': 3, 'name': 'Spezifikation', 'media_url': '/m/spec.pdf'},
      {'id': 4, 'name': 'Datasheet LM358', 'media_url': '/m/lm358.pdf'},
    ]);
    expect(p.datasheet!.id, 4);
    final q = _part([
      {'id': 3, 'name': 'Spezifikation', 'media_url': '/m/spec.pdf'},
    ]);
    expect(q.datasheet!.id, 3);
    final r = _part([
      {'id': 5, 'name': 'Datenblatt', 'media_url': 'https://x.de/ds?id=1'},
    ]);
    expect(r.datasheet!.id, 5);
    expect(
      _part([
        {'id': 6, 'name': 'Bild', 'media_url': '/m/1.png', 'picture': true},
      ]).datasheet,
      isNull,
    );
  });
}
