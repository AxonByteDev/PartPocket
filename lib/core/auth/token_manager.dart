import 'dart:async';

import 'package:dio/dio.dart';

import '../api/api_failure.dart';
import '../api/error_mapper.dart';
import 'credentials.dart';

/// Holt neue Tokens per `grant_type=refresh_token` vom Token-Endpunkt.
class TokenRefresher {
  TokenRefresher(this._dio, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// Eigene dio-Instanz OHNE Auth-Interceptor.
  final Dio _dio;
  final DateTime Function() _clock;

  Future<OAuthCredentials> refresh(OAuthCredentials current) async {
    final refreshToken = current.refreshToken;
    if (refreshToken == null) {
      throw const UnauthorizedFailure('no refresh token');
    }
    try {
      final res = await _dio.postUri<Map<String, dynamic>>(
        current.tokenEndpoint,
        data: {
          'grant_type': 'refresh_token',
          'refresh_token': refreshToken,
          'client_id': current.clientId,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      return parseTokenResponse(res.data!, current, _clock());
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      // RFC 6749 §5.2: invalid_grant (400) / invalid_client (401) =>
      // Refresh-Token ungültig, Nutzer muss sich neu anmelden.
      if (status == 400 || status == 401) {
        throw UnauthorizedFailure('refresh rejected: ${e.response?.data}');
      }
      throw mapDioException(e);
    }
  }

  static OAuthCredentials parseTokenResponse(
    Map<String, dynamic> json,
    OAuthCredentials previous,
    DateTime now,
  ) {
    final access = json['access_token'];
    if (access is! String || access.isEmpty) {
      throw const OAuthFailure('token response without access_token');
    }
    final expiresIn = (json['expires_in'] as num?)?.toInt() ?? 3600;
    return previous.copyWith(
      accessToken: access,
      // Part-DB rotiert Refresh-Tokens; fehlt einer, den alten behalten.
      refreshToken: json['refresh_token'] as String? ?? previous.refreshToken,
      expiresAt: now.add(Duration(seconds: expiresIn)),
    );
  }
}

/// Hält die aktuellen Zugangsdaten und sorgt dafür, dass gleichzeitige
/// Anfragen höchstens EINE Token-Erneuerung auslösen.
class TokenManager {
  TokenManager({
    required Credentials credentials,
    required TokenRefresher refresher,
    required Future<void> Function(Credentials) onCredentialsChanged,
    required void Function() onSessionExpired,
    DateTime Function()? clock,
  }) : _credentials = credentials,
       _refresher = refresher,
       _onCredentialsChanged = onCredentialsChanged,
       _onSessionExpired = onSessionExpired,
       _clock = clock ?? DateTime.now;

  Credentials _credentials;
  final TokenRefresher _refresher;
  final Future<void> Function(Credentials) _onCredentialsChanged;
  final void Function() _onSessionExpired;
  final DateTime Function() _clock;
  Future<Credentials>? _inFlight;

  Credentials get credentials => _credentials;

  /// Liefert einen gültigen Access-Token; erneuert ihn bei Bedarf vorab.
  Future<String> validAccessToken() async {
    final c = _credentials;
    if (c is OAuthCredentials &&
        c.isExpired(_clock()) &&
        c.refreshToken != null) {
      return (await _refresh()).accessToken;
    }
    return c.accessToken;
  }

  /// Nach einer 401-Antwort aufrufen. Gibt einen neuen Token zurück oder
  /// `null`, wenn kein Wiederholungsversuch sinnvoll ist.
  Future<String?> handleUnauthorized(String failedToken) async {
    final c = _credentials;
    // Inzwischen bereits erneuert (paralleler Request) -> neuen Token nutzen.
    if (c.accessToken != failedToken) return c.accessToken;
    if (c is! OAuthCredentials || c.refreshToken == null) {
      _onSessionExpired();
      return null;
    }
    try {
      return (await _refresh()).accessToken;
    } on UnauthorizedFailure {
      return null;
    }
  }

  Future<Credentials> _refresh() {
    return _inFlight ??= () async {
      try {
        final updated = await _refresher.refresh(
          _credentials as OAuthCredentials,
        );
        _credentials = updated;
        await _onCredentialsChanged(updated);
        return updated;
      } on UnauthorizedFailure {
        _onSessionExpired();
        rethrow;
      } finally {
        _inFlight = null;
      }
    }();
  }
}
