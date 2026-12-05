// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'PartPocket';

  @override
  String get appSubtitle => 'Companion für Part-DB';

  @override
  String get onboardingHeadline => 'Mit deiner Part-DB verbinden';

  @override
  String get onboardingIntro =>
      'Gib die Adresse deiner selbstgehosteten Part-DB-Instanz ein.';

  @override
  String get serverFieldLabel => 'Server-Adresse';

  @override
  String get serverFieldHint => 'parts.example.com';

  @override
  String get connectButton => 'Verbinden';

  @override
  String get checkingServer => 'Verbindung wird geprüft …';

  @override
  String get loginHeadline => 'Anmelden';

  @override
  String serverVersion(String version) {
    return 'Part-DB $version';
  }

  @override
  String get changeServer => 'Anderer Server';

  @override
  String get oauthLoginButton => 'Mit Part-DB anmelden';

  @override
  String get oauthLoginExplanation =>
      'Du meldest dich auf der Loginseite deiner Part-DB an (inkl. 2FA). Die App sieht dein Passwort nie.';

  @override
  String get useApiTokenInstead => 'Stattdessen API-Token verwenden';

  @override
  String get useOAuthInstead => 'Zurück zur Anmeldung über Part-DB';

  @override
  String get oauthNotAvailable =>
      'Auf diesem Server ist die Anmeldung per OAuth nicht aktiviert. Du kannst dich mit einem API-Token anmelden.';

  @override
  String get oauthMisconfigured =>
      'Der Server meldet unsichere OAuth-Adressen. Anmeldung per OAuth nicht möglich – bitte API-Token verwenden.';

  @override
  String get httpsUpgradeWarning =>
      'Hinweis für Admins: Der Server meldet seine OAuth-Adressen mit http:// statt https://. Die App verwendet automatisch https://. Ursache ist meist ein Reverse-Proxy – in Part-DB TRUSTED_PROXIES setzen.';

  @override
  String get clientIdTitle => 'Client-ID erforderlich';

  @override
  String get clientIdExplanation =>
      'Dieser Server erlaubt keine automatische App-Registrierung. Ein Admin muss in Part-DB unter /tools/oauth_clients einen öffentlichen Client anlegen und dir dessen Client-ID geben.';

  @override
  String clientIdRedirect(String uri) {
    return 'Redirect-URI: $uri';
  }

  @override
  String get clientIdFieldLabel => 'Client-ID';

  @override
  String get continueButton => 'Weiter';

  @override
  String get cancelButton => 'Abbrechen';

  @override
  String get apiTokenHeadline => 'Mit API-Token anmelden';

  @override
  String get apiTokenFieldLabel => 'API-Token';

  @override
  String get apiTokenFieldHint => 'tcp_…';

  @override
  String get apiTokenHowTo =>
      'So erstellst du einen Token: Öffne in Part-DB deine Benutzereinstellungen und lege im Abschnitt „API-Tokens“ einen neuen Token an. Wähle mindestens die Stufe „Edit“, damit du Bestände ändern kannst.';

  @override
  String get apiTokenInvalidFormat =>
      'Das sieht nicht nach einem Part-DB-API-Token aus (beginnt mit „tcp_“).';

  @override
  String get scanQrButton => 'QR-Code scannen';

  @override
  String get pasteButton => 'Einfügen';

  @override
  String get signInButton => 'Anmelden';

  @override
  String get scanTokenTitle => 'Token-QR-Code scannen';

  @override
  String get scanTokenHint =>
      'Halte die Kamera auf einen QR-Code, der deinen API-Token enthält.';

  @override
  String get homeTitle => 'Übersicht';

  @override
  String loggedInAs(String user) {
    return 'Angemeldet als $user';
  }

  @override
  String get loggedIn => 'Angemeldet';

  @override
  String get serverLabel => 'Server';

  @override
  String get versionLabel => 'Version';

  @override
  String get authMethodLabel => 'Anmeldung';

  @override
  String get authMethodOAuth => 'OAuth2 (Token wird automatisch erneuert)';

  @override
  String get authMethodApiToken => 'API-Token';

  @override
  String get logoutButton => 'Abmelden';

  @override
  String get logoutConfirmTitle => 'Abmelden?';

  @override
  String get logoutConfirmBody =>
      'Die Zugangsdaten werden von diesem Gerät gelöscht. Um den Zugriff auch auf dem Server zu widerrufen, entferne die App in deinen Part-DB-Benutzereinstellungen unter „Connected apps“ bzw. lösche den API-Token.';

  @override
  String get comingSoon =>
      'Bauteilsuche, Scanner und Bestandsänderungen folgen im nächsten Schritt.';

  @override
  String get sessionExpired =>
      'Deine Sitzung ist abgelaufen. Bitte melde dich erneut an.';

  @override
  String get errorUrlEmpty => 'Bitte gib eine Server-Adresse ein.';

  @override
  String get errorUrlInsecure =>
      'Aus Sicherheitsgründen werden nur HTTPS-Verbindungen unterstützt.';

  @override
  String get errorUrlInvalid => 'Das ist keine gültige Server-Adresse.';

  @override
  String get errorUnreachable =>
      'Server nicht erreichbar. Prüfe die Adresse und deine Internetverbindung.';

  @override
  String get errorCertificate =>
      'Das Zertifikat des Servers ist ungültig oder nicht vertrauenswürdig (z. B. abgelaufen oder selbstsigniert). Aus Sicherheitsgründen wird die Verbindung abgelehnt.';

  @override
  String get errorNotPartDb =>
      'Unter dieser Adresse wurde keine Part-DB-Instanz gefunden.';

  @override
  String get errorApiUnavailable =>
      'Part-DB gefunden, aber die API ist nicht verfügbar. Möglicherweise ist die Instanz zu alt – bitte Part-DB aktualisieren.';

  @override
  String get errorUnauthorized =>
      'Anmeldung fehlgeschlagen: Der Token ist ungültig, abgelaufen oder wurde widerrufen.';

  @override
  String get errorForbidden =>
      'Keine Berechtigung. Dein Benutzer braucht in Part-DB die API-Berechtigung (Rechte → „Miscellaneous → API“), bzw. der Token eine höhere Stufe.';

  @override
  String get errorNotFound => 'Nicht gefunden.';

  @override
  String errorServer(int status) {
    return 'Der Server hat einen Fehler gemeldet (HTTP $status).';
  }

  @override
  String get errorOAuthConfig =>
      'Die OAuth-Konfiguration des Servers ist unsicher oder unvollständig.';

  @override
  String get errorOAuth => 'Die Anmeldung über Part-DB ist fehlgeschlagen.';

  @override
  String get errorUnknown => 'Ein unerwarteter Fehler ist aufgetreten.';

  @override
  String get showDetails => 'Details';
}
