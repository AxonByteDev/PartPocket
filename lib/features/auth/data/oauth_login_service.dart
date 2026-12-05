import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_appauth/flutter_appauth.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/error_mapper.dart';
import '../../../core/auth/credentials.dart';
import '../../../core/auth/session_store.dart';
import 'oauth_metadata.dart';

/// Konstanten der OAuth-Integration.
abstract final class OAuthConfig {
  /// Private-Use-URI-Scheme (Reverse-DNS der Bundle-ID), von Part-DB
  /// ausdrücklich erlaubt. Muss in Info.plist (CFBundleURLSchemes) und
  /// android/app/build.gradle.kts (appAuthRedirectScheme) eingetragen sein.
  static const redirectScheme = 'dev.axonbyte.partpocket';
  static const redirectUrl = '$redirectScheme:/oauth/callback';
  static const clientName = 'PartPocket';

  /// Gewünschte Scopes; der Nutzer wählt auf der Zustimmungsseite final aus.
  /// `edit` wird für Bestandsänderungen benötigt.
  static const wantedScopes = ['read_only', 'edit'];
}

/// Wird geworfen, wenn der Server keine Selbstregistrierung erlaubt und noch
/// keine Client-ID bekannt ist. Die UI fragt dann nach einer manuell
/// angelegten Client-ID.
class ClientIdRequiredException implements Exception {
  const ClientIdRequiredException();
}

/// Abstraktion über flutter_appauth, damit die Logik testbar ist.
abstract interface class AuthorizationClient {
  Future<AuthorizationTokenResponse> authorizeAndExchangeCode(
    AuthorizationTokenRequest request,
  );
}

class FlutterAppAuthClient implements AuthorizationClient {
  const FlutterAppAuthClient([this._appAuth = const FlutterAppAuth()]);
  final FlutterAppAuth _appAuth;

  @override
  Future<AuthorizationTokenResponse> authorizeAndExchangeCode(
    AuthorizationTokenRequest request,
  ) => _appAuth.authorizeAndExchangeCode(request);
}

class OAuthLoginService {
  OAuthLoginService({
    required Dio dio,
    required SessionStore store,
    AuthorizationClient authClient = const FlutterAppAuthClient(),
    DateTime Function()? clock,
  }) : _dio = dio,
       _store = store,
       _authClient = authClient,
       _clock = clock ?? DateTime.now;

  final Dio _dio;
  final SessionStore _store;
  final AuthorizationClient _authClient;
  final DateTime Function() _clock;

  /// Liefert die `client_id` für diesen Server: gespeichert → manuell
  /// angegeben → per Dynamic Client Registration (RFC 7591) neu angelegt.
  Future<String> resolveClientId(
    Uri baseUrl,
    OAuthMetadata meta, {
    String? manualClientId,
  }) async {
    final manual = manualClientId?.trim();
    if (manual != null && manual.isNotEmpty) {
      await _store.saveClientId(baseUrl, manual);
      return manual;
    }
    final cached = await _store.loadClientId(baseUrl);
    if (cached != null) return cached;

    final endpoint = meta.registrationEndpoint;
    if (endpoint == null) throw const ClientIdRequiredException();

    final scopes = _scopes(meta);
    try {
      final res = await _dio.postUri<dynamic>(
        endpoint,
        data: jsonEncode({
          'client_name': OAuthConfig.clientName,
          'redirect_uris': [OAuthConfig.redirectUrl],
          if (scopes.isNotEmpty) 'scope': scopes.join(' '),
        }),
        options: Options(contentType: Headers.jsonContentType),
      );
      final data = res.data is String
          ? jsonDecode(res.data as String)
          : res.data;
      final id = (data as Map)['client_id'];
      if (id is! String || id.isEmpty) {
        throw const OAuthFailure('registration without client_id');
      }
      await _store.saveClientId(baseUrl, id);
      return id;
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// Öffnet die Part-DB-Loginseite im System-Browser-Sheet
  /// (ASWebAuthenticationSession / Custom Tab), PKCE erledigt AppAuth.
  Future<OAuthCredentials> authorize(
    Uri baseUrl,
    OAuthMetadata meta,
    String clientId,
  ) async {
    final AuthorizationTokenResponse res;
    try {
      res = await _authClient.authorizeAndExchangeCode(
        AuthorizationTokenRequest(
          clientId,
          OAuthConfig.redirectUrl,
          serviceConfiguration: AuthorizationServiceConfiguration(
            authorizationEndpoint: meta.authorizationEndpoint.toString(),
            tokenEndpoint: meta.tokenEndpoint.toString(),
          ),
          scopes: _scopes(meta),
        ),
      );
    } on FlutterAppAuthUserCancelledException catch (e) {
      throw LoginCancelledFailure(e.message);
    } on PlatformException catch (e) {
      final details = e is FlutterAppAuthPlatformException
          ? e.platformErrorDetails
          : null;
      final error = details?.error ?? '';
      // Client wurde auf dem Server gelöscht -> beim nächsten Versuch neu
      // registrieren.
      if (error == 'invalid_client' || error == 'unauthorized_client') {
        await _store.deleteClientId(baseUrl);
      }
      throw OAuthFailure(
        [
          error,
          details?.errorDescription,
          e.message,
        ].whereType<String>().where((s) => s.isNotEmpty).join(' – '),
      );
    }

    final access = res.accessToken;
    if (access == null) throw const OAuthFailure('no access token');
    return OAuthCredentials(
      accessToken: access,
      refreshToken: res.refreshToken,
      expiresAt:
          res.accessTokenExpirationDateTime ??
          _clock().add(const Duration(hours: 1)),
      clientId: clientId,
      tokenEndpoint: meta.tokenEndpoint,
    );
  }

  static List<String> _scopes(OAuthMetadata meta) {
    if (meta.scopesSupported.isEmpty) return OAuthConfig.wantedScopes;
    return OAuthConfig.wantedScopes
        .where(meta.scopesSupported.contains)
        .toList();
  }
}

/// Liest den Benutzernamen aus dem `sub`-Claim eines JWT-Access-Tokens
/// (Part-DB nutzt league/oauth2-server, dessen Access-Tokens JWTs sind).
/// Nur zur Anzeige – die Signatur wird NICHT geprüft.
String? userNameFromJwt(String token) {
  final parts = token.split('.');
  if (parts.length != 3) return null;
  try {
    final payload = utf8.decode(
      base64Url.decode(base64Url.normalize(parts[1])),
    );
    final json = jsonDecode(payload);
    final sub = json is Map ? json['sub'] : null;
    return sub is String && sub.isNotEmpty ? sub : null;
  } on Object {
    return null;
  }
}
