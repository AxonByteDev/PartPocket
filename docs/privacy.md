---
title: Datenschutz / Privacy
---

# PartPocket – Datenschutzerklärung / Privacy Policy

*Stand / Last updated: 7. Dezember 2026*

[Deutsch](#deutsch) · [English](#english)
{: .lang-links}

---

## Deutsch

PartPocket ist eine App für Nutzer von [Part-DB](https://github.com/Part-DB/Part-DB-server),
einer selbst betriebenen Lagerverwaltung für elektronische Bauteile.
PartPocket ist kein offizielles Projekt von Part-DB.

### Kurz gesagt

- **Der Entwickler erhebt keine Daten.** Es gibt keine Konten beim
  Entwickler, keine Analyse, keine Werbung, kein Tracking und keine
  Absturzberichte an Dritte.
- Die App verbindet sich **nur mit dem Part-DB-Server, den du selbst
  einträgst**. Für die Daten auf diesem Server ist dessen Betreiber
  verantwortlich (in der Regel du selbst).

### Welche Daten die App verarbeitet

| Daten | Zweck | Wo sie bleiben |
|---|---|---|
| Server-Adresse, Zugangsdaten (API-Token oder OAuth-Token) | Anmeldung an deinem Part-DB-Server | verschlüsselt im iOS-Schlüsselbund bzw. Android-Keystore auf deinem Gerät |
| Daten aus Part-DB (Bauteile, Bestände, Projekte, Bilder) | Anzeige in der App | auf deinem Gerät zwischengespeichert, damit sie auch offline lesbar sind; wird beim Abmelden gelöscht, nicht in Backups übernommen |
| Kamerabild | Etiketten und QR-Codes scannen, Bauteile fotografieren | Codes werden ausschließlich auf dem Gerät erkannt; Fotos werden nur hochgeladen, wenn du das ausdrücklich tust, und zwar zu deinem Part-DB-Server |
| Ausgewählte Fotos aus der Mediathek | Upload als Bauteilbild | nur zu deinem Part-DB-Server |

### Verbindungen zu anderen Diensten

Die App stellt von sich aus keine Verbindung zu anderen Diensten her. Ausnahmen gibt es nur, wenn du selbst etwas öffnest:

- **Links** (z. B. zu Lieferanten oder Herstellern) öffnen sich im Browser.
- **Bauteil aus Anbieterdaten anlegen:** Den Suchbegriff (z. B. eine Herstellernummer) schickt die App nur an deinen Part-DB-Server. Dein Server fragt die Anbieter ab, die du dort selbst eingerichtet hast, und lädt Datenblätter und Bilder herunter. Die App selbst verbindet sich dabei mit keinem Anbieter.
- **Dateien**, die in Part-DB mit einer externen Adresse hinterlegt sind (z. B. ein Datenblatt beim Hersteller), lädt die App beim Öffnen direkt von dieser Adresse. Dabei werden keine Zugangsdaten mitgeschickt. Es gelten die Datenschutzbestimmungen des jeweiligen Anbieters.

### Demo-Modus

Der Demo-Modus nutzt Beispieldaten, die in der App eingebaut sind. Er
baut keine Verbindung auf und speichert nichts.

### Berechtigungen

- **Kamera:** zum Scannen und Fotografieren; nur während du den Scanner
  oder die Fotofunktion benutzt.
- **Fotos:** nur für die Bilder, die du zum Hochladen auswählst.
- **Mikrofon:** wird nie verwendet. Die Angabe ist technisch nötig, weil
  die eingesetzte Kamera-Bibliothek Ton unterstützt.

### Deine Rechte

Da der Entwickler keine personenbezogenen Daten erhält, kann er dazu
keine Auskunft geben und nichts löschen. Alle Daten der App entfernst du,
indem du dich abmeldest oder die App löschst. Für Daten auf deinem
Part-DB-Server wende dich an dessen Betreiber.

### Kontakt

Fragen zum Datenschutz: über die Issues des Projekts unter
https://github.com/AxonByteDev/PartPocket/issues.

---

## English

PartPocket is an app for users of [Part-DB](https://github.com/Part-DB/Part-DB-server),
a self-hosted inventory system for electronic components. PartPocket is
not an official Part-DB project.

### In short

- **The developer collects no data.** There are no developer accounts,
  no analytics, no ads, no tracking and no crash reports sent to third
  parties.
- The app connects **only to the Part-DB server you enter yourself**.
  That server's operator (usually you) is responsible for the data on it.

### Data the app processes

| Data | Purpose | Where it stays |
|---|---|---|
| Server address, credentials (API token or OAuth token) | Signing in to your Part-DB server | encrypted in the iOS Keychain / Android Keystore on your device |
| Data from Part-DB (parts, stock, projects, images) | Display in the app | cached on your device for offline reading; deleted when you sign out, excluded from backups |
| Camera image | Scanning labels and QR codes, taking photos of parts | codes are recognised on the device only; photos are uploaded only when you explicitly do so, to your Part-DB server |
| Photos you pick from your library | Upload as part image | only to your Part-DB server |

### Connections to other services

The app does not connect to any other service on its own. The only exceptions are things you open yourself:

- **Links** (e.g. to suppliers or manufacturers) open in the browser.
- **Creating a part from supplier data:** the app sends the search term (e.g. a manufacturer part number) only to your Part-DB server. Your server queries the suppliers you configured there and downloads datasheets and images. The app itself does not connect to any supplier.
- **Files** stored in Part-DB under an external address (e.g. a datasheet on a manufacturer's website) are downloaded directly from that address when you open them. No credentials are sent. The provider's privacy policy applies.

### Demo mode

Demo mode uses sample data built into the app. It makes no connections
and stores nothing.

### Permissions

- **Camera:** for scanning and taking photos; only while you use the
  scanner or photo feature.
- **Photos:** only for the images you choose to upload.
- **Microphone:** never used. The declaration is technically required
  because the camera library supports audio.

### Your rights

As the developer receives no personal data, there is nothing to disclose
or delete. To remove all app data, sign out or delete the app. For data
on your Part-DB server, contact its operator.

### Contact

Privacy questions: via the project's issues at https://github.com/AxonByteDev/PartPocket/issues.
