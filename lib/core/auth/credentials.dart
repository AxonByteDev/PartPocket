/// Zugangsdaten für einen Part-DB-Server. Wird ausschließlich im
/// sicheren Speicher (Keychain/Keystore) abgelegt.
sealed class Credentials {
  const Credentials();

  String get accessToken;

  Map<String, dynamic> toJson();

  static Credentials fromJson(Map<String, dynamic> json) {
    switch (json['type']) {
      case 'oauth':
        return OAuthCredentials.fromJson(json);
      case 'api_token':
        return ApiTokenCredentials(json['token'] as String);
      default:
        throw FormatException('Unknown credentials type: ${json['type']}');
    }
  }
}

/// Persönlicher API-Token aus den Part-DB-Benutzereinstellungen (`tcp_…`).
class ApiTokenCredentials extends Credentials {
  const ApiTokenCredentials(this.token);

  final String token;

  @override
  String get accessToken => token;

  @override
  Map<String, dynamic> toJson() => {'type': 'api_token', 'token': token};
}

/// Per OAuth2 (Authorization Code + PKCE) erhaltene Tokens.
class OAuthCredentials extends Credentials {
  const OAuthCredentials({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.clientId,
    required this.tokenEndpoint,
  });

  factory OAuthCredentials.fromJson(Map<String, dynamic> json) =>
      OAuthCredentials(
        accessToken: json['access_token'] as String,
        refreshToken: json['refresh_token'] as String?,
        expiresAt: DateTime.parse(json['expires_at'] as String),
        clientId: json['client_id'] as String,
        tokenEndpoint: Uri.parse(json['token_endpoint'] as String),
      );

  @override
  final String accessToken;
  final String? refreshToken;
  final DateTime expiresAt;
  final String clientId;
  final Uri tokenEndpoint;

  /// Token gilt als abgelaufen, wenn weniger als [leeway] Restlaufzeit bleibt.
  bool isExpired(DateTime now, {Duration leeway = const Duration(seconds: 60)}) =>
      !now.add(leeway).isBefore(expiresAt);

  OAuthCredentials copyWith({
    String? accessToken,
    String? refreshToken,
    DateTime? expiresAt,
  }) =>
      OAuthCredentials(
        accessToken: accessToken ?? this.accessToken,
        refreshToken: refreshToken ?? this.refreshToken,
        expiresAt: expiresAt ?? this.expiresAt,
        clientId: clientId,
        tokenEndpoint: tokenEndpoint,
      );

  @override
  Map<String, dynamic> toJson() => {
        'type': 'oauth',
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'expires_at': expiresAt.toUtc().toIso8601String(),
        'client_id': clientId,
        'token_endpoint': tokenEndpoint.toString(),
      };
}
