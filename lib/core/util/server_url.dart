/// Normalisierung der vom Nutzer eingegebenen Server-Adresse.
library;

class InvalidServerUrlException implements Exception {
  const InvalidServerUrlException(this.reason);

  final InvalidServerUrlReason reason;

  @override
  String toString() => 'InvalidServerUrlException($reason)';
}

enum InvalidServerUrlReason {
  empty,
  insecureScheme,
  unsupportedScheme,
  invalid,
}

/// Wandelt eine Eingabe wie `parts.example.com`, `https://parts.example.com/`
/// oder `parts.example.com/en/` in eine kanonische Basis-URL um
/// (`https://parts.example.com` bzw. mit Unterpfad, falls Part-DB in einem
/// Unterverzeichnis läuft).
///
/// Nur HTTPS ist erlaubt. Bekannte Part-DB-Unterseiten (Sprachpräfix,
/// `/api`, `/login`) werden entfernt, damit eine aus dem Browser kopierte URL
/// funktioniert.
Uri normalizeServerUrl(String input) {
  var text = input.trim();
  if (text.isEmpty) {
    throw const InvalidServerUrlException(InvalidServerUrlReason.empty);
  }

  final schemeMatch = RegExp(r'^([a-zA-Z][a-zA-Z0-9+.-]*)://').firstMatch(text);
  if (schemeMatch == null) {
    text = 'https://$text';
  } else {
    final scheme = schemeMatch.group(1)!.toLowerCase();
    if (scheme == 'http') {
      throw const InvalidServerUrlException(
        InvalidServerUrlReason.insecureScheme,
      );
    }
    if (scheme != 'https') {
      throw const InvalidServerUrlException(
        InvalidServerUrlReason.unsupportedScheme,
      );
    }
  }

  final Uri parsed;
  try {
    parsed = Uri.parse(text);
  } on FormatException {
    throw const InvalidServerUrlException(InvalidServerUrlReason.invalid);
  }

  final host = parsed.host.toLowerCase();
  if (host.isEmpty || host.contains(' ') || !_looksLikeHost(host)) {
    throw const InvalidServerUrlException(InvalidServerUrlReason.invalid);
  }

  final segments = parsed.pathSegments.where((s) => s.isNotEmpty).toList();
  // Alles ab bekannten Part-DB-Routen abschneiden.
  final cut = segments.indexWhere(
    (s) =>
        _localeSegment.hasMatch(s) ||
        const {
          'api',
          'login',
          'oauth',
          'part',
          'category',
          'user',
          'tools',
          'scan',
        }.contains(s.toLowerCase()),
  );
  final basePath = cut == -1 ? segments : segments.sublist(0, cut);

  return Uri(
    scheme: 'https',
    host: host,
    port: parsed.hasPort && parsed.port != 443 ? parsed.port : null,
    pathSegments: basePath.isEmpty ? null : basePath,
  );
}

/// Basis-URL als String ohne abschließenden Slash.
String serverUrlToString(Uri base) {
  final s = base.toString();
  return s.endsWith('/') ? s.substring(0, s.length - 1) : s;
}

final _localeSegment = RegExp(r'^[a-z]{2}(_[A-Z]{2})?$');

bool _looksLikeHost(String host) {
  // IPv6-Literal
  if (host.contains(':')) return true;
  return RegExp(
    r'^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)*$',
  ).hasMatch(host);
}
