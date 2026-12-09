# PartPocket – Companion für Part-DB

Kostenlose Mobile-App (iOS + Android) mit offenem Quelltext für selbstgehostete
[Part-DB](https://github.com/Part-DB/Part-DB-server)-Instanzen.

> PartPocket ist ein unabhängiges Projekt und kein offizielles Produkt des
> Part-DB-Projekts.

**Status:** Version 1.1 ist [im App Store](https://apps.apple.com/app/id6843605999) erhältlich (iPhone, ab iOS 15).

**Web:** [Projektseite](https://axonbytedev.github.io/PartPocket/) ·
[Datenschutz](https://axonbytedev.github.io/PartPocket/privacy) ·
[Hilfe & Kontakt](https://axonbytedev.github.io/PartPocket/support)

## Funktionen

- Server-Adresse eingeben → automatische Prüfung (erreichbar? Part-DB?
  OAuth aktiv?)
- Anmeldung über die Part-DB-Loginseite im System-Browser (OAuth2
  Authorization Code + PKCE). Die App sieht dein Passwort nie; 2FA
  funktioniert wie im Browser.
- Fallback: Anmeldung mit persönlichem API-Token (Eingabe, Einfügen oder
  QR-Code scannen)
- Tokens liegen ausschließlich im iOS-Schlüsselbund bzw. Android-Keystore;
  OAuth-Tokens werden automatisch erneuert
- **Bauteilsuche** in Name, Beschreibung, Herstellernummer und IPN, mit Filter
  nach Kategorie und Lagerort (inkl. Unterkategorien und Unter-Lagerorten).
  Die Filterauswahl ist ein aufklappbarer Baum; beim Tippen wird gesucht.
- **Bauteil aus Anbieterdaten anlegen** (ab Part-DB 2.21): Herstellernummer
  eingeben oder den Barcode der Händlertüte scannen (ECIA-DataMatrix, LCSC-QR).
  Gesucht wird über die Info-Provider des eigenen Servers, jeder Anbieter
  einzeln; fällt einer aus, wird er übersprungen. Die Anbieterauswahl merkt
  sich die App je Server. Die Kategorie des Anbieters wird vorgeschlagen,
  fehlende Kategorien legt die App samt Oberkategorien an. Lagerort und
  Anfangsbestand lassen sich gleich mit erfassen.
- **Detailansicht** mit Bild, Beschreibung, Beständen je Lagerort,
  Parametern, Details und Anhängen. PDFs öffnen sich direkt in der App (mit
  Zoomen, Links und „Teilen oder speichern“), Webseiten im Browser, andere
  Dateien lassen sich teilen oder speichern.
- **Bestand ändern:** Entnehmen oder Hinzufügen mit optionalem Kommentar. Der
  Kommentar erscheint im Änderungsprotokoll von Part-DB.
- **Etiketten scannen** (QR-Code, Code39/93/128, DataMatrix, EAN): Part-DB-
  Etiketten für Bauteile, Bestände und Lagerorte, außerdem Benutzer-Barcodes
  von Beständen und IPNs. Codes lassen sich auch von Hand eingeben. Der
  Scanner (zxing-cpp) arbeitet komplett auf dem Gerät, ohne Google-Dienste
  und ohne Telemetrie.
- **Projekte bauen:** Projektliste mit Bild und Status. Dem Projekt
  hinterlegte Dokumente (Schaltplan, Anleitung …) öffnen sich in der App.
  Stückliste als
  Pickliste nach Lagerort sortiert. Bei eingestellter Bau-Anzahl zeigt jede
  Position Bedarf, Vorrat und Lagerort. Fehlt Bestand, ist sie rot markiert.
  Antippen entnimmt direkt (Menge und Kommentar „Projekt: … (N×)“ sind
  vorbelegt) und hakt die Position ab. Die Häkchen gelten nur in der App.
- **Inventur:** Als *Stichprobe* stehen die Bestände oben, die noch nie oder
  am längsten nicht gezählt wurden. Bei der *Vollinventur* zählt man Lagerort
  für Lagerort. Gezählte Bestände verschwinden aus der Liste, ein Balken zeigt
  den Fortschritt. Jede Zählung („Stimmt“ oder „Korrigieren“) setzt in Part-DB
  die Menge und das Datum „Zuletzt gezählt“, so wie die Inventur-Funktion von
  Part-DB selbst. Ein Lagerort-Filter berücksichtigt auch die Unterorte.
  Per **Scan** grenzt ein Lagerort-Etikett die Liste ein; ein Bestands- oder
  Bauteil-Etikett öffnet direkt das Zählen.
- **Einkaufsliste** (Warenkorb in der Bauteilsuche): Bauteile unter
  Mindestbestand und Bestände mit „Nachfüllen“, jeweils mit Fehlmenge,
  Lieferant, Bestellnummer und Shop-Link. Die Liste lässt sich als Text
  teilen. Im Projekt kann man die Fehlteile für die gewählte Bau-Anzahl
  teilen.
- **Umlagern:** Ein ganzer Bestand oder eine Teilmenge kommt an einen anderen
  Lagerort. Gibt es dort schon einen Bestand des Bauteils, wird er
  zusammengeführt.
- **Neuer Bestand und Fotos:** Zu einem Bauteil lässt sich ein weiterer
  Bestand an einem Lagerort anlegen. Fotos von der Kamera oder aus der
  Mediathek werden als Bild-Anhang hochgeladen und zum Vorschaubild.
- **Aufräumen:** Leere Bestände (Menge 0) lassen sich aus dem Bauteil
  entfernen, der Lagerort bleibt bestehen. Nach Entnehmen oder Umlagern auf 0
  fragt die App direkt nach. Ganze Bauteile lassen sich löschen.
- **Server-Version:** Die Part-DB-Version im Konto wird beim Start und beim
  Öffnen des Konto-Tabs aktualisiert; nach einem Server-Update erscheint ein
  Hinweis.
- **Mehrere Server:** Im Konto-Tab lassen sich Server hinzufügen, wechseln und
  entfernen.
- **Offline:** Zuletzt geladene Daten (Suchen, Details, Projekte, Inventur)
  bleiben ohne Verbindung lesbar. Eine Leiste zeigt den Stand. Änderungen
  brauchen eine Verbindung.
- **Demo-Modus:** „Demo ausprobieren“ auf dem Startbildschirm zeigt die App
  mit eingebauten Beispieldaten, ganz ohne Server. Nichts verlässt das Gerät,
  Änderungen sind nach „Demo beenden“ verworfen.
- Nur HTTPS, Material 3, Hell-/Dunkelmodus, Deutsch und Englisch

### Einschränkungen (Part-DB-API)

- Bestandsänderungen laufen über `PATCH /api/part_lots/{id}` mit der neuen
  Menge. Die Bestandsänderungen der Weboberfläche nutzt die REST-API nicht. Im
  Protokoll stehen sie deshalb als normale Bearbeitung mit Kommentar. Damit
  nichts überschrieben wird, liest die App den Bestand direkt vor der
  Änderung neu ein.
- Dafür braucht es Schreibrechte: einen API-Token mindestens mit Stufe „Edit“
  bzw. beim OAuth-Login den Scope „edit“.
- Umlagern einer Teilmenge legt zuerst den Ziel-Bestand an bzw. erhöht ihn
  und verringert danach die Quelle. Schlägt der zweite Schritt fehl (z. B.
  Verbindung weg), stimmt die Menge erst nach einer Korrektur wieder.
- Bauteile ohne Anbieterdaten sowie Hersteller, Footprint, Parameter und
  Bestellinformationen pflegt man weiterhin in der Weboberfläche.
- Mouser und TME liefern nur die unterste Kategorie, nicht den ganzen Pfad.
  Im Dialog „Kategorie anlegen“ kann man den Pfad mit „>“ ergänzen
  (z. B. `Halbleiter > Dioden`); vorhandene Ebenen werden wiederverwendet.
- Private Anhänge sind nur mit Browser-Sitzung abrufbar und werden daher nur
  aufgelistet.

## Voraussetzungen auf dem Server

- Part-DB mit API. Entwickelt mit **2.15.0**, getestet auch mit **2.21.3**.
  Das Anlegen aus Anbieterdaten braucht **2.21** oder neuer. Die Part-DB-API
  ist laut Doku noch Beta.
- Der Benutzer braucht die Berechtigung „Miscellaneous → API“ (Zugriff
  auf `/api`).
- Erreichbar per HTTPS mit gültigem Zertifikat. Selbstsignierte Zertifikate
  werden abgelehnt.

### OAuth2 in Part-DB aktivieren (empfohlen)

Siehe https://docs.part-db.de/api/oauth.html. Kurzfassung:

1. In `.env.local` (Docker: Umgebungsvariablen):
   ```
   OAUTH_SERVER_ENABLED=1
   # Damit sich die App selbst registrieren kann (Dynamic Client Registration):
   OAUTH_DCR_ENABLED=1
   ```
2. Verschlüsselungsschlüssel erzeugen und die ausgegebene Zeile in `.env.local`
   eintragen (später nicht mehr ändern):
   ```
   php bin/console partdb:oauth:generate-secret
   ```
3. Signaturschlüssel erzeugen:
   ```
   php bin/console partdb:oauth:generate-keys
   ```
4. **Hinter einem Reverse-Proxy** (nginx, Traefik, Caddy …): `TRUSTED_PROXIES`
   setzen, sonst meldet Part-DB seine OAuth-Adressen mit `http://`. PartPocket
   hebt sie dann zwar automatisch auf `https://` an und zeigt einen Hinweis,
   sauber ist es aber nur mit korrekt gesetztem `TRUSTED_PROXIES`.

**Ohne Selbstregistrierung (`OAUTH_DCR_ENABLED=0`):** Ein Admin legt unter
`/tools/oauth_clients` einen Client an:

- Redirect-URI: `dev.axonbyte.partpocket:/oauth/callback`
- Die Client-ID gibt man in der App ein, wenn sie danach fragt.

**Zugriff widerrufen:** in den Part-DB-Benutzereinstellungen unter
„Connected apps“.

### Ohne OAuth: API-Token

In Part-DB die Benutzereinstellungen öffnen und im Abschnitt „API-Tokens“
einen Token anlegen. Für Bestandsänderungen braucht er mindestens die Stufe
„Edit“. Den Token (`tcp_…`) in die App kopieren oder als QR-Code scannen.

## Entwicklung

Voraussetzungen: Flutter (stable, getestet mit 3.41), Xcode (iOS),
Android Studio / Android SDK (Android).

```bash
flutter pub get
flutter test            # Unit- und Widget-Tests
flutter run             # auf angeschlossenem Gerät / Simulator
```

Optionaler Test gegen eine echte Instanz (Zugangsdaten nie committen):

```bash
PARTDB_URL=parts.example.com PARTDB_TOKEN=tcp_… flutter test test/live
```

### Im Simulator / Emulator testen

Schritt-für-Schritt-Anleitung: [docs/TESTEN_IM_EMULATOR.md](docs/TESTEN_IM_EMULATOR.md)

### iPhone mit kostenloser Apple-ID

1. `open ios/Runner.xcworkspace`
2. Unter *Runner → Signing & Capabilities* „Automatically manage signing“
   aktivieren und als Team deine Apple-ID („Personal Team“) wählen. Ist die
   Bundle-ID `dev.axonbyte.partpocket` schon vergeben, eine eigene wählen;
   dann auch das URL-Schema in `Info.plist`, `build.gradle.kts` und
   `OAuthConfig.redirectScheme` anpassen.
3. iPhone per Kabel verbinden. *Einstellungen → Datenschutz & Sicherheit →
   Entwicklermodus* aktivieren (Neustart).
4. `flutter run` (oder ▶ in Xcode).
5. Beim ersten Start: *Einstellungen → Allgemein → VPN & Geräteverwaltung →
   Entwickler-App → Vertrauen*.
6. Mit einem kostenlosen Account läuft die App 7 Tage und muss danach neu
   installiert werden.

### Architektur

```
lib/
  core/
    api/        dio-Client, Auth-Interceptor, Fehler-Mapping, PartDbApi-Fassade
    auth/       Credentials, SessionStore (Keychain/Keystore), TokenManager, Session-Controller
    config/     ServerProfile (vorbereitet für mehrere Server)
    router/     go_router mit Login-Guard
    theme/ ui/ util/
  features/
    auth/       Server-Prüfung, OAuth (DCR + AppAuth), API-Token, Screens
    parts/      Suche, Detailansicht, Bestandsänderung
    scanner/    Etiketten-Parser (wie Part-DB), Auflösung per API, Scan-Screen
    account/    Benutzer/Server/Logout
  l10n/         app_de.arb (Vorlage), app_en.arb
api_spec/       Kopie der OpenAPI-Spezifikation (Part-DB 2.15.0)
test/fixtures/  echte (anonymisierte) API-Antworten für die Tests
```

Die API-Modelle sind **von Hand geschrieben** und nicht aus der
OpenAPI-Spezifikation generiert. Die Spezifikation von Part-DB 2.15 beschreibt
eingebettete Objekte unvollständig: `Parameter-Read` enthält dort nur
`name`/`id`, die echte Antwort liefert aber `formatted`, `value_typical` usw.
Listen kommen bei `Accept: application/json` als nacktes Array. Die Parser
sind deshalb tolerant und werden gegen echte Antworten getestet. Die Kopie
der Spezifikation dient als Referenz, um Änderungen bei Part-DB-Updates zu
erkennen.

Alle Pfade und Feldnamen der Part-DB-API stehen nur in `lib/core/api/`.
Ändert sich die Beta-API, muss man nur dort anpassen.

## Lizenz

[MIT](LICENSE): Nutzung, Änderung und Weitergabe sind frei erlaubt, auch
kommerziell. Bedingung ist nur, dass der Copyright- und Lizenzhinweis
erhalten bleibt.

PartPocket nutzt keinen Part-DB-Code, sondern spricht
nur mit dessen API. Die AGPL von Part-DB gilt deshalb nicht für diese App.
