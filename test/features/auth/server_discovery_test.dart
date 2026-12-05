import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/api_failure.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/features/auth/data/server_discovery.dart';

import '../../helpers/fake_http.dart';
import 'oauth_metadata_test.dart' show realMetadata;

void main() {
  late FakeAdapter http;
  late ServerDiscoveryService service;
  final base = Uri.parse('https://parts.example.com');

  const unauthorized = {
    'title': 'Unauthorized',
    'detail':
        'Authentication is required. Please pass a valid API token in the Authorization header.',
  };

  setUp(() {
    http = FakeAdapter();
    service = ServerDiscoveryService(createDio(adapter: http));
  });

  test('Part-DB mit OAuth (wie echte Instanz)', () async {
    http.onJson('GET', '/api/info', 401, unauthorized);
    http.onJson(
      'GET',
      '/.well-known/oauth-authorization-server',
      200,
      realMetadata,
    );

    final r = await service.discover(base);
    expect(r.oauthAvailable, isTrue);
    expect(r.oauth!.supportsDynamicRegistration, isTrue);
    expect(r.publicInfo, isNull);
  });

  test('Part-DB ohne OAuth', () async {
    http.onJson('GET', '/api/info', 401, unauthorized);
    final r = await service.discover(base);
    expect(r.oauthAvailable, isFalse);
    expect(r.oauthError, isNull);
  });

  test('anonymer Zugriff liefert Version', () async {
    http.onJson('GET', '/api/info', 200, {'version': '2.15.0', 'title': 'Lab'});
    final r = await service.discover(base);
    expect(r.publicInfo!.version, '2.15.0');
  });

  test('unsichere OAuth-Metadaten -> nur API-Token', () async {
    http.onJson('GET', '/api/info', 401, unauthorized);
    http.onJson('GET', '/.well-known/oauth-authorization-server', 200, {
      ...realMetadata,
      'token_endpoint': 'https://evil.example.org/token',
    });
    final r = await service.discover(base);
    expect(r.oauthAvailable, isFalse);
    expect(r.oauthError, isA<InsecureOAuthConfigFailure>());
  });

  test('beliebige Webseite ist keine Part-DB', () async {
    http.on(
      'GET',
      '/api/info',
      (_) async => FakeResponse(200, '<html>Hello</html>'),
    );
    expect(service.discover(base), throwsA(isA<NotPartDbFailure>()));
  });

  test('404 auf /api, Startseite ist Part-DB -> API nicht verfügbar', () async {
    http.on(
      'GET',
      '/',
      (_) async => FakeResponse(200, '<html><title>Part-DB</title></html>'),
    );
    expect(service.discover(base), throwsA(isA<ApiUnavailableFailure>()));
  });

  test('404 überall -> keine Part-DB', () async {
    expect(service.discover(base), throwsA(isA<NotPartDbFailure>()));
  });

  test('Netzwerkfehler -> nicht erreichbar', () async {
    http.fail('GET', '/api/info', const SocketException('Failed host lookup'));
    expect(service.discover(base), throwsA(isA<ServerUnreachableFailure>()));
  });

  test('TLS-Fehler -> Zertifikat', () async {
    http.fail(
      'GET',
      '/api/info',
      const HandshakeException('CERTIFICATE_VERIFY_FAILED'),
    );
    expect(service.discover(base), throwsA(isA<CertificateFailure>()));
  });

  test('Unterpfad-Installation', () async {
    http.onJson('GET', '/partdb/api/info', 401, unauthorized);
    final r = await service.discover(Uri.parse('https://example.com/partdb'));
    expect(r.baseUrl.path, '/partdb');
  });
}
