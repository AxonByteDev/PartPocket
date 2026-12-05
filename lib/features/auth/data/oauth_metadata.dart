import '../../../core/api/api_failure.dart';

/// OAuth-2.0-Server-Metadaten (RFC 8414) von
/// `/.well-known/oauth-authorization-server`.
class OAuthMetadata {
  const OAuthMetadata({
    required this.authorizationEndpoint,
    required this.tokenEndpoint,
    required this.scopesSupported,
    this.registrationEndpoint,
    this.upgradedToHttps = false,
  });

  final Uri authorizationEndpoint;
  final Uri tokenEndpoint;
  final Uri? registrationEndpoint;
  final List<String> scopesSupported;

  /// `true`, wenn der Server `http://`-URLs gemeldet hat und die App sie auf
  /// `https://` angehoben hat. Ursache ist fast immer ein Reverse-Proxy, dem
  /// Part-DB nicht vertraut (`TRUSTED_PROXIES`).
  final bool upgradedToHttps;

  bool get supportsDynamicRegistration => registrationEndpoint != null;

  /// Parst die Metadaten und prüft sie gegen die Server-Basis-URL [base].
  ///
  /// Sicherheitsregeln:
  /// * Alle Endpunkte müssen auf demselben Host wie [base] liegen.
  /// * `http://` auf demselben Host wird zu `https://` angehoben (die App hat
  ///   den Server bereits per HTTPS erreicht).
  /// * PKCE mit S256 muss unterstützt werden (falls angegeben).
  static OAuthMetadata parse(Map<String, dynamic> json, Uri base) {
    var upgraded = false;

    Uri endpoint(String key, {bool required = true}) {
      final raw = json[key];
      if (raw is! String || raw.isEmpty) {
        if (!required) return Uri();
        throw InsecureOAuthConfigFailure('missing $key');
      }
      var uri = Uri.parse(raw);
      if (uri.host.toLowerCase() != base.host.toLowerCase()) {
        throw InsecureOAuthConfigFailure('$key on foreign host ${uri.host}');
      }
      if (uri.scheme == 'http') {
        upgraded = true;
        uri = uri.replace(
            scheme: 'https', port: base.hasPort ? base.port : null);
      } else if (uri.scheme != 'https') {
        throw InsecureOAuthConfigFailure('$key has scheme ${uri.scheme}');
      }
      return uri;
    }

    final methods = json['code_challenge_methods_supported'];
    if (methods is List && !methods.contains('S256')) {
      throw const InsecureOAuthConfigFailure('S256 PKCE not supported');
    }

    final authorization = endpoint('authorization_endpoint');
    final token = endpoint('token_endpoint');
    final registration = endpoint('registration_endpoint', required: false);

    return OAuthMetadata(
      authorizationEndpoint: authorization,
      tokenEndpoint: token,
      registrationEndpoint: registration.host.isEmpty ? null : registration,
      scopesSupported: (json['scopes_supported'] as List?)
              ?.whereType<String>()
              .toList() ??
          const [],
      upgradedToHttps: upgraded,
    );
  }
}
