# PartPocket – Companion für Part-DB

Kostenlose Mobile-App (iOS + Android) mit offenem Quelltext für selbstgehostete
[Part-DB](https://github.com/Part-DB/Part-DB-server)-Instanzen.

> PartPocket ist ein unabhängiges Projekt und kein offizielles Produkt des
> Part-DB-Projekts.

**Status:** frühe Entwicklung. Der Login (OAuth2 + API-Token) ist fertig;
Bauteilsuche, Detailansicht, Bestandsänderung und Etiketten-Scan folgen.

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
- Nur HTTPS, Material 3, Hell-/Dunkelmodus, Deutsch und Englisch

## Voraussetzungen auf dem Server

- Part-DB mit API. Entwickelt und getestet mit **2.15.0**. Die Part-DB-API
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
    home/       Übersicht (Benutzer/Server/Logout)
  l10n/         app_de.arb (Vorlage), app_en.arb
api_spec/       Kopie der OpenAPI-Spezifikation (Part-DB 2.15.0)
```

Alle Pfade und Feldnamen der Part-DB-API stehen nur in `lib/core/api/`.
Ändert sich die Beta-API, muss man nur dort anpassen.

## Lizenz

[PolyForm Noncommercial 1.0.0](LICENSE.md): Nutzung, Änderung und Weitergabe
sind für nicht-kommerzielle Zwecke erlaubt (u. a. privat, Hobby, Forschung,
gemeinnützige Organisationen, Bildungseinrichtungen). Kommerzielle Nutzung
braucht eine gesonderte Erlaubnis.

Hinweis: Das ist eine „Source-available“-Lizenz und keine
OSI-Open-Source-Lizenz. PartPocket nutzt keinen Part-DB-Code, sondern spricht
nur mit dessen API. Die AGPL von Part-DB gilt deshalb nicht für diese App.
