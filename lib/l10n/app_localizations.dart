import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'PartPocket'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Companion für Part-DB'**
  String get appSubtitle;

  /// No description provided for @onboardingHeadline.
  ///
  /// In de, this message translates to:
  /// **'Mit deiner Part-DB verbinden'**
  String get onboardingHeadline;

  /// No description provided for @onboardingIntro.
  ///
  /// In de, this message translates to:
  /// **'Gib die Adresse deiner selbstgehosteten Part-DB-Instanz ein.'**
  String get onboardingIntro;

  /// No description provided for @serverFieldLabel.
  ///
  /// In de, this message translates to:
  /// **'Server-Adresse'**
  String get serverFieldLabel;

  /// No description provided for @serverFieldHint.
  ///
  /// In de, this message translates to:
  /// **'parts.example.com'**
  String get serverFieldHint;

  /// No description provided for @connectButton.
  ///
  /// In de, this message translates to:
  /// **'Verbinden'**
  String get connectButton;

  /// No description provided for @checkingServer.
  ///
  /// In de, this message translates to:
  /// **'Verbindung wird geprüft …'**
  String get checkingServer;

  /// No description provided for @loginHeadline.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get loginHeadline;

  /// No description provided for @serverVersion.
  ///
  /// In de, this message translates to:
  /// **'Part-DB {version}'**
  String serverVersion(String version);

  /// No description provided for @changeServer.
  ///
  /// In de, this message translates to:
  /// **'Anderer Server'**
  String get changeServer;

  /// No description provided for @oauthLoginButton.
  ///
  /// In de, this message translates to:
  /// **'Mit Part-DB anmelden'**
  String get oauthLoginButton;

  /// No description provided for @oauthLoginExplanation.
  ///
  /// In de, this message translates to:
  /// **'Du meldest dich auf der Loginseite deiner Part-DB an (inkl. 2FA). Die App sieht dein Passwort nie.'**
  String get oauthLoginExplanation;

  /// No description provided for @useApiTokenInstead.
  ///
  /// In de, this message translates to:
  /// **'Stattdessen API-Token verwenden'**
  String get useApiTokenInstead;

  /// No description provided for @useOAuthInstead.
  ///
  /// In de, this message translates to:
  /// **'Zurück zur Anmeldung über Part-DB'**
  String get useOAuthInstead;

  /// No description provided for @oauthNotAvailable.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Server ist die Anmeldung per OAuth nicht aktiviert. Du kannst dich mit einem API-Token anmelden.'**
  String get oauthNotAvailable;

  /// No description provided for @oauthMisconfigured.
  ///
  /// In de, this message translates to:
  /// **'Der Server meldet unsichere OAuth-Adressen. Anmeldung per OAuth nicht möglich – bitte API-Token verwenden.'**
  String get oauthMisconfigured;

  /// No description provided for @httpsUpgradeWarning.
  ///
  /// In de, this message translates to:
  /// **'Hinweis für Admins: Der Server meldet seine OAuth-Adressen mit http:// statt https://. Die App verwendet automatisch https://. Ursache ist meist ein Reverse-Proxy – in Part-DB TRUSTED_PROXIES setzen.'**
  String get httpsUpgradeWarning;

  /// No description provided for @clientIdTitle.
  ///
  /// In de, this message translates to:
  /// **'Client-ID erforderlich'**
  String get clientIdTitle;

  /// No description provided for @clientIdExplanation.
  ///
  /// In de, this message translates to:
  /// **'Dieser Server erlaubt keine automatische App-Registrierung. Ein Admin muss in Part-DB unter /tools/oauth_clients einen öffentlichen Client anlegen und dir dessen Client-ID geben.'**
  String get clientIdExplanation;

  /// No description provided for @clientIdRedirect.
  ///
  /// In de, this message translates to:
  /// **'Redirect-URI: {uri}'**
  String clientIdRedirect(String uri);

  /// No description provided for @clientIdFieldLabel.
  ///
  /// In de, this message translates to:
  /// **'Client-ID'**
  String get clientIdFieldLabel;

  /// No description provided for @continueButton.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get continueButton;

  /// No description provided for @cancelButton.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancelButton;

  /// No description provided for @apiTokenHeadline.
  ///
  /// In de, this message translates to:
  /// **'Mit API-Token anmelden'**
  String get apiTokenHeadline;

  /// No description provided for @apiTokenFieldLabel.
  ///
  /// In de, this message translates to:
  /// **'API-Token'**
  String get apiTokenFieldLabel;

  /// No description provided for @apiTokenFieldHint.
  ///
  /// In de, this message translates to:
  /// **'tcp_…'**
  String get apiTokenFieldHint;

  /// No description provided for @apiTokenHowTo.
  ///
  /// In de, this message translates to:
  /// **'So erstellst du einen Token: Öffne in Part-DB deine Benutzereinstellungen und lege im Abschnitt „API-Tokens“ einen neuen Token an. Wähle mindestens die Stufe „Edit“, damit du Bestände ändern kannst.'**
  String get apiTokenHowTo;

  /// No description provided for @apiTokenInvalidFormat.
  ///
  /// In de, this message translates to:
  /// **'Das sieht nicht nach einem Part-DB-API-Token aus (beginnt mit „tcp_“).'**
  String get apiTokenInvalidFormat;

  /// No description provided for @scanQrButton.
  ///
  /// In de, this message translates to:
  /// **'QR-Code scannen'**
  String get scanQrButton;

  /// No description provided for @pasteButton.
  ///
  /// In de, this message translates to:
  /// **'Einfügen'**
  String get pasteButton;

  /// No description provided for @signInButton.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get signInButton;

  /// No description provided for @scanTokenTitle.
  ///
  /// In de, this message translates to:
  /// **'Token-QR-Code scannen'**
  String get scanTokenTitle;

  /// No description provided for @scanTokenHint.
  ///
  /// In de, this message translates to:
  /// **'Halte die Kamera auf einen QR-Code, der deinen API-Token enthält.'**
  String get scanTokenHint;

  /// No description provided for @homeTitle.
  ///
  /// In de, this message translates to:
  /// **'Übersicht'**
  String get homeTitle;

  /// No description provided for @loggedInAs.
  ///
  /// In de, this message translates to:
  /// **'Angemeldet als {user}'**
  String loggedInAs(String user);

  /// No description provided for @loggedIn.
  ///
  /// In de, this message translates to:
  /// **'Angemeldet'**
  String get loggedIn;

  /// No description provided for @serverLabel.
  ///
  /// In de, this message translates to:
  /// **'Server'**
  String get serverLabel;

  /// No description provided for @versionLabel.
  ///
  /// In de, this message translates to:
  /// **'Version'**
  String get versionLabel;

  /// No description provided for @authMethodLabel.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung'**
  String get authMethodLabel;

  /// No description provided for @authMethodOAuth.
  ///
  /// In de, this message translates to:
  /// **'OAuth2 (Token wird automatisch erneuert)'**
  String get authMethodOAuth;

  /// No description provided for @authMethodApiToken.
  ///
  /// In de, this message translates to:
  /// **'API-Token'**
  String get authMethodApiToken;

  /// No description provided for @logoutButton.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get logoutButton;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Abmelden?'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmBody.
  ///
  /// In de, this message translates to:
  /// **'Die Zugangsdaten werden von diesem Gerät gelöscht. Um den Zugriff auch auf dem Server zu widerrufen, entferne die App in deinen Part-DB-Benutzereinstellungen unter „Connected apps“ bzw. lösche den API-Token.'**
  String get logoutConfirmBody;

  /// No description provided for @comingSoon.
  ///
  /// In de, this message translates to:
  /// **'Bauteilsuche, Scanner und Bestandsänderungen folgen im nächsten Schritt.'**
  String get comingSoon;

  /// No description provided for @sessionExpired.
  ///
  /// In de, this message translates to:
  /// **'Deine Sitzung ist abgelaufen. Bitte melde dich erneut an.'**
  String get sessionExpired;

  /// No description provided for @errorUrlEmpty.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib eine Server-Adresse ein.'**
  String get errorUrlEmpty;

  /// No description provided for @errorUrlInsecure.
  ///
  /// In de, this message translates to:
  /// **'Aus Sicherheitsgründen werden nur HTTPS-Verbindungen unterstützt.'**
  String get errorUrlInsecure;

  /// No description provided for @errorUrlInvalid.
  ///
  /// In de, this message translates to:
  /// **'Das ist keine gültige Server-Adresse.'**
  String get errorUrlInvalid;

  /// No description provided for @errorUnreachable.
  ///
  /// In de, this message translates to:
  /// **'Server nicht erreichbar. Prüfe die Adresse und deine Internetverbindung.'**
  String get errorUnreachable;

  /// No description provided for @errorCertificate.
  ///
  /// In de, this message translates to:
  /// **'Das Zertifikat des Servers ist ungültig oder nicht vertrauenswürdig (z. B. abgelaufen oder selbstsigniert). Aus Sicherheitsgründen wird die Verbindung abgelehnt.'**
  String get errorCertificate;

  /// No description provided for @errorNotPartDb.
  ///
  /// In de, this message translates to:
  /// **'Unter dieser Adresse wurde keine Part-DB-Instanz gefunden.'**
  String get errorNotPartDb;

  /// No description provided for @errorApiUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Part-DB gefunden, aber die API ist nicht verfügbar. Möglicherweise ist die Instanz zu alt – bitte Part-DB aktualisieren.'**
  String get errorApiUnavailable;

  /// No description provided for @errorUnauthorized.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung fehlgeschlagen: Der Token ist ungültig, abgelaufen oder wurde widerrufen.'**
  String get errorUnauthorized;

  /// No description provided for @errorForbidden.
  ///
  /// In de, this message translates to:
  /// **'Keine Berechtigung. Dein Benutzer braucht in Part-DB die API-Berechtigung (Rechte → „Miscellaneous → API“), bzw. der Token eine höhere Stufe.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In de, this message translates to:
  /// **'Nicht gefunden.'**
  String get errorNotFound;

  /// No description provided for @errorServer.
  ///
  /// In de, this message translates to:
  /// **'Der Server hat einen Fehler gemeldet (HTTP {status}).'**
  String errorServer(int status);

  /// No description provided for @errorOAuthConfig.
  ///
  /// In de, this message translates to:
  /// **'Die OAuth-Konfiguration des Servers ist unsicher oder unvollständig.'**
  String get errorOAuthConfig;

  /// No description provided for @errorOAuth.
  ///
  /// In de, this message translates to:
  /// **'Die Anmeldung über Part-DB ist fehlgeschlagen.'**
  String get errorOAuth;

  /// No description provided for @errorUnknown.
  ///
  /// In de, this message translates to:
  /// **'Ein unerwarteter Fehler ist aufgetreten.'**
  String get errorUnknown;

  /// No description provided for @showDetails.
  ///
  /// In de, this message translates to:
  /// **'Details'**
  String get showDetails;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
