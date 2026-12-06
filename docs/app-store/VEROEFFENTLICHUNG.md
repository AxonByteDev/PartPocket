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

1. Ein öffentliches GitHub-Repository anlegen, z. B. `PartPocket`, und das
   Projekt hochladen. Die Git-Historie ist bereits bereinigt.
2. In `docs/privacy.md` und `docs/app-store/metadata.md` den Platzhalter
   `[[REPO_URL]]` durch die Repository-Adresse ersetzen.
3. Datenschutz-URL: `https://github.com/<konto>/PartPocket/blob/main/docs/privacy.md`.
   Für eine schönere Adresse kannst du GitHub Pages nutzen (Settings →
   Pages → Branch `main`, Ordner `/docs`).
4. Support-URL: `https://github.com/<konto>/PartPocket/issues`.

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
2. Versionsnummer in `pubspec.yaml` (`version: 1.0.0+1`). Für jeden weiteren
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
- **Screenshots:** [`screenshots/`](screenshots) – 6,9"-iPhone, je 6 Bilder
  auf Deutsch (`de-…`) und Englisch (`en-…`). Sie passen für alle
  iPhone-Größen.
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

## Rechtliches (keine Rechtsberatung)

- Eine kostenlose Hobby-App ohne Einnahmen braucht in der Regel kein
  Impressum. Sobald Geld fließt oder du geschäftsmäßig auftrittst,
  solltest du das prüfen.
- Für den Verkauf in der EU verlangt Apple Angaben nach dem Digital
  Services Act (DSA). Für kostenlose Apps ohne Gewinnabsicht kannst du
  angeben, kein „Händler“ zu sein. Dann werden keine Kontaktdaten
  angezeigt.
