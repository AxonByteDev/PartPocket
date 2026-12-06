# PartPocket im Simulator / Emulator testen

So testest du die App auf dem Mac, ohne iPhone und ohne Apple-ID-Signierung.
Beide Wege funktionieren unabhängig voneinander.

|                         | iOS-Simulator              | Android-Emulator               |
|-------------------------|----------------------------|--------------------------------|
| Einrichtung             | keine (Xcode reicht)       | einmalig Lizenzen akzeptieren  |
| OAuth-Login             | ✅                          | ✅ (über Chrome)                |
| API-Token einfügen      | ✅ (Mac-Zwischenablage)     | ✅ (Mac-Zwischenablage)         |
| QR-Code scannen         | ❌ keine Kamera             | ✅ mit Mac-Webcam (s. u.)       |
| Erster Build            | ca. 1 Minute               | ca. 4 Minuten                  |

Alle Befehle laufen im Terminal im Projektordner:

```bash
cd PartPocket   # in den Projektordner wechseln
```

---

## 0. Einmalig: Umgebung prüfen

```bash
flutter doctor
```

Für den iOS-Simulator muss **Xcode** einen grünen Haken haben. Für Android
**Android toolchain**. Meldet doctor dort „Some Android licenses not
accepted“, einmal das hier ausführen und jede Frage mit `y` bestätigen:

```bash
flutter doctor --android-licenses
```

Abhängigkeiten laden (nach jedem `git pull` sinnvoll):

```bash
flutter pub get
```

---

## 1. iOS-Simulator

### Starten

**Am einfachsten mit dem Skript.** Es startet den Simulator, wartet, bis er
gebootet ist, und startet dann die App:

```bash
scripts/run-ios-simulator.sh                  # iPhone 17
scripts/run-ios-simulator.sh "iPhone 17 Pro"  # anderes Gerät
scripts/run-ios-simulator.sh --list           # verfügbare Geräte anzeigen
```

Oder manuell:

```bash
open -a Simulator            # öffnet den zuletzt benutzten Simulator
flutter devices              # zeigt u. a. "iPhone 17 (mobile) • <ID> • ios • ... (simulator)"
flutter run -d "iPhone 17"   # baut, installiert und startet die App
```

Ein anderes Modell wählst du im Simulator unter *File → Open Simulator*.
Gibt es nur ein Gerät, reicht `flutter run`.

### Während die App läuft (im Terminal)

| Taste | Wirkung |
|-------|---------|
| `r`   | Hot Reload: Code-Änderungen sofort übernehmen, Zustand bleibt |
| `R`   | Hot Restart: App neu starten (Login bleibt gespeichert) |
| `q`   | Beenden |

### Login testen

1. Server-Adresse eingeben, z. B. `parts.example.com`, dann **Verbinden**.
2. **OAuth:** Auf **Mit Part-DB anmelden** tippen. iOS fragt *„PartPocket“
   möchte „parts.example.com“ zum Anmelden verwenden*. Mit **Fortfahren**
   bestätigen. Dann bei Part-DB anmelden, Zugriff erlauben (Stufe „Edit“
   wählen), und du landest wieder in der App.
3. **API-Token:** Auf *Stattdessen API-Token verwenden* tippen. Den Token
   auf dem Mac kopieren (⌘C). Der Simulator übernimmt die Mac-Zwischenablage
   automatisch (*Edit → Automatically Sync Pasteboard* muss an sein). Dann
   in der App auf das Einfügen-Symbol tippen. iOS fragt einmal, ob das
   Einfügen erlaubt ist.
4. **QR-Code scannen geht im iOS-Simulator nicht**, er hat keine Kamera.
   Dafür den Android-Emulator nehmen.

### Funktionen testen

- **Suche:** Tab *Bauteile*, Suchbegriff eintippen (z. B. `esp`). Über
  *Kategorie* und *Lagerort* filtern.
- **Bestand ändern:** Ein Bauteil antippen, dann beim Bestand auf
  *Entnehmen* oder *Hinzufügen* tippen. Achtung: Das ändert die echten Daten
  auf deinem Server. Zum Testen danach wieder zurückbuchen.
- **Etiketten:** Tab *Scannen*. Im Simulator den Code unten von Hand
  eingeben, z. B. `P0226` (Bauteil 226), `L0221` (Bestand 221) oder `S0032`
  (Lagerort 32). Die Nummern stehen in der Weboberfläche in der URL des
  Bauteils bzw. Lagerorts.

### Nützliches

- **Dunkelmodus:** ⇧⌘A im Simulator. Oder *Features → Toggle Appearance*.
- **Englisch testen:** Im Simulator *Einstellungen → Allgemein → Sprache &
  Region*. Oder kurz per Terminal:
  `xcrun simctl spawn booted defaults write -g AppleLanguages '("en")'`.
  Danach die App neu starten.
- **Screenshot:** ⌘S im Simulator.

---

## 2. Android-Emulator

Der Emulator **Pixel 8** (Android 16, mit Play Store und Chrome) ist bei dir
schon eingerichtet. Chrome braucht man für den OAuth-Login.

### Starten

```bash
flutter emulators --launch Pixel_8   # Emulator hochfahren (1–3 Minuten)
flutter devices                      # Emulator erscheint als "emulator-5554" (… android-arm64 (emulator))
flutter run -d emulator-5554
```

Der erste Android-Build dauert einige Minuten (Gradle). Danach geht es
deutlich schneller.

**Speicher:** Der Emulator braucht rund **5 GB freien Arbeitsspeicher**. Ist
weniger frei, bootet er mit Software-Grafik und kann 10 Minuten und länger
„offline“ bleiben. Vorher also iOS-Simulator, Xcode und andere große Apps
schließen. Den iOS-Simulator beendest du mit `xcrun simctl shutdown all`.

### Login testen

1. Server-Adresse eingeben, dann **Verbinden**.
2. **OAuth:** Auf **Mit Part-DB anmelden** tippen. Die Part-DB-Loginseite
   öffnet sich in einem Chrome-Fenster innerhalb der App. Beim allerersten
   Chrome-Start erscheint ein Willkommensbildschirm. Dort *ohne Konto
   fortfahren* wählen. Danach anmelden und Zugriff erlauben, dann geht es
   zurück in die App.
3. **API-Token:** Der Emulator teilt sich die Zwischenablage mit dem Mac. Also
   auf dem Mac kopieren (⌘C) und in der App auf das Einfügen-Symbol tippen.
4. **QR-Code mit der Mac-Webcam scannen** (optional):
   1. In Android Studio *Device Manager* öffnen. Beim Pixel 8 auf ⋮ und
      dann *Edit* gehen.
   2. Unter *Advanced Settings → Camera → Back* den Wert **Webcam0**
      einstellen und speichern.
   3. Den Emulator neu starten.
   4. Unter *Stattdessen API-Token verwenden* auf **QR-Code scannen**
      tippen und der Webcam einen QR-Code mit dem Token zeigen (auf Papier
      oder auf einem zweiten Bildschirm). Android fragt beim ersten Mal nach
      der Kamera-Berechtigung.

   QR-Code für einen Test-Token erzeugen, z. B. mit
   `qrencode -t ANSIUTF8 'tcp_…'` (installieren mit `brew install qrencode`).

### Nützliches

- **Dunkelmodus / Sprache:** in den Android-Einstellungen des Emulators unter
  *Display* bzw. *System → Sprachen*.
- **Zurück-Taste:** die Seitenleiste des Emulators oder ⌘⌫.

---

## 3. Zurücksetzen und neu testen

Am saubersten ist der **Abmelden**-Button in der App. Er löscht die
gespeicherten Zugangsdaten.

Komplett zurücksetzen:

```bash
# iOS: App löschen UND Schlüsselbund leeren (Keychain-Einträge überleben das Löschen der App!)
xcrun simctl uninstall booted dev.axonbyte.partpocket
xcrun simctl keychain booted reset

# Android: App inkl. aller Daten löschen
adb uninstall dev.axonbyte.partpocket
```

Die beim OAuth-Login automatisch registrierten Clients findest du in
Part-DB unter `/tools/oauth_clients`. Erteilte Zugriffe stehen in deinen
Benutzereinstellungen unter „Connected apps“. Beides kannst du dort löschen
bzw. widerrufen.

---

## 4. Automatische Tests (ohne Simulator)

```bash
flutter test                 # alle Unit- und Widget-Tests, ca. 10 Sekunden
flutter analyze              # statische Code-Prüfung

# optional gegen deine echte Instanz (Token nie committen):
PARTDB_URL=parts.example.com PARTDB_TOKEN=tcp_… flutter test test/live
```

---

## 5. Fehlerbehebung

| Problem | Lösung |
|---------|--------|
| `No supported devices connected` | Simulator/Emulator ist noch nicht gestartet. Siehe oben, dann `flutter devices`. |
| iOS-Build: CocoaPods-Fehler | `cd ios && pod install --repo-update && cd ..`, danach erneut `flutter run`. |
| Merkwürdige Build-Fehler nach Paket-Updates | `flutter clean && flutter pub get` |
| Android-Emulator bleibt `offline` / startet ewig | Zu wenig freier Arbeitsspeicher (s. o.). Andere Apps schließen, Emulator beenden und per *Device Manager → ⋮ → Cold Boot Now* neu starten. Hilft das nicht: im Device Manager unter *Edit → Advanced Settings* den RAM auf 2048 MB senken. |
| „Server nicht erreichbar“ nur im Android-Emulator | Hat der Emulator Internet? In Chrome im Emulator die Adresse aufrufen. Sonst den Emulator mit *Cold Boot* neu starten (Device Manager → ⋮ → Cold Boot Now). |
| OAuth: Nach dem Login kehrt die App nicht zurück | Die App neu bauen (`q`, dann `flutter run`). Das URL-Schema wird nur beim Bauen eingetragen, Hot Reload reicht dafür nicht. |
| OAuth: Fehlermeldung von Part-DB über `invalid_client` | Der Client wurde auf dem Server gelöscht. Einfach erneut anmelden, die App registriert sich dann neu. |
| Hinweis „TRUSTED_PROXIES“ in der App | Nur ein Hinweis an den Server-Admin, die Anmeldung funktioniert trotzdem. Siehe README. |
