import 'package:dio/dio.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/dio_factory.dart';
import '../../../core/api/partdb_api.dart';
import '../../../core/auth/credentials.dart';
import '../../../core/auth/session_store.dart';
import '../../../core/config/server_profile.dart';
import '../../../core/util/server_url.dart';
import 'oauth_login_service.dart';
import 'server_discovery.dart';

/// Orchestriert den gesamten Login-Ablauf. Kennt keine Widgets.
class AuthRepository {
  AuthRepository({
    required SessionStore store,
    required ServerDiscoveryService discovery,
    required OAuthLoginService oauth,
    required Dio Function(Uri baseUrl, String token) tokenDioFactory,
  }) : _store = store,
       _discovery = discovery,
       _oauth = oauth,
       _tokenDio = tokenDioFactory;

  final SessionStore _store;
  final ServerDiscoveryService _discovery;
  final OAuthLoginService _oauth;
  final Dio Function(Uri baseUrl, String token) _tokenDio;

  /// Standard-Factory: dio mit festem Bearer-Token (ohne Refresh), nur für
  /// die Prüfung direkt nach dem Login.
  static Dio defaultTokenDio(Uri baseUrl, String token) =>
      createDio(baseUrl: baseUrl)
        ..options.headers['Authorization'] = 'Bearer $token';

  Future<Session?> restoreSession() => _store.loadActiveSession();

  /// Schritt 1+2: Eingabe normalisieren und Server prüfen.
  /// Wirft [InvalidServerUrlException] oder [ApiFailure].
  Future<ServerDiscovery> checkServer(String input) =>
      _discovery.discover(normalizeServerUrl(input));

  /// Schritt 3: OAuth2-Login. Wirft [ClientIdRequiredException], wenn eine
  /// Client-ID manuell eingegeben werden muss.
  Future<Session> loginWithOAuth(
    ServerDiscovery server, {
    String? manualClientId,
  }) async {
    final meta = server.oauth;
    if (meta == null) throw const OAuthFailure('OAuth not available');
    final clientId = await _oauth.resolveClientId(
      server.baseUrl,
      meta,
      manualClientId: manualClientId,
    );
    final credentials = await _oauth.authorize(server.baseUrl, meta, clientId);
    return _finish(
      server.baseUrl,
      credentials,
      userName: userNameFromJwt(credentials.accessToken),
    );
  }

  /// Schritt 4: Login mit persönlichem API-Token.
  Future<Session> loginWithApiToken(Uri baseUrl, String rawToken) async {
    final token = extractApiToken(rawToken);
    if (token == null) throw const UnauthorizedFailure('invalid token format');
    final api = PartDbApi(_tokenDio(baseUrl, token));
    final tokenInfo = await api.getCurrentApiToken(); // 401 bei ungültig
    return _finish(
      baseUrl,
      ApiTokenCredentials(token),
      userName: tokenInfo.userName,
    );
  }

  Future<Session> _finish(
    Uri baseUrl,
    Credentials credentials, {
    String? userName,
  }) async {
    final api = PartDbApi(_tokenDio(baseUrl, credentials.accessToken));
    // /api/info prüft zugleich, dass der Token für die API taugt
    // (403 = Benutzer hat keine API-Berechtigung).
    final info = await api.getInfo();
    final session = Session(
      profile: ServerProfile(
        id: serverUrlToString(baseUrl),
        baseUrl: baseUrl,
        displayName: info.title,
        serverVersion: info.version,
        userName: userName,
      ),
      credentials: credentials,
    );
    await _store.saveSession(session);
    return session;
  }

  Future<void> persistCredentials(String profileId, Credentials c) =>
      _store.updateCredentials(profileId, c);

  /// Schritt 5: Abmelden – lokale Tokens löschen.
  Future<void> logout() => _store.clearSession();
}

/// Extrahiert einen Part-DB-API-Token (`tcp_…`) aus einer Eingabe oder
/// einem gescannten QR-Code (auch wenn dieser zusätzlichen Text enthält).
String? extractApiToken(String raw) {
  final match = RegExp(r'tcp_[A-Za-z0-9]+').firstMatch(raw.trim());
  return match?.group(0);
}
