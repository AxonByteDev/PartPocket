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
}
