import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/api_failure.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/auth/credentials.dart';
import 'package:partpocket/features/auth/data/auth_repository.dart';
import 'package:partpocket/features/auth/data/oauth_login_service.dart';
import 'package:partpocket/features/auth/data/oauth_metadata.dart';
import 'package:partpocket/features/auth/data/server_discovery.dart';

import '../../helpers/fake_http.dart';
import 'oauth_metadata_test.dart' show realMetadata;

class FakeAuthClient implements AuthorizationClient {
  AuthorizationTokenRequest? lastRequest;
  Object? throwOnAuthorize;
  String accessToken = fakeJwt({
    'sub': 'alice',
    'scopes': ['edit'],
  });

  @override
  Future<AuthorizationTokenResponse> authorizeAndExchangeCode(
    AuthorizationTokenRequest request,
  ) async {
    lastRequest = request;
    if (throwOnAuthorize != null) throw throwOnAuthorize!;
    return AuthorizationTokenResponse(
      accessToken,
      'R1',
      DateTime.utc(2026, 12, 5, 13),
      null,
      'Bearer',
      ['edit'],
      null,
      null,
    );
  }
}

void main() {
  final base = Uri.parse('https://parts.example.com');
  final meta = OAuthMetadata.parse(realMetadata, base);

  late FakeAdapter http;
  late MemorySessionStore store;
  late FakeAuthClient authClient;
  late AuthRepository repo;

  setUp(() {
    http = FakeAdapter();
    store = MemorySessionStore();
    authClient = FakeAuthClient();
    final dio = createDio(adapter: http);
    repo = AuthRepository(
      store: store,
      discovery: ServerDiscoveryService(dio),
      oauth: OAuthLoginService(dio: dio, store: store, authClient: authClient),
      tokenDioFactory: (baseUrl, token) =>
          createDio(baseUrl: baseUrl, adapter: http)
            ..options.headers['Authorization'] = 'Bearer $token',
    );
    http.on('GET', '/api/info', (req) async {
      final auth = req.headers['Authorization'] as String?;
      if (auth == null) return FakeResponse(401, {'title': 'Unauthorized'});
      return FakeResponse(200, {'version': '2.15.0', 'title': 'Werkstatt'});
    });
  });

  ServerDiscovery server(OAuthMetadata? m) =>
      ServerDiscovery(baseUrl: base, oauth: m);

  group('OAuth', () {
    test(
      'registriert Client per DCR, meldet an und speichert Sitzung',
      () async {
        http.on('POST', '/oauth/register', (req) async {
          expect(req.data, contains('dev.axonbyte.partpocket:/oauth/callback'));
          return FakeResponse(201, {'client_id': 'dcr-123'});
        });

        final session = await repo.loginWithOAuth(server(meta));

        expect(store.clientIds[base.toString()], 'dcr-123');
        final req = authClient.lastRequest!;
        expect(req.clientId, 'dcr-123');
        expect(req.redirectUrl, OAuthConfig.redirectUrl);
        expect(
          req.serviceConfiguration!.authorizationEndpoint,
          'https://parts.example.com/oauth/authorize',
        );
        expect(req.scopes, ['read_only', 'edit']);

        expect(session.profile.userName, 'alice');
        expect(session.profile.serverVersion, '2.15.0');
        expect(session.profile.displayName, 'Werkstatt');
        final c = session.credentials as OAuthCredentials;
        expect(c.refreshToken, 'R1');
        expect(
          c.tokenEndpoint.toString(),
          'https://parts.example.com/oauth/token',
        );
        expect(store.session, isNotNull);
      },
    );

    test('verwendet gespeicherte Client-ID ohne neue Registrierung', () async {
      store.clientIds[base.toString()] = 'known';
      await repo.loginWithOAuth(server(meta));
      expect(authClient.lastRequest!.clientId, 'known');
      expect(
        http.requests.where((r) => r.uri.path == '/oauth/register'),
        isEmpty,
      );
    });

    test('ohne DCR wird eine manuelle Client-ID verlangt', () async {
      final noDcr = OAuthMetadata.parse(
        Map.of(realMetadata)..remove('registration_endpoint'),
        base,
      );
      await expectLater(
        repo.loginWithOAuth(server(noDcr)),
        throwsA(isA<ClientIdRequiredException>()),
      );
      await repo.loginWithOAuth(server(noDcr), manualClientId: ' manual-1 ');
      expect(authClient.lastRequest!.clientId, 'manual-1');
    });

    test('Abbruch durch Nutzer', () async {
      store.clientIds[base.toString()] = 'known';
      authClient.throwOnAuthorize = FlutterAppAuthUserCancelledException(
        code: 'authorize_and_exchange_code_failed',
        platformErrorDetails: FlutterAppAuthPlatformErrorDetails(),
      );
      await expectLater(
        repo.loginWithOAuth(server(meta)),
        throwsA(isA<LoginCancelledFailure>()),
      );
      expect(store.clientIds, isNotEmpty);
    });

    test('invalid_client löscht die gespeicherte Client-ID', () async {
      store.clientIds[base.toString()] = 'deleted-on-server';
      authClient.throwOnAuthorize = FlutterAppAuthPlatformException(
        code: 'authorize_and_exchange_code_failed',
        platformErrorDetails: FlutterAppAuthPlatformErrorDetails(
          error: 'invalid_client',
        ),
      );
      await expectLater(
        repo.loginWithOAuth(server(meta)),
        throwsA(isA<OAuthFailure>()),
      );
      expect(store.clientIds, isEmpty);
    });

    test('andere Plattformfehler werden zu OAuthFailure', () async {
      store.clientIds[base.toString()] = 'known';
      authClient.throwOnAuthorize = PlatformException(code: 'x');
      await expectLater(
        repo.loginWithOAuth(server(meta)),
        throwsA(isA<OAuthFailure>()),
      );
    });

    test('Benutzer ohne API-Recht -> ForbiddenFailure', () async {
      store.clientIds[base.toString()] = 'known';
      http.onJson('GET', '/api/info', 403, {'detail': 'Access Denied.'});
      await expectLater(
        repo.loginWithOAuth(server(meta)),
        throwsA(isA<ForbiddenFailure>()),
      );
      expect(store.session, isNull);
    });
  });

  group('API-Token', () {
    test('prüft Token und speichert Sitzung', () async {
      http.on('GET', '/api/tokens/current', (req) async {
        expect(req.headers['Authorization'], 'Bearer tcp_abc123');
        return FakeResponse(200, {
          'name': 'Handy',
          'user': {'id': 2, 'name': 'admin'},
          'valid_until': '2027-12-05T06:26:00+00:00',
          'level': 2,
        });
      });
      final s = await repo.loginWithApiToken(base, '  tcp_abc123\n');
      expect(s.profile.userName, 'admin');
      expect(s.credentials, isA<ApiTokenCredentials>());
      expect(store.session!.credentials.accessToken, 'tcp_abc123');
    });

    test('ungültiger Token', () async {
      http.onJson('GET', '/api/tokens/current', 401, {'title': 'Unauthorized'});
      await expectLater(
        repo.loginWithApiToken(base, 'tcp_wrong'),
        throwsA(isA<UnauthorizedFailure>()),
      );
      expect(store.session, isNull);
    });

    test('falsches Format wird ohne Netzwerk abgelehnt', () async {
      await expectLater(
        repo.loginWithApiToken(base, 'hallo'),
        throwsA(isA<UnauthorizedFailure>()),
      );
      expect(http.requests, isEmpty);
    });
  });

  test('Logout löscht Sitzung, behält Client-ID', () async {
    store.clientIds[base.toString()] = 'known';
    await repo.loginWithOAuth(server(meta));
    await repo.logout();
    expect(store.session, isNull);
    expect(store.clientIds, isNotEmpty);
  });

  group('Hilfsfunktionen', () {
    test('extractApiToken', () {
      expect(extractApiToken('tcp_abc'), 'tcp_abc');
      expect(extractApiToken('Token: tcp_AbC123 '), 'tcp_AbC123');
      expect(extractApiToken('abc'), isNull);
    });

    test('userNameFromJwt', () {
      expect(userNameFromJwt(fakeJwt({'sub': 'bob'})), 'bob');
      expect(userNameFromJwt('opaque-token'), isNull);
      expect(userNameFromJwt('a.b.c'), isNull);
    });
  });

  test('DioException wird nie an Aufrufer durchgereicht', () async {
    http.fail(
      'GET',
      '/api/tokens/current',
      DioException.connectionError(
        requestOptions: RequestOptions(),
        reason: 'x',
      ),
    );
    await expectLater(
      repo.loginWithApiToken(base, 'tcp_x'),
      throwsA(isA<ApiFailure>()),
    );
  });
}
