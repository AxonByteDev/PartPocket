# PartPocket im App Store veröffentlichen

Schritt für Schritt. In der App ist alles vorbereitet: Demo-Modus für die
Prüfung, Datenschutz-Manifest, Angabe zur Verschlüsselung, Texte und
Screenshots. Offen sind nur die Schritte mit deinem Apple-Konto.

## 1. Apple Developer Program

- Anmelden unter <https://developer.apple.com/programs/> (99 € pro Jahr).
- **Wichtig:** Als Privatperson erscheint im App Store dein **echter
  Name** als Anbieter. Ein anderer Name, z. B. ein Firmenname, ist nur mit
  einem Konto als Organisation möglich. Dafür brauchst du eine
  eingetragene Firma und eine D-U-N-S-Nummer.

## 2. Datenschutzerklärung und Support-Seite online stellen

Apple verlangt beide Adressen.

1. Projekt nach <https://github.com/AxonByteDev/PartPocket> hochladen:
   `./tool/publish_github.sh` (prüft vorher auf private Daten).
2. GitHub Pages ist eingeschaltet (Branch `main`, Ordner `/docs`).
   - Datenschutz-URL: `https://axonbytedev.github.io/PartPocket/privacy`
   - Support-URL: `https://axonbytedev.github.io/PartPocket/support`
   - Marketing-URL (optional): `https://axonbytedev.github.io/PartPocket/`

## 3. App in App Store Connect anlegen

1. <https://appstoreconnect.apple.com> → Apps → „+“ → Neue App.
2. Plattform iOS, Name `PartPocket`, primäre Sprache Deutsch,
   Bundle-ID `dev.axonbyte.partpocket`, SKU `partpocket-ios`.
   - Erscheint die Bundle-ID nicht in der Liste, registrierst du sie unter
     <https://developer.apple.com/account/resources/identifiers>. Oder du
     öffnest das Projekt einmal in Xcode, dann übernimmt die automatische
     Signierung das.
   - Ist der Name „PartPocket“ schon vergeben, nimm eine Variante wie
     „PartPocket – Bauteillager“.

## 4. Build hochladen

1. In Xcode → Settings → Accounts prüfen, dass dein Team das bezahlte
   Konto ist. Die Team-ID im Projekt muss dazu passen (Xcode → Runner →
   Signing & Capabilities).
2. Versionsnummer in `pubspec.yaml` (z. B. `version: 1.1.0+2`). Für jeden weiteren
   Upload muss die Zahl hinter dem `+` steigen.
3. Bauen: `./tool/build_release_ipa.sh`. Das IPA landet unter
   `build/ios/ipa/`.
4. Hochladen mit der kostenlosen App **Transporter** aus dem Mac App Store:
   IPA hineinziehen und auf „Liefern“ klicken. Nach 10–30 Minuten erscheint
   der Build in App Store Connect.

## 5. TestFlight (empfohlen)

Unter TestFlight kannst du dich selbst als internen Tester eintragen und
den Build auf dem iPhone installieren. Er läuft 90 Tage und nicht nur
7 Tage wie beim kostenlosen Konto. Prüfe dort einmal die Demo und die
Anmeldung an deinem Server.

## 6. Angaben in App Store Connect

Alle Texte stehen in [`metadata.md`](metadata.md):

- Name, Untertitel, Werbetext, Beschreibung, Schlüsselwörter auf Deutsch
  und Englisch
- **Screenshots:** [`screenshots-6.9/`](screenshots-6.9) (1320 × 2868) und [`screenshots-6.3/`](screenshots-6.3) (1206 × 2622), je 8 Bilder
  auf Deutsch (`de-…`) und Englisch (`en-…`). Sie passen für alle
  iPhone-Größen. Neu erzeugen mit `tool/take_screenshots.sh` (siehe
  Schritt 8).
- **App-Datenschutz:** „Daten werden nicht erhoben“
- **Altersfreigabe:** alle Fragen mit „Nein“ beantworten, ergibt 4+
- **Kategorie:** Produktivität
- **Preis:** kostenlos, Verfügbarkeit: alle Länder (oder Auswahl)
- **Hinweise für die Prüfung:** Text aus `metadata.md` (Demo-Modus erklären)
- **Exportkontrolle:** ist durch die App bereits beantwortet, es kommt
  keine Rückfrage

## 7. Zur Prüfung einreichen

Build auswählen, „Zur Prüfung hinzufügen“ und dann „Einreichen“. Die
Prüfung dauert meist 1–3 Tage. Bei einer Ablehnung nennt Apple den Grund.
Häufige Gründe bei solchen Apps sind:

- „App benötigt Konto“: auf den Demo-Modus verweisen, Text steht in
  `metadata.md`.
- „Name von Drittanbieter“: Part-DB wird nur als kompatibel genannt; der
  Hinweis „kein offizielles Projekt“ steht in der Beschreibung.

## 8. Update veröffentlichen (z. B. 1.1.0)

1. Versionsnummer in `pubspec.yaml` erhöhen, z. B. `version: 1.1.0+2`.
   Die Zahl vor dem `+` sehen die Nutzer im App Store. Sie muss höher sein
   als die Version im Store. Die Zahl hinter dem `+` (Build) muss bei jedem
   Upload steigen.
2. Bauen und hochladen wie in Schritt 4 (`./tool/build_release_ipa.sh`,
   Transporter).
3. In App Store Connect links neben „iOS-App“ auf **„+“** tippen und die
   neue Versionsnummer eintragen (z. B. `1.1.0`).
4. **„Neuerungen in dieser Version“** ausfüllen (Deutsch und Englisch, Text
   steht in [`metadata.md`](metadata.md)). Dieses Feld gibt es erst ab dem
   ersten Update und es ist Pflicht.
5. Unter **„Informationen zur App-Prüfung“ → „Anmerkungen“** den Text aus
   `metadata.md` („Hinweise für die Prüfung“) neu einfügen. Für 1.1.0 ist
   dort beschrieben, wie die Prüfer „Bauteil aus Anbieterdaten“ in der Demo
   ausprobieren.
6. Screenshots, Beschreibung und Datenschutz übernimmt App Store Connect
   aus der vorigen Version. Sie müssen nur ersetzt werden, wenn sich etwas
   Sichtbares geändert hat. **Für 1.1.0 ersetzen:**
   - Werbetext und Beschreibung (DE und EN) aus `metadata.md` neu einfügen.
     Der Werbetext lässt sich auch später ohne neue Prüfung ändern.
   - Screenshots: unter „App-Vorschau und Screenshots“ je Sprache die
     alten Bilder löschen und die 8 neuen aus `screenshots-6.9/` (und
     optional `screenshots-6.3/`) in der Reihenfolge 1–8 hineinziehen.
     Die Bilder erzeugt `tool/take_screenshots.sh` (Demo-Modus, Uhrzeit
     9:41, beide Größen, beide Sprachen, dauert etwa 15 Minuten). Das
     Skript aktualisiert auch die Bilder der Webseite in `docs/assets/img/`.
   - Datenschutz bleibt „Daten werden nicht erhoben“: Die Anbietersuche
     läuft über den eigenen Part-DB-Server.
7. Unter „Build“ den neuen Build auswählen, dann „Zur Prüfung hinzufügen“
   und „Einreichen“.
8. Erst wenn die Version im Store ist und getestet wurde: Änderungen auf
   GitHub veröffentlichen (`tool/publish_github.sh`).

### Warum zeigt die Suche im App Store keine Bilder?

Ist die App auf dem eigenen iPhone **installiert** (Knopf „Öffnen“),
zeigt der App Store in der Suche nur die kompakte Zeile ohne
Screenshot-Vorschau. Das ist bei allen Apps so und kein Fehler. Zum
Prüfen die Suche auf einem Gerät ohne die App ansehen oder die App kurz
löschen.

Fehlen die Bilder auch dort, im Abschnitt „App-Vorschau und Screenshots“
prüfen, ob für **6,9"** (oder 6,5") Screenshots in **beiden Sprachen**
(Deutsch und Englisch) hinterlegt sind. Die Suche zeigt die Bilder der
Sprache, in der der App Store läuft.

## Rechtliches (keine Rechtsberatung)

- Eine kostenlose Hobby-App ohne Einnahmen braucht in der Regel kein
  Impressum. Sobald Geld fließt oder du geschäftsmäßig auftrittst,
  solltest du das prüfen.
- Für den Verkauf in der EU verlangt Apple Angaben nach dem Digital
  Services Act (DSA). Für kostenlose Apps ohne Gewinnabsicht kannst du
  angeben, kein „Händler“ zu sein. Dann werden keine Kontaktdaten
  angezeigt.
