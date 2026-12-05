import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/api_failure.dart';
import 'package:partpocket/features/auth/data/oauth_metadata.dart';

/// Echte Antwort einer Part-DB-2.15-Instanz hinter einem Reverse-Proxy ohne
/// TRUSTED_PROXIES (daher http://).
const realMetadata = {
  'issuer': 'http://parts.example.com',
  'authorization_endpoint': 'http://parts.example.com/oauth/authorize',
  'token_endpoint': 'http://parts.example.com/oauth/token',
  'scopes_supported': ['read_only', 'edit'],
  'response_types_supported': ['code'],
  'response_modes_supported': ['query'],
  'grant_types_supported': ['authorization_code', 'refresh_token'],
  'token_endpoint_auth_methods_supported': ['none'],
  'code_challenge_methods_supported': ['S256'],
  'registration_endpoint': 'http://parts.example.com/oauth/register',
};

void main() {
  final base = Uri.parse('https://parts.example.com');

  test('parst echte Metadaten und hebt http auf https an', () {
    final m = OAuthMetadata.parse(realMetadata, base);
    expect(
      m.authorizationEndpoint.toString(),
      'https://parts.example.com/oauth/authorize',
    );
    expect(m.tokenEndpoint.toString(), 'https://parts.example.com/oauth/token');
    expect(
      m.registrationEndpoint.toString(),
      'https://parts.example.com/oauth/register',
    );
    expect(m.upgradedToHttps, isTrue);
    expect(m.supportsDynamicRegistration, isTrue);
    expect(m.scopesSupported, ['read_only', 'edit']);
  });

  test('https-Metadaten ohne Registrierung', () {
    final m = OAuthMetadata.parse(
      {
        ...realMetadata,
        'authorization_endpoint': 'https://parts.example.com/oauth/authorize',
        'token_endpoint': 'https://parts.example.com/oauth/token',
      }..remove('registration_endpoint'),
      base,
    );
    expect(m.upgradedToHttps, isFalse);
    expect(m.supportsDynamicRegistration, isFalse);
  });

  test('lehnt Endpunkte auf fremdem Host ab', () {
    expect(
      () => OAuthMetadata.parse({
        ...realMetadata,
        'token_endpoint': 'https://evil.example.org/oauth/token',
      }, base),
      throwsA(isA<InsecureOAuthConfigFailure>()),
    );
  });

  test('lehnt Server ohne S256-PKCE ab', () {
    expect(
      () => OAuthMetadata.parse({
        ...realMetadata,
        'code_challenge_methods_supported': ['plain'],
      }, base),
      throwsA(isA<InsecureOAuthConfigFailure>()),
    );
  });

  test('fehlender Token-Endpunkt', () {
    expect(
      () => OAuthMetadata.parse(
        Map.of(realMetadata)..remove('token_endpoint'),
        base,
      ),
      throwsA(isA<InsecureOAuthConfigFailure>()),
    );
  });
}
