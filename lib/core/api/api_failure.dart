/// Fachliche Fehlerklassen der API-Schicht. Die UI übersetzt diese in
/// verständliche, lokalisierte Meldungen (siehe `failure_messages.dart`).
sealed class ApiFailure implements Exception {
  const ApiFailure([this.detail]);

  /// Technisches Detail (für "Details anzeigen"/Logs, nicht lokalisiert).
  final String? detail;

  @override
  String toString() => '$runtimeType${detail == null ? '' : ': $detail'}';
}

/// DNS-Fehler, keine Verbindung, Timeout.
class ServerUnreachableFailure extends ApiFailure {
  const ServerUnreachableFailure([super.detail]);
}

/// TLS-Zertifikat ungültig, abgelaufen, selbstsigniert, falscher Hostname.
class CertificateFailure extends ApiFailure {
  const CertificateFailure([super.detail]);
}

/// Server antwortet, ist aber (erkennbar) keine Part-DB-Instanz.
class NotPartDbFailure extends ApiFailure {
  const NotPartDbFailure([super.detail]);
}

/// Part-DB erreichbar, aber die API ist nicht nutzbar (z. B. 404 auf /api).
class ApiUnavailableFailure extends ApiFailure {
  const ApiUnavailableFailure([super.detail]);
}

/// 401: Token fehlt, ist ungültig, abgelaufen oder wurde widerrufen.
class UnauthorizedFailure extends ApiFailure {
  const UnauthorizedFailure([super.detail]);
}

/// 403: Angemeldet, aber ohne Berechtigung (Benutzerrechte oder Token-Level).
class ForbiddenFailure extends ApiFailure {
  const ForbiddenFailure([super.detail]);
}

/// 404 auf eine konkrete Ressource.
class NotFoundFailure extends ApiFailure {
  const NotFoundFailure([super.detail]);
}

/// 5xx.
class ServerErrorFailure extends ApiFailure {
  const ServerErrorFailure(this.statusCode, [super.detail]);
  final int statusCode;
}

/// Der Server liefert für OAuth unsichere/fremde Endpunkte.
class InsecureOAuthConfigFailure extends ApiFailure {
  const InsecureOAuthConfigFailure([super.detail]);
}

/// OAuth-Anmeldung abgebrochen.
class LoginCancelledFailure extends ApiFailure {
  const LoginCancelledFailure([super.detail]);
}

/// OAuth-Anmeldung fehlgeschlagen (Server hat abgelehnt, Redirect falsch …).
class OAuthFailure extends ApiFailure {
  const OAuthFailure([super.detail]);
}

/// Alles andere.
class UnknownFailure extends ApiFailure {
  const UnknownFailure([super.detail]);
}
