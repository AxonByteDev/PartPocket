import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/api_failure.dart';
import 'package:partpocket/core/api/auth_interceptor.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/core/auth/credentials.dart';
import 'package:partpocket/core/auth/token_manager.dart';

import '../helpers/fake_http.dart';

void main() {
  final now = DateTime.utc(2026, 12, 5, 12);
  final tokenEndpoint = Uri.parse('https://parts.example.com/oauth/token');
  final base = Uri.parse('https://parts.example.com');

  OAuthCredentials creds({
    String access = 'A1',
    Duration validFor = const Duration(minutes: 30),
    String? refresh = 'R1',
  }) => OAuthCredentials(
    accessToken: access,
    refreshToken: refresh,
    expiresAt: now.add(validFor),
    clientId: 'client',
    tokenEndpoint: tokenEndpoint,
  );

  late FakeAdapter http;
  late List<Credentials> saved;
  late int expiredCalls;
  late int refreshCalls;

  TokenManager manager(Credentials c) => TokenManager(
    credentials: c,
    refresher: TokenRefresher(createDio(adapter: http), clock: () => now),
    onCredentialsChanged: (c) async => saved.add(c),
    onSessionExpired: () => expiredCalls++,
    clock: () => now,
  );

  (PartDbApi, TokenManager) api(Credentials c) {
    final tokens = manager(c);
    final dio = createDio(baseUrl: base, adapter: http);
    dio.interceptors.add(AuthInterceptor(tokens, dio));
    return (PartDbApi(dio), tokens);
  }

  void tokenEndpointReturns(
    String access, {
    String refresh = 'R2',
    Duration delay = Duration.zero,
  }) {
    http.on('POST', '/oauth/token', (req) async {
      refreshCalls++;
      await Future<void>.delayed(delay);
      expect(req.contentType, startsWith('application/x-www-form-urlencoded'));
      expect(req.data, {
        'grant_type': 'refresh_token',
        'refresh_token': 'R1',
        'client_id': 'client',
      });
      return FakeResponse(200, {
        'token_type': 'Bearer',
        'expires_in': 3600,
        'access_token': access,
        'refresh_token': refresh,
      });
    });
  }

  /// /api/info akzeptiert nur den angegebenen Token.
  void infoAccepts(String token) {
    http.on('GET', '/api/info', (req) async {
      if (req.headers['Authorization'] == 'Bearer $token') {
        return FakeResponse(200, {'version': '2.15.0', 'title': 'Part-DB'});
      }
      return FakeResponse(401, {'title': 'Unauthorized'});
    });
  }

  setUp(() {
    http = FakeAdapter();
    saved = [];
    expiredCalls = 0;
    refreshCalls = 0;
  });

  test('gültiger Token wird direkt verwendet', () async {
    infoAccepts('A1');
    final (a, _) = api(creds());
    expect((await a.getInfo()).version, '2.15.0');
    expect(refreshCalls, 0);
  });

  test('abgelaufener Token wird vor dem Request erneuert', () async {
    tokenEndpointReturns('A2');
    infoAccepts('A2');
    final (a, tokens) = api(creds(validFor: const Duration(seconds: 10)));
    await a.getInfo();
    expect(refreshCalls, 1);
    final c = tokens.credentials as OAuthCredentials;
    expect(c.accessToken, 'A2');
    expect(c.refreshToken, 'R2');
    expect(c.expiresAt, now.add(const Duration(hours: 1)));
    expect(saved, hasLength(1));
  });

  test('401 führt zu Refresh und einmaliger Wiederholung', () async {
    tokenEndpointReturns('A2');
    infoAccepts('A2'); // A1 wurde serverseitig widerrufen
    final (a, _) = api(creds());
    await a.getInfo();
    expect(refreshCalls, 1);
    expect(http.requests.where((r) => r.uri.path == '/api/info'), hasLength(2));
  });

  test('parallele Requests lösen nur EINEN Refresh aus', () async {
    tokenEndpointReturns('A2', delay: const Duration(milliseconds: 50));
    infoAccepts('A2');
    final (a, _) = api(creds(validFor: Duration.zero));
    await Future.wait([a.getInfo(), a.getInfo(), a.getInfo()]);
    expect(refreshCalls, 1);
  });

  test('abgelehnter Refresh-Token -> Sitzung abgelaufen', () async {
    http.onJson('POST', '/oauth/token', 400, {
      'error': 'invalid_grant',
      'error_description': 'revoked',
    });
    infoAccepts('nobody');
    final (a, _) = api(creds(validFor: Duration.zero));
    await expectLater(a.getInfo(), throwsA(isA<UnauthorizedFailure>()));
    expect(expiredCalls, 1);
  });

  test('API-Token: 401 -> Sitzung abgelaufen, kein Refresh', () async {
    infoAccepts('other');
    final (a, _) = api(const ApiTokenCredentials('tcp_abc'));
    await expectLater(a.getInfo(), throwsA(isA<UnauthorizedFailure>()));
    expect(refreshCalls, 0);
    expect(expiredCalls, 1);
  });

  test('403 wird als ForbiddenFailure gemeldet, ohne Logout', () async {
    http.onJson('GET', '/api/info', 403, {
      'title': 'An error occurred',
      'detail': 'Access Denied.',
      'status': 403,
    });
    final (a, _) = api(creds());
    await expectLater(a.getInfo(), throwsA(isA<ForbiddenFailure>()));
    expect(expiredCalls, 0);
  });

  test('Netzwerkfehler beim Refresh beendet die Sitzung NICHT', () async {
    http.on(
      'POST',
      '/oauth/token',
      (req) async => throw DioException.connectionError(
        requestOptions: req,
        reason: 'offline',
      ),
    );
    final (a, _) = api(creds(validFor: Duration.zero));
    await expectLater(a.getInfo(), throwsA(isA<ServerUnreachableFailure>()));
    expect(expiredCalls, 0);
  });

  test('Credentials-Serialisierung ist verlustfrei', () {
    final c = creds();
    final back = Credentials.fromJson(c.toJson()) as OAuthCredentials;
    expect(back.accessToken, c.accessToken);
    expect(back.refreshToken, c.refreshToken);
    expect(back.expiresAt, c.expiresAt);
    expect(back.tokenEndpoint, c.tokenEndpoint);
    final t = Credentials.fromJson(const ApiTokenCredentials('tcp_x').toJson());
    expect(t, isA<ApiTokenCredentials>());
  });
}
