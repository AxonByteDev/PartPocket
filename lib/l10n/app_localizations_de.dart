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

  @override
  String get navParts => 'Bauteile';

  @override
  String get navScan => 'Scannen';

  @override
  String get navAccount => 'Konto';

  @override
  String get searchHint => 'Name, Beschreibung, Herstellernr., IPN';

  @override
  String get filterCategory => 'Kategorie';

  @override
  String get filterLocation => 'Lagerort';

  @override
  String get pickerSearchHint => 'Filtern …';

  @override
  String get pickerEmpty => 'Keine Einträge';

  @override
  String get clearFilter => 'Filter entfernen';

  @override
  String get noPartsFound => 'Keine Bauteile gefunden.';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String inStock(String amount) {
    return 'Bestand: $amount';
  }

  @override
  String get amountUnknown => 'Menge unbekannt';

  @override
  String belowMinimum(String min) {
    return 'Unter Mindestbestand ($min)';
  }

  @override
  String get sectionStock => 'Bestand';

  @override
  String get sectionParameters => 'Parameter';

  @override
  String get sectionAttachments => 'Anhänge';

  @override
  String get sectionDetails => 'Details';

  @override
  String get detailCategory => 'Kategorie';

  @override
  String get detailManufacturer => 'Hersteller';

  @override
  String get detailMpn => 'Herstellernummer';

  @override
  String get detailIpn => 'IPN';

  @override
  String get detailFootprint => 'Footprint';

  @override
  String get detailTags => 'Tags';

  @override
  String get detailComment => 'Kommentar';

  @override
  String get noLots =>
      'Für dieses Bauteil ist noch kein Bestand angelegt. Neue Bestände legst du vorerst in der Weboberfläche an.';

  @override
  String get noStorageLocation => 'Ohne Lagerort';

  @override
  String get needsRefill => 'Nachfüllen';

  @override
  String get withdraw => 'Entnehmen';

  @override
  String get add => 'Hinzufügen';

  @override
  String stockChangeTitleWithdraw(String location) {
    return 'Entnehmen – $location';
  }

  @override
  String stockChangeTitleAdd(String location) {
    return 'Hinzufügen – $location';
  }

  @override
  String stockCurrent(String amount) {
    return 'Aktuell: $amount';
  }

  @override
  String get amountLabel => 'Menge';

  @override
  String get commentLabel => 'Kommentar (optional)';

  @override
  String stockChanged(String amount) {
    return 'Bestand aktualisiert: $amount';
  }

  @override
  String get errorStockUnknown =>
      'Die Menge dieses Bestands ist in Part-DB als „unbekannt“ markiert. Bitte dort zuerst korrigieren.';

  @override
  String errorStockInsufficient(String amount) {
    return 'Nicht genug Bestand (verfügbar: $amount).';
  }

  @override
  String get errorStockInvalid =>
      'Bitte eine gültige Menge größer als 0 eingeben.';

  @override
  String get errorStockInvalidInteger =>
      'Dieses Bauteil wird in ganzen Stück gezählt.';

  @override
  String get errorStockForbidden =>
      'Keine Berechtigung zum Ändern des Bestands. API-Token brauchen mindestens die Stufe „Edit“; bei der Anmeldung über Part-DB beim Zustimmen „edit“ wählen (ggf. ab- und neu anmelden).';

  @override
  String get openAttachmentFailed => 'Anhang konnte nicht geöffnet werden.';

  @override
  String get privateAttachment => 'Nur in der Weboberfläche abrufbar';

  @override
  String get scanHint =>
      'Halte die Kamera auf ein Part-DB-Etikett (QR-Code oder Barcode).';

  @override
  String get manualCodeLabel => 'Code manuell eingeben';

  @override
  String get manualCodeHint => 'z. B. P0042, L0012 oder S0003';

  @override
  String get lookUp => 'Suchen';

  @override
  String get resolving => 'Wird gesucht …';

  @override
  String unknownBarcode(String code) {
    return 'Unbekannter Code: $code';
  }

  @override
  String get cameraUnavailable =>
      'Kamera nicht verfügbar. Du kannst den Code unten manuell eingeben.';

  @override
  String get torch => 'Taschenlampe';

  @override
  String get sectionPurchase => 'Einkauf';

  @override
  String get sectionComment => 'Kommentar';

  @override
  String get openInPartDb => 'In Part-DB öffnen';

  @override
  String get openManufacturerPage => 'Herstellerseite';

  @override
  String orderNumber(String number) {
    return 'Bestellnr. $number';
  }

  @override
  String get obsolete => 'Nicht mehr lieferbar';

  @override
  String priceTier(String quantity) {
    return 'ab $quantity';
  }

  @override
  String get pricesInclVat => 'Preise inkl. MwSt.';

  @override
  String get pricesExclVat => 'Preise zzgl. MwSt.';

  @override
  String get detailGtin => 'GTIN';

  @override
  String get detailMass => 'Gewicht';

  @override
  String get detailUnit => 'Maßeinheit';

  @override
  String get detailMinAmount => 'Mindestbestand';

  @override
  String get detailId => 'Part-DB-ID';

  @override
  String get detailAdded => 'Angelegt';

  @override
  String get detailModified => 'Zuletzt geändert';

  @override
  String get detailSource => 'Infoquelle';

  @override
  String get detailStatus => 'Status';

  @override
  String get detailCustomState => 'Zustand';

  @override
  String get statusAnnounced => 'Angekündigt';

  @override
  String get statusActive => 'Aktiv';

  @override
  String get statusNrfnd => 'Nicht für Neuentwicklungen';

  @override
  String get statusEol => 'Auslaufend (EOL)';

  @override
  String get statusDiscontinued => 'Abgekündigt';

  @override
  String get favorite => 'Favorit';

  @override
  String get needsReview => 'Prüfung nötig';

  @override
  String lotExpires(String date) {
    return 'Haltbar bis $date';
  }

  @override
  String lotExpired(String date) {
    return 'Abgelaufen seit $date';
  }

  @override
  String lotBarcode(String code) {
    return 'Barcode: $code';
  }

  @override
  String lotStocktake(String date) {
    return 'Letzte Inventur: $date';
  }

  @override
  String lotOwner(String name) {
    return 'Besitzer: $name';
  }

  @override
  String sourceUpdated(String date) {
    return 'Stand $date';
  }

  @override
  String get showPartsInCategory => 'Alle Bauteile dieser Kategorie';

  @override
  String get showPartsInLocation => 'Alle Bauteile an diesem Lagerort';

  @override
  String copiedToClipboard(String value) {
    return 'Kopiert: $value';
  }

  @override
  String get navInventory => 'Inventur';

  @override
  String get inventorySpotTitle => 'Stichprobe';

  @override
  String get inventorySpotHint =>
      'Ganz oben stehen Bestände, die noch nie oder am längsten nicht gezählt wurden. Antippen zum Zählen.';

  @override
  String get inventoryFullStart => 'Vollinventur starten';

  @override
  String get inventoryFullTitle => 'Vollinventur';

  @override
  String inventoryFullSince(String date) {
    return 'Läuft seit $date';
  }

  @override
  String inventoryFullProgress(int counted, int total) {
    return '$counted von $total gezählt';
  }

  @override
  String get inventoryFullFinish => 'Beenden';

  @override
  String get inventoryFinishTitle => 'Vollinventur beenden?';

  @override
  String inventoryFinishMessage(int open) {
    return '$open Bestände sind noch nicht gezählt. Die bisherigen Zählungen bleiben gespeichert.';
  }

  @override
  String get inventoryFullDone => 'Alles gezählt 🎉';

  @override
  String get inventoryShowCounted => 'Gezählte anzeigen';

  @override
  String get inventoryAllLocations => 'Alle Lagerorte';

  @override
  String get inventoryEmpty => 'Keine Bestände gefunden.';

  @override
  String get inventoryNeverCounted => 'Noch nie gezählt';

  @override
  String inventoryCountedOn(String date) {
    return 'Gezählt am $date';
  }

  @override
  String get inventoryAmountUnknown => 'Menge unbekannt';

  @override
  String countExpected(String amount) {
    return 'Laut Part-DB: $amount';
  }

  @override
  String get countFieldLabel => 'Gezählte Menge';

  @override
  String get countConfirm => 'Stimmt';

  @override
  String get countCorrect => 'Korrigieren';

  @override
  String countDifference(String diff) {
    return 'Abweichung: $diff';
  }

  @override
  String get countSaved => 'Zählung gespeichert';

  @override
  String get countInvalid => 'Bitte eine gültige Menge (0 oder mehr) eingeben.';

  @override
  String get countOpenPart => 'Bauteil öffnen';

  @override
  String get countDefaultComment => 'Inventur';

  @override
  String get navProjects => 'Projekte';

  @override
  String get projectsEmpty => 'Keine Projekte vorhanden.';

  @override
  String get projectStatusDraft => 'Entwurf';

  @override
  String get projectStatusPlanning => 'In Planung';

  @override
  String get projectStatusInProduction => 'In Produktion';

  @override
  String get projectStatusFinished => 'Abgeschlossen';

  @override
  String get projectStatusArchived => 'Archiviert';

  @override
  String get projectBuildCount => 'Anzahl bauen';

  @override
  String projectBomTitle(int count) {
    return 'Stückliste · $count Positionen';
  }

  @override
  String projectPickedProgress(int picked, int total) {
    return '$picked von $total gepickt';
  }

  @override
  String projectMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Positionen haben zu wenig Bestand',
      one: '1 Position hat zu wenig Bestand',
    );
    return '$_temp0';
  }

  @override
  String get projectAllAvailable => 'Alles auf Lager';

  @override
  String get projectResetPicked => 'Häkchen zurücksetzen';

  @override
  String get projectBomEmpty => 'Die Stückliste ist leer.';

  @override
  String bomNeeded(String amount) {
    return 'Benötigt $amount';
  }

  @override
  String bomAvailable(String amount) {
    return 'Vorrat $amount';
  }

  @override
  String get bomNoPart => 'Kein Bauteil in Part-DB verknüpft';

  @override
  String get bomNoStock => 'Kein Bestand';

  @override
  String get pickChooseLot => 'Aus welchem Bestand entnehmen?';

  @override
  String get pickMarkOnly => 'Nur abhaken';

  @override
  String pickComment(String project, int count) {
    return 'Projekt: $project ($count×)';
  }

  @override
  String get openPart => 'Bauteil öffnen';

  @override
  String get serversTitle => 'Server';

  @override
  String get addServer => 'Server hinzufügen';

  @override
  String get activeServer => 'Aktiv';

  @override
  String switchedServer(String name) {
    return 'Gewechselt zu $name';
  }

  @override
  String get removeServer => 'Entfernen';

  @override
  String removeServerConfirm(String name) {
    return '$name entfernen? Die Zugangsdaten werden auf diesem Gerät gelöscht.';
  }

  @override
  String get addServerCancel => 'Abbrechen und zurück';

  @override
  String offlineBanner(String date) {
    return 'Offline – gespeicherte Daten vom $date';
  }

  @override
  String get shoppingTitle => 'Einkaufsliste';

  @override
  String get shoppingEmpty =>
      'Nichts zu bestellen. Hier erscheinen Bauteile unter Mindestbestand und Bestände, die in Part-DB als „Nachfüllen“ markiert sind.';

  @override
  String shoppingMissing(String missing, String min, String have) {
    return 'Fehlen $missing · Mindestbestand $min · vorhanden $have';
  }

  @override
  String shoppingRefill(String locations) {
    return 'Nachfüllen: $locations';
  }

  @override
  String get shoppingShare => 'Liste teilen';

  @override
  String get shoppingOpenShop => 'Beim Lieferanten öffnen';

  @override
  String get projectShareMissing => 'Fehlteile teilen';

  @override
  String projectMissingListTitle(String project, int count) {
    return 'Fehlteile für $project ($count×)';
  }

  @override
  String get move => 'Umlagern';

  @override
  String moveTitle(String location) {
    return 'Umlagern – $location';
  }

  @override
  String get moveTarget => 'Ziel-Lagerort';

  @override
  String get moveChooseTarget => 'Ziel wählen …';

  @override
  String moveAmountHint(String amount) {
    return 'Ganzer Bestand: $amount';
  }

  @override
  String moveDone(String location) {
    return 'Nach $location umgelagert';
  }

  @override
  String moveComment(String from, String to) {
    return 'Umgelagert: $from → $to';
  }

  @override
  String get errorMoveSameLocation =>
      'Der Bestand liegt bereits dort. Bitte einen anderen Lagerort wählen.';

  @override
  String get errorMoveNoTarget => 'Bitte einen Ziel-Lagerort wählen.';

  @override
  String get moreActions => 'Weitere Aktionen';

  @override
  String get inventoryScan => 'Etikett scannen';

  @override
  String inventoryScanLocation(String location) {
    return 'Nur noch Lagerort $location';
  }

  @override
  String get inventoryScanNoLots =>
      'Für dieses Bauteil gibt es keinen Bestand.';

  @override
  String get inventoryChooseLot => 'Welchen Bestand zählen?';

  @override
  String get photoAdd => 'Foto hinzufügen';

  @override
  String get photoChange => 'Anderes Foto';

  @override
  String get photoRemove => 'Foto entfernen';

  @override
  String get photoCamera => 'Kamera';

  @override
  String get photoGallery => 'Fotomediathek';

  @override
  String get photoUnavailable =>
      'Kamera bzw. Fotos sind nicht verfügbar. Bitte den Zugriff in den Einstellungen erlauben.';

  @override
  String get photoUploaded => 'Foto hochgeladen';

  @override
  String get photoUploadFailed => 'Foto konnte nicht hochgeladen werden';

  @override
  String get errorNoPhotoType =>
      'In Part-DB gibt es keinen Anhangstyp für Bilder. Bitte unter Anhangstypen einen anlegen (Dateitypen image/*).';

  @override
  String get newLot => 'Neuer Bestand';

  @override
  String get newLotDescription => 'Beschreibung (optional)';

  @override
  String get newLotSave => 'Bestand anlegen';

  @override
  String get newLotCreated => 'Bestand angelegt';

  @override
  String get errorCreateForbidden =>
      'Keine Berechtigung zum Anlegen. API-Token brauchen mindestens die Stufe „Edit“; bei der Anmeldung über Part-DB „edit“ zustimmen.';

  @override
  String get imageLoadFailed => 'Bild konnte nicht geladen werden.';

  @override
  String get imageEnlarge => 'Bild vergrößern';

  @override
  String bookOutButton(int count) {
    return 'Gepickte ausbuchen ($count)';
  }

  @override
  String get bookOutHint =>
      'Häkchen = Teil liegt bereit. Mit „Ausbuchen“ werden danach alle gepickten Positionen in Part-DB vom Bestand abgezogen – erst nach deiner Bestätigung.';

  @override
  String get bookOutTitle => 'Ausbuchen prüfen';

  @override
  String bookOutIntro(String project, int count) {
    return 'Diese Mengen werden für $project ($count×) vom Bestand abgezogen:';
  }

  @override
  String bookOutFrom(String amount, String location) {
    return '$amount aus $location';
  }

  @override
  String bookOutSkipped(String available, String needed) {
    return 'Wird übersprungen: nur $available von $needed vorhanden';
  }

  @override
  String get bookOutContinue => 'Weiter';

  @override
  String get bookOutConfirmTitle => 'Jetzt ausbuchen?';

  @override
  String bookOutConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Positionen werden',
      one: '1 Position wird',
    );
    return '$_temp0 in Part-DB vom Bestand abgezogen. Rückgängig machen geht nur über „Hinzufügen“.';
  }

  @override
  String get bookOutConfirmButton => 'Ja, ausbuchen';

  @override
  String get bookOutNothing =>
      'Für keine gepickte Position ist genug Bestand vorhanden.';

  @override
  String bookOutProgress(int done, int total) {
    return 'Buche aus … $done von $total';
  }

  @override
  String bookOutDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Positionen ausgebucht',
      one: '1 Position ausgebucht',
    );
    return '$_temp0';
  }

  @override
  String bookOutFailed(String items) {
    return 'Nicht ausgebucht: $items';
  }

  @override
  String get bomWithdrawn => 'Ausgebucht';

  @override
  String get documentLoading => 'Dokument wird geladen …';

  @override
  String get documentTooLarge =>
      'Die Datei ist zu groß, um sie in der App anzuzeigen.';

  @override
  String get documentOpenInBrowser => 'Im Browser öffnen';

  @override
  String get documentShare => 'Teilen oder speichern';

  @override
  String get documentRenderFailed => 'Das PDF lässt sich nicht anzeigen.';

  @override
  String projectDocuments(int count) {
    return 'Dokumente ($count)';
  }

  @override
  String get documentNotViewable =>
      'Diese Datei kann die App nicht selbst anzeigen. Du kannst sie teilen, speichern oder im Browser öffnen.';

  @override
  String get demoButton => 'Demo ausprobieren';

  @override
  String get demoHint =>
      'Ohne eigenen Server, mit Beispieldaten. Es wird nichts gespeichert.';

  @override
  String get demoBanner =>
      'Demo mit Beispieldaten – Änderungen werden nicht gespeichert.';

  @override
  String get demoEnd => 'Demo beenden';

  @override
  String get chooseLocation => 'Lagerort wählen …';

  @override
  String get lotDelete => 'Bestand entfernen';

  @override
  String get lotDeleteConfirmTitle => 'Leeren Bestand entfernen?';

  @override
  String lotDeleteConfirmBody(String location) {
    return 'Der Bestand in „$location“ wird aus diesem Bauteil entfernt. Der Lagerort selbst bleibt in Part-DB erhalten und ist danach wieder frei.';
  }

  @override
  String lotDeleted(String location) {
    return 'Bestand entfernt – $location ist wieder frei';
  }

  @override
  String errorLotNotEmpty(String amount) {
    return 'Der Bestand ist nicht mehr leer (inzwischen $amount). Es wurde nichts entfernt.';
  }

  @override
  String get errorLotDeleteForbidden =>
      'Keine Berechtigung zum Entfernen des Bestands. Bitte in Part-DB die Rechte des Benutzers für Bauteile bzw. die Stufe des API-Tokens prüfen.';

  @override
  String get lotNowEmptyTitle => 'Bestand ist jetzt leer – entfernen?';

  @override
  String get lotKeep => 'Behalten';

  @override
  String get pickerExpand => 'Aufklappen';

  @override
  String get pickerCollapse => 'Zuklappen';

  @override
  String get pickerSelect => 'Auswählen';

  @override
  String pickerChildCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Unterelemente',
      one: '1 Unterelement',
    );
    return '$_temp0';
  }

  @override
  String get providerImportTitle => 'Bauteil aus Anbieterdaten anlegen';

  @override
  String get providerSearchHint => 'Herstellernummer, Name oder EAN';

  @override
  String get providerScanTitle => 'Barcode der Tüte scannen';

  @override
  String get providerCameraUnavailable =>
      'Kamera nicht verfügbar. Bitte die Herstellernummer von Hand eingeben.';

  @override
  String get providerIntro =>
      'Oben wählst du, bei welchen Anbietern gesucht wird. Part-DB sucht dort und legt das Bauteil mit Beschreibung, Hersteller, Parametern, Datenblättern und Bildern an. Die App selbst spricht dabei nur mit deinem Server.';

  @override
  String get providerNoneConfigured =>
      'Auf deinem Part-DB-Server ist kein Anbieter eingerichtet. Das geht in Part-DB in den Einstellungen der Info-Provider.';

  @override
  String get providerSearching => 'Suche bei den Anbietern …';

  @override
  String get providerNoResults =>
      'Keine Treffer. Versuche es mit der genauen Herstellernummer.';

  @override
  String providerSource(String provider, String id) {
    return 'Quelle: $provider ($id)';
  }

  @override
  String get providerAlreadyExists =>
      'Dieses Bauteil gibt es schon in Part-DB:';

  @override
  String get providerChooseCategory => 'Kategorie wählen (Pflicht) …';

  @override
  String providerCategoryHint(String category) {
    return 'Anbieter-Kategorie: $category';
  }

  @override
  String get providerCategoryRequired => 'Bitte eine Kategorie wählen.';

  @override
  String get providerLocationOptional => 'Lagerort (optional) …';

  @override
  String get providerCreate => 'Bauteil anlegen';

  @override
  String get providerCreating => 'Wird angelegt …';

  @override
  String get providerCreated => 'Bauteil angelegt';

  @override
  String providerCreatedLotFailed(String error) {
    return 'Bauteil angelegt, aber der Bestand nicht: $error';
  }

  @override
  String get errorProviderForbidden =>
      'Keine Berechtigung. In Part-DB braucht der Benutzer die Rechte „Bauteile anlegen“ und „Bauteile aus Info-Providern anlegen“; API-Token brauchen mindestens die Stufe „Edit“.';

  @override
  String serverUpdated(String version, String previous) {
    return 'Part-DB wurde auf $version aktualisiert (vorher $previous).';
  }

  @override
  String get providerSelectAtLeastOne =>
      'Bitte mindestens einen Anbieter auswählen.';

  @override
  String providerSkipped(String providers) {
    return 'Übersprungen (Fehler beim Anbieter): $providers';
  }

  @override
  String providerCreateCategory(String name) {
    return 'Kategorie „$name“ anlegen';
  }

  @override
  String get newCategoryTitle => 'Neue Kategorie';

  @override
  String get newCategoryName => 'Name';

  @override
  String get newCategoryLevelsHint =>
      'Mehrere Ebenen mit „>“ trennen, z. B. Resistors > SMD';

  @override
  String get newCategoryParent => 'Oberkategorie';

  @override
  String get newCategoryTopLevel => 'Oberste Ebene (antippen zum Ändern)';

  @override
  String get newCategorySave => 'Anlegen';

  @override
  String get errorCategoryForbidden =>
      'Keine Berechtigung zum Anlegen von Kategorien. Bitte in Part-DB die Rechte des Benutzers für Kategorien bzw. die Stufe des API-Tokens prüfen.';

  @override
  String get partDelete => 'Bauteil löschen';

  @override
  String get partDeleteConfirmTitle => 'Bauteil löschen?';

  @override
  String partDeleteConfirmBody(String name) {
    return '„$name“ wird in Part-DB gelöscht – mit Beständen, Anhängen, Parametern und Einkaufsinformationen. Lagerorte und Kategorien bleiben erhalten.';
  }

  @override
  String partDeleteConfirmStock(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bestände',
      one: '1 Bestand',
    );
    return 'Achtung: Es sind noch $_temp0 mit insgesamt $amount vorhanden.';
  }

  @override
  String partDeleted(String name) {
    return '„$name“ gelöscht';
  }

  @override
  String get errorPartDeleteForbidden =>
      'Keine Berechtigung zum Löschen von Bauteilen. Bitte in Part-DB die Rechte des Benutzers („Bauteile löschen“) bzw. die Stufe des API-Tokens prüfen.';

  @override
  String get providerDemoHint =>
      'Demo: Suche z. B. nach „LM358“, „1N4148“, „BC547“, „ESP32“ oder „RC0805“ (gibt es schon). Die Anbieter und Treffer sind Beispieldaten.';
}
