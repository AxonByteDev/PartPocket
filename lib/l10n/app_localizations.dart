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

  /// No description provided for @navParts.
  ///
  /// In de, this message translates to:
  /// **'Bauteile'**
  String get navParts;

  /// No description provided for @navScan.
  ///
  /// In de, this message translates to:
  /// **'Scannen'**
  String get navScan;

  /// No description provided for @navAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get navAccount;

  /// No description provided for @searchHint.
  ///
  /// In de, this message translates to:
  /// **'Name, Beschreibung, Herstellernr., IPN'**
  String get searchHint;

  /// No description provided for @filterCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get filterCategory;

  /// No description provided for @filterLocation.
  ///
  /// In de, this message translates to:
  /// **'Lagerort'**
  String get filterLocation;

  /// No description provided for @pickerSearchHint.
  ///
  /// In de, this message translates to:
  /// **'Filtern …'**
  String get pickerSearchHint;

  /// No description provided for @pickerEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Einträge'**
  String get pickerEmpty;

  /// No description provided for @clearFilter.
  ///
  /// In de, this message translates to:
  /// **'Filter entfernen'**
  String get clearFilter;

  /// No description provided for @noPartsFound.
  ///
  /// In de, this message translates to:
  /// **'Keine Bauteile gefunden.'**
  String get noPartsFound;

  /// No description provided for @retry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get retry;

  /// No description provided for @inStock.
  ///
  /// In de, this message translates to:
  /// **'Bestand: {amount}'**
  String inStock(String amount);

  /// No description provided for @amountUnknown.
  ///
  /// In de, this message translates to:
  /// **'Menge unbekannt'**
  String get amountUnknown;

  /// No description provided for @belowMinimum.
  ///
  /// In de, this message translates to:
  /// **'Unter Mindestbestand ({min})'**
  String belowMinimum(String min);

  /// No description provided for @sectionStock.
  ///
  /// In de, this message translates to:
  /// **'Bestand'**
  String get sectionStock;

  /// No description provided for @sectionParameters.
  ///
  /// In de, this message translates to:
  /// **'Parameter'**
  String get sectionParameters;

  /// No description provided for @sectionAttachments.
  ///
  /// In de, this message translates to:
  /// **'Anhänge'**
  String get sectionAttachments;

  /// No description provided for @sectionDetails.
  ///
  /// In de, this message translates to:
  /// **'Details'**
  String get sectionDetails;

  /// No description provided for @detailCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get detailCategory;

  /// No description provided for @detailManufacturer.
  ///
  /// In de, this message translates to:
  /// **'Hersteller'**
  String get detailManufacturer;

  /// No description provided for @detailMpn.
  ///
  /// In de, this message translates to:
  /// **'Herstellernummer'**
  String get detailMpn;

  /// No description provided for @detailIpn.
  ///
  /// In de, this message translates to:
  /// **'IPN'**
  String get detailIpn;

  /// No description provided for @detailFootprint.
  ///
  /// In de, this message translates to:
  /// **'Footprint'**
  String get detailFootprint;

  /// No description provided for @detailTags.
  ///
  /// In de, this message translates to:
  /// **'Tags'**
  String get detailTags;

  /// No description provided for @detailComment.
  ///
  /// In de, this message translates to:
  /// **'Kommentar'**
  String get detailComment;

  /// No description provided for @noLots.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Bauteil ist noch kein Bestand angelegt. Neue Bestände legst du vorerst in der Weboberfläche an.'**
  String get noLots;

  /// No description provided for @noStorageLocation.
  ///
  /// In de, this message translates to:
  /// **'Ohne Lagerort'**
  String get noStorageLocation;

  /// No description provided for @needsRefill.
  ///
  /// In de, this message translates to:
  /// **'Nachfüllen'**
  String get needsRefill;

  /// No description provided for @withdraw.
  ///
  /// In de, this message translates to:
  /// **'Entnehmen'**
  String get withdraw;

  /// No description provided for @add.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get add;

  /// No description provided for @stockChangeTitleWithdraw.
  ///
  /// In de, this message translates to:
  /// **'Entnehmen – {location}'**
  String stockChangeTitleWithdraw(String location);

  /// No description provided for @stockChangeTitleAdd.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen – {location}'**
  String stockChangeTitleAdd(String location);

  /// No description provided for @stockCurrent.
  ///
  /// In de, this message translates to:
  /// **'Aktuell: {amount}'**
  String stockCurrent(String amount);

  /// No description provided for @amountLabel.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get amountLabel;

  /// No description provided for @commentLabel.
  ///
  /// In de, this message translates to:
  /// **'Kommentar (optional)'**
  String get commentLabel;

  /// No description provided for @stockChanged.
  ///
  /// In de, this message translates to:
  /// **'Bestand aktualisiert: {amount}'**
  String stockChanged(String amount);

  /// No description provided for @errorStockUnknown.
  ///
  /// In de, this message translates to:
  /// **'Die Menge dieses Bestands ist in Part-DB als „unbekannt“ markiert. Bitte dort zuerst korrigieren.'**
  String get errorStockUnknown;

  /// No description provided for @errorStockInsufficient.
  ///
  /// In de, this message translates to:
  /// **'Nicht genug Bestand (verfügbar: {amount}).'**
  String errorStockInsufficient(String amount);

  /// No description provided for @errorStockInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine gültige Menge größer als 0 eingeben.'**
  String get errorStockInvalid;

  /// No description provided for @errorStockInvalidInteger.
  ///
  /// In de, this message translates to:
  /// **'Dieses Bauteil wird in ganzen Stück gezählt.'**
  String get errorStockInvalidInteger;

  /// No description provided for @errorStockForbidden.
  ///
  /// In de, this message translates to:
  /// **'Keine Berechtigung zum Ändern des Bestands. API-Token brauchen mindestens die Stufe „Edit“; bei der Anmeldung über Part-DB beim Zustimmen „edit“ wählen (ggf. ab- und neu anmelden).'**
  String get errorStockForbidden;

  /// No description provided for @openAttachmentFailed.
  ///
  /// In de, this message translates to:
  /// **'Anhang konnte nicht geöffnet werden.'**
  String get openAttachmentFailed;

  /// No description provided for @privateAttachment.
  ///
  /// In de, this message translates to:
  /// **'Nur in der Weboberfläche abrufbar'**
  String get privateAttachment;

  /// No description provided for @scanHint.
  ///
  /// In de, this message translates to:
  /// **'Halte die Kamera auf ein Part-DB-Etikett (QR-Code oder Barcode).'**
  String get scanHint;

  /// No description provided for @manualCodeLabel.
  ///
  /// In de, this message translates to:
  /// **'Code manuell eingeben'**
  String get manualCodeLabel;

  /// No description provided for @manualCodeHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. P0042, L0012 oder S0003'**
  String get manualCodeHint;

  /// No description provided for @lookUp.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get lookUp;

  /// No description provided for @resolving.
  ///
  /// In de, this message translates to:
  /// **'Wird gesucht …'**
  String get resolving;

  /// No description provided for @unknownBarcode.
  ///
  /// In de, this message translates to:
  /// **'Unbekannter Code: {code}'**
  String unknownBarcode(String code);

  /// No description provided for @cameraUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Kamera nicht verfügbar. Du kannst den Code unten manuell eingeben.'**
  String get cameraUnavailable;

  /// No description provided for @torch.
  ///
  /// In de, this message translates to:
  /// **'Taschenlampe'**
  String get torch;

  /// No description provided for @sectionPurchase.
  ///
  /// In de, this message translates to:
  /// **'Einkauf'**
  String get sectionPurchase;

  /// No description provided for @sectionComment.
  ///
  /// In de, this message translates to:
  /// **'Kommentar'**
  String get sectionComment;

  /// No description provided for @openInPartDb.
  ///
  /// In de, this message translates to:
  /// **'In Part-DB öffnen'**
  String get openInPartDb;

  /// No description provided for @openManufacturerPage.
  ///
  /// In de, this message translates to:
  /// **'Herstellerseite'**
  String get openManufacturerPage;

  /// No description provided for @orderNumber.
  ///
  /// In de, this message translates to:
  /// **'Bestellnr. {number}'**
  String orderNumber(String number);

  /// No description provided for @obsolete.
  ///
  /// In de, this message translates to:
  /// **'Nicht mehr lieferbar'**
  String get obsolete;

  /// No description provided for @priceTier.
  ///
  /// In de, this message translates to:
  /// **'ab {quantity}'**
  String priceTier(String quantity);

  /// No description provided for @pricesInclVat.
  ///
  /// In de, this message translates to:
  /// **'Preise inkl. MwSt.'**
  String get pricesInclVat;

  /// No description provided for @pricesExclVat.
  ///
  /// In de, this message translates to:
  /// **'Preise zzgl. MwSt.'**
  String get pricesExclVat;

  /// No description provided for @detailGtin.
  ///
  /// In de, this message translates to:
  /// **'GTIN'**
  String get detailGtin;

  /// No description provided for @detailMass.
  ///
  /// In de, this message translates to:
  /// **'Gewicht'**
  String get detailMass;

  /// No description provided for @detailUnit.
  ///
  /// In de, this message translates to:
  /// **'Maßeinheit'**
  String get detailUnit;

  /// No description provided for @detailMinAmount.
  ///
  /// In de, this message translates to:
  /// **'Mindestbestand'**
  String get detailMinAmount;

  /// No description provided for @detailId.
  ///
  /// In de, this message translates to:
  /// **'Part-DB-ID'**
  String get detailId;

  /// No description provided for @detailAdded.
  ///
  /// In de, this message translates to:
  /// **'Angelegt'**
  String get detailAdded;

  /// No description provided for @detailModified.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt geändert'**
  String get detailModified;

  /// No description provided for @detailSource.
  ///
  /// In de, this message translates to:
  /// **'Infoquelle'**
  String get detailSource;

  /// No description provided for @detailStatus.
  ///
  /// In de, this message translates to:
  /// **'Status'**
  String get detailStatus;

  /// No description provided for @detailCustomState.
  ///
  /// In de, this message translates to:
  /// **'Zustand'**
  String get detailCustomState;

  /// No description provided for @statusAnnounced.
  ///
  /// In de, this message translates to:
  /// **'Angekündigt'**
  String get statusAnnounced;

  /// No description provided for @statusActive.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get statusActive;

  /// No description provided for @statusNrfnd.
  ///
  /// In de, this message translates to:
  /// **'Nicht für Neuentwicklungen'**
  String get statusNrfnd;

  /// No description provided for @statusEol.
  ///
  /// In de, this message translates to:
  /// **'Auslaufend (EOL)'**
  String get statusEol;

  /// No description provided for @statusDiscontinued.
  ///
  /// In de, this message translates to:
  /// **'Abgekündigt'**
  String get statusDiscontinued;

  /// No description provided for @favorite.
  ///
  /// In de, this message translates to:
  /// **'Favorit'**
  String get favorite;

  /// No description provided for @needsReview.
  ///
  /// In de, this message translates to:
  /// **'Prüfung nötig'**
  String get needsReview;

  /// No description provided for @lotExpires.
  ///
  /// In de, this message translates to:
  /// **'Haltbar bis {date}'**
  String lotExpires(String date);

  /// No description provided for @lotExpired.
  ///
  /// In de, this message translates to:
  /// **'Abgelaufen seit {date}'**
  String lotExpired(String date);

  /// No description provided for @lotBarcode.
  ///
  /// In de, this message translates to:
  /// **'Barcode: {code}'**
  String lotBarcode(String code);

  /// No description provided for @lotStocktake.
  ///
  /// In de, this message translates to:
  /// **'Letzte Inventur: {date}'**
  String lotStocktake(String date);

  /// No description provided for @lotOwner.
  ///
  /// In de, this message translates to:
  /// **'Besitzer: {name}'**
  String lotOwner(String name);

  /// No description provided for @sourceUpdated.
  ///
  /// In de, this message translates to:
  /// **'Stand {date}'**
  String sourceUpdated(String date);

  /// No description provided for @showPartsInCategory.
  ///
  /// In de, this message translates to:
  /// **'Alle Bauteile dieser Kategorie'**
  String get showPartsInCategory;

  /// No description provided for @showPartsInLocation.
  ///
  /// In de, this message translates to:
  /// **'Alle Bauteile an diesem Lagerort'**
  String get showPartsInLocation;

  /// No description provided for @copiedToClipboard.
  ///
  /// In de, this message translates to:
  /// **'Kopiert: {value}'**
  String copiedToClipboard(String value);

  /// No description provided for @navInventory.
  ///
  /// In de, this message translates to:
  /// **'Inventur'**
  String get navInventory;

  /// No description provided for @inventorySpotTitle.
  ///
  /// In de, this message translates to:
  /// **'Stichprobe'**
  String get inventorySpotTitle;

  /// No description provided for @inventorySpotHint.
  ///
  /// In de, this message translates to:
  /// **'Ganz oben stehen Bestände, die noch nie oder am längsten nicht gezählt wurden. Antippen zum Zählen.'**
  String get inventorySpotHint;

  /// No description provided for @inventoryFullStart.
  ///
  /// In de, this message translates to:
  /// **'Vollinventur starten'**
  String get inventoryFullStart;

  /// No description provided for @inventoryFullTitle.
  ///
  /// In de, this message translates to:
  /// **'Vollinventur'**
  String get inventoryFullTitle;

  /// No description provided for @inventoryFullSince.
  ///
  /// In de, this message translates to:
  /// **'Läuft seit {date}'**
  String inventoryFullSince(String date);

  /// No description provided for @inventoryFullProgress.
  ///
  /// In de, this message translates to:
  /// **'{counted} von {total} gezählt'**
  String inventoryFullProgress(int counted, int total);

  /// No description provided for @inventoryFullFinish.
  ///
  /// In de, this message translates to:
  /// **'Beenden'**
  String get inventoryFullFinish;

  /// No description provided for @inventoryFinishTitle.
  ///
  /// In de, this message translates to:
  /// **'Vollinventur beenden?'**
  String get inventoryFinishTitle;

  /// No description provided for @inventoryFinishMessage.
  ///
  /// In de, this message translates to:
  /// **'{open} Bestände sind noch nicht gezählt. Die bisherigen Zählungen bleiben gespeichert.'**
  String inventoryFinishMessage(int open);

  /// No description provided for @inventoryFullDone.
  ///
  /// In de, this message translates to:
  /// **'Alles gezählt 🎉'**
  String get inventoryFullDone;

  /// No description provided for @inventoryShowCounted.
  ///
  /// In de, this message translates to:
  /// **'Gezählte anzeigen'**
  String get inventoryShowCounted;

  /// No description provided for @inventoryAllLocations.
  ///
  /// In de, this message translates to:
  /// **'Alle Lagerorte'**
  String get inventoryAllLocations;

  /// No description provided for @inventoryEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Bestände gefunden.'**
  String get inventoryEmpty;

  /// No description provided for @inventoryNeverCounted.
  ///
  /// In de, this message translates to:
  /// **'Noch nie gezählt'**
  String get inventoryNeverCounted;

  /// No description provided for @inventoryCountedOn.
  ///
  /// In de, this message translates to:
  /// **'Gezählt am {date}'**
  String inventoryCountedOn(String date);

  /// No description provided for @inventoryAmountUnknown.
  ///
  /// In de, this message translates to:
  /// **'Menge unbekannt'**
  String get inventoryAmountUnknown;

  /// No description provided for @countExpected.
  ///
  /// In de, this message translates to:
  /// **'Laut Part-DB: {amount}'**
  String countExpected(String amount);

  /// No description provided for @countFieldLabel.
  ///
  /// In de, this message translates to:
  /// **'Gezählte Menge'**
  String get countFieldLabel;

  /// No description provided for @countConfirm.
  ///
  /// In de, this message translates to:
  /// **'Stimmt'**
  String get countConfirm;

  /// No description provided for @countCorrect.
  ///
  /// In de, this message translates to:
  /// **'Korrigieren'**
  String get countCorrect;

  /// No description provided for @countDifference.
  ///
  /// In de, this message translates to:
  /// **'Abweichung: {diff}'**
  String countDifference(String diff);

  /// No description provided for @countSaved.
  ///
  /// In de, this message translates to:
  /// **'Zählung gespeichert'**
  String get countSaved;

  /// No description provided for @countInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine gültige Menge (0 oder mehr) eingeben.'**
  String get countInvalid;

  /// No description provided for @countOpenPart.
  ///
  /// In de, this message translates to:
  /// **'Bauteil öffnen'**
  String get countOpenPart;

  /// No description provided for @countDefaultComment.
  ///
  /// In de, this message translates to:
  /// **'Inventur'**
  String get countDefaultComment;

  /// No description provided for @navProjects.
  ///
  /// In de, this message translates to:
  /// **'Projekte'**
  String get navProjects;

  /// No description provided for @projectsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Projekte vorhanden.'**
  String get projectsEmpty;

  /// No description provided for @projectStatusDraft.
  ///
  /// In de, this message translates to:
  /// **'Entwurf'**
  String get projectStatusDraft;

  /// No description provided for @projectStatusPlanning.
  ///
  /// In de, this message translates to:
  /// **'In Planung'**
  String get projectStatusPlanning;

  /// No description provided for @projectStatusInProduction.
  ///
  /// In de, this message translates to:
  /// **'In Produktion'**
  String get projectStatusInProduction;

  /// No description provided for @projectStatusFinished.
  ///
  /// In de, this message translates to:
  /// **'Abgeschlossen'**
  String get projectStatusFinished;

  /// No description provided for @projectStatusArchived.
  ///
  /// In de, this message translates to:
  /// **'Archiviert'**
  String get projectStatusArchived;

  /// No description provided for @projectBuildCount.
  ///
  /// In de, this message translates to:
  /// **'Anzahl bauen'**
  String get projectBuildCount;

  /// No description provided for @projectBomTitle.
  ///
  /// In de, this message translates to:
  /// **'Stückliste · {count} Positionen'**
  String projectBomTitle(int count);

  /// No description provided for @projectPickedProgress.
  ///
  /// In de, this message translates to:
  /// **'{picked} von {total} gepickt'**
  String projectPickedProgress(int picked, int total);

  /// No description provided for @projectMissing.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Position hat zu wenig Bestand} other{{count} Positionen haben zu wenig Bestand}}'**
  String projectMissing(int count);

  /// No description provided for @projectAllAvailable.
  ///
  /// In de, this message translates to:
  /// **'Alles auf Lager'**
  String get projectAllAvailable;

  /// No description provided for @projectResetPicked.
  ///
  /// In de, this message translates to:
  /// **'Häkchen zurücksetzen'**
  String get projectResetPicked;

  /// No description provided for @projectBomEmpty.
  ///
  /// In de, this message translates to:
  /// **'Die Stückliste ist leer.'**
  String get projectBomEmpty;

  /// No description provided for @bomNeeded.
  ///
  /// In de, this message translates to:
  /// **'Benötigt {amount}'**
  String bomNeeded(String amount);

  /// No description provided for @bomAvailable.
  ///
  /// In de, this message translates to:
  /// **'Vorrat {amount}'**
  String bomAvailable(String amount);

  /// No description provided for @bomNoPart.
  ///
  /// In de, this message translates to:
  /// **'Kein Bauteil in Part-DB verknüpft'**
  String get bomNoPart;

  /// No description provided for @bomNoStock.
  ///
  /// In de, this message translates to:
  /// **'Kein Bestand'**
  String get bomNoStock;

  /// No description provided for @pickChooseLot.
  ///
  /// In de, this message translates to:
  /// **'Aus welchem Bestand entnehmen?'**
  String get pickChooseLot;

  /// No description provided for @pickMarkOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur abhaken'**
  String get pickMarkOnly;

  /// No description provided for @pickComment.
  ///
  /// In de, this message translates to:
  /// **'Projekt: {project} ({count}×)'**
  String pickComment(String project, int count);

  /// No description provided for @openPart.
  ///
  /// In de, this message translates to:
  /// **'Bauteil öffnen'**
  String get openPart;

  /// No description provided for @serversTitle.
  ///
  /// In de, this message translates to:
  /// **'Server'**
  String get serversTitle;

  /// No description provided for @addServer.
  ///
  /// In de, this message translates to:
  /// **'Server hinzufügen'**
  String get addServer;

  /// No description provided for @activeServer.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get activeServer;

  /// No description provided for @switchedServer.
  ///
  /// In de, this message translates to:
  /// **'Gewechselt zu {name}'**
  String switchedServer(String name);

  /// No description provided for @removeServer.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get removeServer;

  /// No description provided for @removeServerConfirm.
  ///
  /// In de, this message translates to:
  /// **'{name} entfernen? Die Zugangsdaten werden auf diesem Gerät gelöscht.'**
  String removeServerConfirm(String name);

  /// No description provided for @addServerCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen und zurück'**
  String get addServerCancel;

  /// No description provided for @offlineBanner.
  ///
  /// In de, this message translates to:
  /// **'Offline – gespeicherte Daten vom {date}'**
  String offlineBanner(String date);

  /// No description provided for @shoppingTitle.
  ///
  /// In de, this message translates to:
  /// **'Einkaufsliste'**
  String get shoppingTitle;

  /// No description provided for @shoppingEmpty.
  ///
  /// In de, this message translates to:
  /// **'Nichts zu bestellen. Hier erscheinen Bauteile unter Mindestbestand und Bestände, die in Part-DB als „Nachfüllen“ markiert sind.'**
  String get shoppingEmpty;

  /// No description provided for @shoppingMissing.
  ///
  /// In de, this message translates to:
  /// **'Fehlen {missing} · Mindestbestand {min} · vorhanden {have}'**
  String shoppingMissing(String missing, String min, String have);

  /// No description provided for @shoppingRefill.
  ///
  /// In de, this message translates to:
  /// **'Nachfüllen: {locations}'**
  String shoppingRefill(String locations);

  /// No description provided for @shoppingShare.
  ///
  /// In de, this message translates to:
  /// **'Liste teilen'**
  String get shoppingShare;

  /// No description provided for @shoppingOpenShop.
  ///
  /// In de, this message translates to:
  /// **'Beim Lieferanten öffnen'**
  String get shoppingOpenShop;

  /// No description provided for @projectShareMissing.
  ///
  /// In de, this message translates to:
  /// **'Fehlteile teilen'**
  String get projectShareMissing;

  /// No description provided for @projectMissingListTitle.
  ///
  /// In de, this message translates to:
  /// **'Fehlteile für {project} ({count}×)'**
  String projectMissingListTitle(String project, int count);

  /// No description provided for @move.
  ///
  /// In de, this message translates to:
  /// **'Umlagern'**
  String get move;

  /// No description provided for @moveTitle.
  ///
  /// In de, this message translates to:
  /// **'Umlagern – {location}'**
  String moveTitle(String location);

  /// No description provided for @moveTarget.
  ///
  /// In de, this message translates to:
  /// **'Ziel-Lagerort'**
  String get moveTarget;

  /// No description provided for @moveChooseTarget.
  ///
  /// In de, this message translates to:
  /// **'Ziel wählen …'**
  String get moveChooseTarget;

  /// No description provided for @moveAmountHint.
  ///
  /// In de, this message translates to:
  /// **'Ganzer Bestand: {amount}'**
  String moveAmountHint(String amount);

  /// No description provided for @moveDone.
  ///
  /// In de, this message translates to:
  /// **'Nach {location} umgelagert'**
  String moveDone(String location);

  /// No description provided for @moveComment.
  ///
  /// In de, this message translates to:
  /// **'Umgelagert: {from} → {to}'**
  String moveComment(String from, String to);

  /// No description provided for @errorMoveSameLocation.
  ///
  /// In de, this message translates to:
  /// **'Der Bestand liegt bereits dort. Bitte einen anderen Lagerort wählen.'**
  String get errorMoveSameLocation;

  /// No description provided for @errorMoveNoTarget.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Ziel-Lagerort wählen.'**
  String get errorMoveNoTarget;

  /// No description provided for @moreActions.
  ///
  /// In de, this message translates to:
  /// **'Weitere Aktionen'**
  String get moreActions;

  /// No description provided for @inventoryScan.
  ///
  /// In de, this message translates to:
  /// **'Etikett scannen'**
  String get inventoryScan;

  /// No description provided for @inventoryScanLocation.
  ///
  /// In de, this message translates to:
  /// **'Nur noch Lagerort {location}'**
  String inventoryScanLocation(String location);

  /// No description provided for @inventoryScanNoLots.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Bauteil gibt es keinen Bestand.'**
  String get inventoryScanNoLots;

  /// No description provided for @inventoryChooseLot.
  ///
  /// In de, this message translates to:
  /// **'Welchen Bestand zählen?'**
  String get inventoryChooseLot;

  /// No description provided for @photoAdd.
  ///
  /// In de, this message translates to:
  /// **'Foto hinzufügen'**
  String get photoAdd;

  /// No description provided for @photoChange.
  ///
  /// In de, this message translates to:
  /// **'Anderes Foto'**
  String get photoChange;

  /// No description provided for @photoRemove.
  ///
  /// In de, this message translates to:
  /// **'Foto entfernen'**
  String get photoRemove;

  /// No description provided for @photoCamera.
  ///
  /// In de, this message translates to:
  /// **'Kamera'**
  String get photoCamera;

  /// No description provided for @photoGallery.
  ///
  /// In de, this message translates to:
  /// **'Fotomediathek'**
  String get photoGallery;

  /// No description provided for @photoUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Kamera bzw. Fotos sind nicht verfügbar. Bitte den Zugriff in den Einstellungen erlauben.'**
  String get photoUnavailable;

  /// No description provided for @photoUploaded.
  ///
  /// In de, this message translates to:
  /// **'Foto hochgeladen'**
  String get photoUploaded;

  /// No description provided for @photoUploadFailed.
  ///
  /// In de, this message translates to:
  /// **'Foto konnte nicht hochgeladen werden'**
  String get photoUploadFailed;

  /// No description provided for @errorNoPhotoType.
  ///
  /// In de, this message translates to:
  /// **'In Part-DB gibt es keinen Anhangstyp für Bilder. Bitte unter Anhangstypen einen anlegen (Dateitypen image/*).'**
  String get errorNoPhotoType;

  /// No description provided for @newLot.
  ///
  /// In de, this message translates to:
  /// **'Neuer Bestand'**
  String get newLot;

  /// No description provided for @newLotDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung (optional)'**
  String get newLotDescription;

  /// No description provided for @newLotSave.
  ///
  /// In de, this message translates to:
  /// **'Bestand anlegen'**
  String get newLotSave;

  /// No description provided for @newLotCreated.
  ///
  /// In de, this message translates to:
  /// **'Bestand angelegt'**
  String get newLotCreated;

  /// No description provided for @errorCreateForbidden.
  ///
  /// In de, this message translates to:
  /// **'Keine Berechtigung zum Anlegen. API-Token brauchen mindestens die Stufe „Edit“; bei der Anmeldung über Part-DB „edit“ zustimmen.'**
  String get errorCreateForbidden;

  /// No description provided for @imageLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Bild konnte nicht geladen werden.'**
  String get imageLoadFailed;

  /// No description provided for @imageEnlarge.
  ///
  /// In de, this message translates to:
  /// **'Bild vergrößern'**
  String get imageEnlarge;

  /// No description provided for @bookOutButton.
  ///
  /// In de, this message translates to:
  /// **'Gepickte ausbuchen ({count})'**
  String bookOutButton(int count);

  /// No description provided for @bookOutHint.
  ///
  /// In de, this message translates to:
  /// **'Häkchen = Teil liegt bereit. Mit „Ausbuchen“ werden danach alle gepickten Positionen in Part-DB vom Bestand abgezogen – erst nach deiner Bestätigung.'**
  String get bookOutHint;

  /// No description provided for @bookOutTitle.
  ///
  /// In de, this message translates to:
  /// **'Ausbuchen prüfen'**
  String get bookOutTitle;

  /// No description provided for @bookOutIntro.
  ///
  /// In de, this message translates to:
  /// **'Diese Mengen werden für {project} ({count}×) vom Bestand abgezogen:'**
  String bookOutIntro(String project, int count);

  /// No description provided for @bookOutFrom.
  ///
  /// In de, this message translates to:
  /// **'{amount} aus {location}'**
  String bookOutFrom(String amount, String location);

  /// No description provided for @bookOutSkipped.
  ///
  /// In de, this message translates to:
  /// **'Wird übersprungen: nur {available} von {needed} vorhanden'**
  String bookOutSkipped(String available, String needed);

  /// No description provided for @bookOutContinue.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get bookOutContinue;

  /// No description provided for @bookOutConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Jetzt ausbuchen?'**
  String get bookOutConfirmTitle;

  /// No description provided for @bookOutConfirmBody.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Position wird} other{{count} Positionen werden}} in Part-DB vom Bestand abgezogen. Rückgängig machen geht nur über „Hinzufügen“.'**
  String bookOutConfirmBody(int count);

  /// No description provided for @bookOutConfirmButton.
  ///
  /// In de, this message translates to:
  /// **'Ja, ausbuchen'**
  String get bookOutConfirmButton;

  /// No description provided for @bookOutNothing.
  ///
  /// In de, this message translates to:
  /// **'Für keine gepickte Position ist genug Bestand vorhanden.'**
  String get bookOutNothing;

  /// No description provided for @bookOutProgress.
  ///
  /// In de, this message translates to:
  /// **'Buche aus … {done} von {total}'**
  String bookOutProgress(int done, int total);

  /// No description provided for @bookOutDone.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Position ausgebucht} other{{count} Positionen ausgebucht}}'**
  String bookOutDone(int count);

  /// No description provided for @bookOutFailed.
  ///
  /// In de, this message translates to:
  /// **'Nicht ausgebucht: {items}'**
  String bookOutFailed(String items);

  /// No description provided for @bomWithdrawn.
  ///
  /// In de, this message translates to:
  /// **'Ausgebucht'**
  String get bomWithdrawn;

  /// No description provided for @documentLoading.
  ///
  /// In de, this message translates to:
  /// **'Dokument wird geladen …'**
  String get documentLoading;

  /// No description provided for @documentTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist zu groß, um sie in der App anzuzeigen.'**
  String get documentTooLarge;

  /// No description provided for @documentOpenInBrowser.
  ///
  /// In de, this message translates to:
  /// **'Im Browser öffnen'**
  String get documentOpenInBrowser;

  /// No description provided for @documentShare.
  ///
  /// In de, this message translates to:
  /// **'Teilen oder speichern'**
  String get documentShare;

  /// No description provided for @documentRenderFailed.
  ///
  /// In de, this message translates to:
  /// **'Das PDF lässt sich nicht anzeigen.'**
  String get documentRenderFailed;

  /// No description provided for @projectDocuments.
  ///
  /// In de, this message translates to:
  /// **'Dokumente ({count})'**
  String projectDocuments(int count);

  /// No description provided for @documentNotViewable.
  ///
  /// In de, this message translates to:
  /// **'Diese Datei kann die App nicht selbst anzeigen. Du kannst sie teilen, speichern oder im Browser öffnen.'**
  String get documentNotViewable;

  /// No description provided for @demoButton.
  ///
  /// In de, this message translates to:
  /// **'Demo ausprobieren'**
  String get demoButton;

  /// No description provided for @demoHint.
  ///
  /// In de, this message translates to:
  /// **'Ohne eigenen Server, mit Beispieldaten. Es wird nichts gespeichert.'**
  String get demoHint;

  /// No description provided for @demoBanner.
  ///
  /// In de, this message translates to:
  /// **'Demo mit Beispieldaten – Änderungen werden nicht gespeichert.'**
  String get demoBanner;

  /// No description provided for @demoEnd.
  ///
  /// In de, this message translates to:
  /// **'Demo beenden'**
  String get demoEnd;

  /// No description provided for @chooseLocation.
  ///
  /// In de, this message translates to:
  /// **'Lagerort wählen …'**
  String get chooseLocation;

  /// No description provided for @lotDelete.
  ///
  /// In de, this message translates to:
  /// **'Bestand entfernen'**
  String get lotDelete;

  /// No description provided for @lotDeleteConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Leeren Bestand entfernen?'**
  String get lotDeleteConfirmTitle;

  /// No description provided for @lotDeleteConfirmBody.
  ///
  /// In de, this message translates to:
  /// **'Der Bestand in „{location}“ wird aus diesem Bauteil entfernt. Der Lagerort selbst bleibt in Part-DB erhalten und ist danach wieder frei.'**
  String lotDeleteConfirmBody(String location);

  /// No description provided for @lotDeleted.
  ///
  /// In de, this message translates to:
  /// **'Bestand entfernt – {location} ist wieder frei'**
  String lotDeleted(String location);

  /// No description provided for @errorLotNotEmpty.
  ///
  /// In de, this message translates to:
  /// **'Der Bestand ist nicht mehr leer (inzwischen {amount}). Es wurde nichts entfernt.'**
  String errorLotNotEmpty(String amount);

  /// No description provided for @errorLotDeleteForbidden.
  ///
  /// In de, this message translates to:
  /// **'Keine Berechtigung zum Entfernen des Bestands. Bitte in Part-DB die Rechte des Benutzers für Bauteile bzw. die Stufe des API-Tokens prüfen.'**
  String get errorLotDeleteForbidden;

  /// No description provided for @lotNowEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Bestand ist jetzt leer – entfernen?'**
  String get lotNowEmptyTitle;

  /// No description provided for @lotKeep.
  ///
  /// In de, this message translates to:
  /// **'Behalten'**
  String get lotKeep;

  /// No description provided for @pickerExpand.
  ///
  /// In de, this message translates to:
  /// **'Aufklappen'**
  String get pickerExpand;

  /// No description provided for @pickerCollapse.
  ///
  /// In de, this message translates to:
  /// **'Zuklappen'**
  String get pickerCollapse;

  /// No description provided for @pickerSelect.
  ///
  /// In de, this message translates to:
  /// **'Auswählen'**
  String get pickerSelect;

  /// No description provided for @pickerChildCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Unterelement} other{{count} Unterelemente}}'**
  String pickerChildCount(int count);

  /// No description provided for @providerImportTitle.
  ///
  /// In de, this message translates to:
  /// **'Bauteil aus Anbieterdaten anlegen'**
  String get providerImportTitle;

  /// No description provided for @providerSearchHint.
  ///
  /// In de, this message translates to:
  /// **'Herstellernummer, Name oder EAN'**
  String get providerSearchHint;

  /// No description provided for @providerScanTitle.
  ///
  /// In de, this message translates to:
  /// **'Barcode der Tüte scannen'**
  String get providerScanTitle;

  /// No description provided for @providerCameraUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Kamera nicht verfügbar. Bitte die Herstellernummer von Hand eingeben.'**
  String get providerCameraUnavailable;

  /// No description provided for @providerIntro.
  ///
  /// In de, this message translates to:
  /// **'Oben wählst du, bei welchen Anbietern gesucht wird. Part-DB sucht dort und legt das Bauteil mit Beschreibung, Hersteller, Parametern, Datenblättern und Bildern an. Die App selbst spricht dabei nur mit deinem Server.'**
  String get providerIntro;

  /// No description provided for @providerNoneConfigured.
  ///
  /// In de, this message translates to:
  /// **'Auf deinem Part-DB-Server ist kein Anbieter eingerichtet. Das geht in Part-DB in den Einstellungen der Info-Provider.'**
  String get providerNoneConfigured;

  /// No description provided for @providerSearching.
  ///
  /// In de, this message translates to:
  /// **'Suche bei den Anbietern …'**
  String get providerSearching;

  /// No description provided for @providerNoResults.
  ///
  /// In de, this message translates to:
  /// **'Keine Treffer. Versuche es mit der genauen Herstellernummer.'**
  String get providerNoResults;

  /// No description provided for @providerSource.
  ///
  /// In de, this message translates to:
  /// **'Quelle: {provider} ({id})'**
  String providerSource(String provider, String id);

  /// No description provided for @providerAlreadyExists.
  ///
  /// In de, this message translates to:
  /// **'Dieses Bauteil gibt es schon in Part-DB:'**
  String get providerAlreadyExists;

  /// No description provided for @providerChooseCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie wählen (Pflicht) …'**
  String get providerChooseCategory;

  /// No description provided for @providerCategoryHint.
  ///
  /// In de, this message translates to:
  /// **'Anbieter-Kategorie: {category}'**
  String providerCategoryHint(String category);

  /// No description provided for @providerCategoryRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Kategorie wählen.'**
  String get providerCategoryRequired;

  /// No description provided for @providerLocationOptional.
  ///
  /// In de, this message translates to:
  /// **'Lagerort (optional) …'**
  String get providerLocationOptional;

  /// No description provided for @providerCreate.
  ///
  /// In de, this message translates to:
  /// **'Bauteil anlegen'**
  String get providerCreate;

  /// No description provided for @providerCreating.
  ///
  /// In de, this message translates to:
  /// **'Wird angelegt …'**
  String get providerCreating;

  /// No description provided for @providerCreated.
  ///
  /// In de, this message translates to:
  /// **'Bauteil angelegt'**
  String get providerCreated;

  /// No description provided for @providerCreatedLotFailed.
  ///
  /// In de, this message translates to:
  /// **'Bauteil angelegt, aber der Bestand nicht: {error}'**
  String providerCreatedLotFailed(String error);

  /// No description provided for @errorProviderForbidden.
  ///
  /// In de, this message translates to:
  /// **'Keine Berechtigung. In Part-DB braucht der Benutzer die Rechte „Bauteile anlegen“ und „Bauteile aus Info-Providern anlegen“; API-Token brauchen mindestens die Stufe „Edit“.'**
  String get errorProviderForbidden;

  /// No description provided for @serverUpdated.
  ///
  /// In de, this message translates to:
  /// **'Part-DB wurde auf {version} aktualisiert (vorher {previous}).'**
  String serverUpdated(String version, String previous);

  /// No description provided for @providerSelectAtLeastOne.
  ///
  /// In de, this message translates to:
  /// **'Bitte mindestens einen Anbieter auswählen.'**
  String get providerSelectAtLeastOne;

  /// No description provided for @providerSkipped.
  ///
  /// In de, this message translates to:
  /// **'Übersprungen (Fehler beim Anbieter): {providers}'**
  String providerSkipped(String providers);

  /// No description provided for @providerCreateCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie „{name}“ anlegen'**
  String providerCreateCategory(String name);

  /// No description provided for @newCategoryTitle.
  ///
  /// In de, this message translates to:
  /// **'Neue Kategorie'**
  String get newCategoryTitle;

  /// No description provided for @newCategoryName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get newCategoryName;

  /// No description provided for @newCategoryLevelsHint.
  ///
  /// In de, this message translates to:
  /// **'Mehrere Ebenen mit „>“ trennen, z. B. Resistors > SMD'**
  String get newCategoryLevelsHint;

  /// No description provided for @newCategoryParent.
  ///
  /// In de, this message translates to:
  /// **'Oberkategorie'**
  String get newCategoryParent;

  /// No description provided for @newCategoryTopLevel.
  ///
  /// In de, this message translates to:
  /// **'Oberste Ebene (antippen zum Ändern)'**
  String get newCategoryTopLevel;

  /// No description provided for @newCategorySave.
  ///
  /// In de, this message translates to:
  /// **'Anlegen'**
  String get newCategorySave;

  /// No description provided for @errorCategoryForbidden.
  ///
  /// In de, this message translates to:
  /// **'Keine Berechtigung zum Anlegen von Kategorien. Bitte in Part-DB die Rechte des Benutzers für Kategorien bzw. die Stufe des API-Tokens prüfen.'**
  String get errorCategoryForbidden;

  /// No description provided for @partDelete.
  ///
  /// In de, this message translates to:
  /// **'Bauteil löschen'**
  String get partDelete;

  /// No description provided for @partDeleteConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Bauteil löschen?'**
  String get partDeleteConfirmTitle;

  /// No description provided for @partDeleteConfirmBody.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ wird in Part-DB gelöscht – mit Beständen, Anhängen, Parametern und Einkaufsinformationen. Lagerorte und Kategorien bleiben erhalten.'**
  String partDeleteConfirmBody(String name);

  /// No description provided for @partDeleteConfirmStock.
  ///
  /// In de, this message translates to:
  /// **'Achtung: Es sind noch {count, plural, =1{1 Bestand} other{{count} Bestände}} mit insgesamt {amount} vorhanden.'**
  String partDeleteConfirmStock(int count, String amount);

  /// No description provided for @partDeleted.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ gelöscht'**
  String partDeleted(String name);

  /// No description provided for @errorPartDeleteForbidden.
  ///
  /// In de, this message translates to:
  /// **'Keine Berechtigung zum Löschen von Bauteilen. Bitte in Part-DB die Rechte des Benutzers („Bauteile löschen“) bzw. die Stufe des API-Tokens prüfen.'**
  String get errorPartDeleteForbidden;

  /// No description provided for @providerDemoHint.
  ///
  /// In de, this message translates to:
  /// **'Demo: Suche z. B. nach „LM358“, „1N4148“, „BC547“, „ESP32“ oder „RC0805“ (gibt es schon). Die Anbieter und Treffer sind Beispieldaten.'**
  String get providerDemoHint;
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
