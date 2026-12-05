import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/core/util/safe_url.dart';

void main() {
  test('nur http(s) mit Host wird geöffnet', () {
    for (final ok in ['https://www.mouser.de/x', 'http://example.com']) {
      expect(parseSafeWebUri(ok), isNotNull, reason: ok);
    }
    for (final bad in [
      'tel:+491234',
      'sms:123',
      'intent://scan/#Intent;scheme=zxing;end',
      'file:///etc/passwd',
      'javascript:alert(1)',
      'otherapp://pay?amount=100',
      'https:///nohost',
      '',
      null,
    ]) {
      expect(parseSafeWebUri(bad), isNull, reason: bad);
    }
  });

  test('Medien-URLs: relativ → Server, fremde Schemata gesperrt', () {
    final api = PartDbApi(
      createDio(baseUrl: Uri.parse('https://parts.example.com')),
    );
    expect(
      api.resolveMediaUrl('/media/part/1.png').toString(),
      'https://parts.example.com/media/part/1.png',
    );
    expect(
      api.resolveMediaUrl('//parts.example.com/media/cache/x.png')!.scheme,
      'https',
    );
    expect(api.resolveMediaUrl('file:///data/x.png'), isNull);
    expect(api.resolveMediaUrl('content://media/1'), isNull);
  });
}
