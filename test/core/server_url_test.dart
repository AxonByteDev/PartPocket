import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/util/server_url.dart';

void main() {
  group('normalizeServerUrl', () {
    test('ergänzt https:// und entfernt Slash', () {
      expect(
        normalizeServerUrl('parts.example.com').toString(),
        'https://parts.example.com',
      );
      expect(
        normalizeServerUrl('  parts.example.com/  ').toString(),
        'https://parts.example.com',
      );
      expect(
        normalizeServerUrl('HTTPS://Parts.Example.com').toString(),
        'https://parts.example.com',
      );
    });

    test('behält Port und Unterpfad', () {
      expect(
        normalizeServerUrl('example.com:8443/partdb').toString(),
        'https://example.com:8443/partdb',
      );
      expect(
        normalizeServerUrl('example.com:443').toString(),
        'https://example.com',
      );
    });

    test('schneidet aus dem Browser kopierte Part-DB-Routen ab', () {
      expect(
        normalizeServerUrl('https://parts.example.com/de/part/12').toString(),
        'https://parts.example.com',
      );
      expect(
        normalizeServerUrl('parts.example.com/en/').toString(),
        'https://parts.example.com',
      );
      expect(
        normalizeServerUrl('parts.example.com/api/docs').toString(),
        'https://parts.example.com',
      );
      expect(
        normalizeServerUrl('example.com/partdb/de_DE/login').toString(),
        'https://example.com/partdb',
      );
    });

    test('lehnt http und andere Schemata ab', () {
      expect(
        () => normalizeServerUrl('http://parts.example.com'),
        throwsA(
          isA<InvalidServerUrlException>().having(
            (e) => e.reason,
            'reason',
            InvalidServerUrlReason.insecureScheme,
          ),
        ),
      );
      expect(
        () => normalizeServerUrl('ftp://parts.example.com'),
        throwsA(
          isA<InvalidServerUrlException>().having(
            (e) => e.reason,
            'reason',
            InvalidServerUrlReason.unsupportedScheme,
          ),
        ),
      );
    });

    test('lehnt leere und ungültige Eingaben ab', () {
      expect(
        () => normalizeServerUrl('   '),
        throwsA(
          isA<InvalidServerUrlException>().having(
            (e) => e.reason,
            'reason',
            InvalidServerUrlReason.empty,
          ),
        ),
      );
      expect(
        () => normalizeServerUrl('not a host'),
        throwsA(isA<InvalidServerUrlException>()),
      );
      expect(
        () => normalizeServerUrl('-bad-.com'),
        throwsA(isA<InvalidServerUrlException>()),
      );
    });

    test('serverUrlToString ohne Slash am Ende', () {
      expect(serverUrlToString(Uri.parse('https://a.b/')), 'https://a.b');
    });
  });
}
