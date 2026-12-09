# App-Store-Texte

Zum Einfügen in App Store Connect. Repository:
<https://github.com/AxonByteDev/PartPocket>.

## Allgemein (für beide Sprachen)

| Feld | Wert |
|---|---|
| Bundle-ID | `dev.axonbyte.partpocket` |
| SKU | `partpocket-ios` |
| Primäre Sprache | Deutsch |
| Kategorie | Produktivität (Productivity); optional zweite: Dienstprogramme (Utilities) |
| Preis | kostenlos |
| Altersfreigabe | alle Fragen „Nein“ / „Keine“ → 4+ |
| Copyright | `2026 AxonByteDev` |
| Datenschutz-URL | `https://axonbytedev.github.io/PartPocket/privacy` |
| Support-URL | `https://axonbytedev.github.io/PartPocket/support` |
| Marketing-URL | `https://axonbytedev.github.io/PartPocket/` (optional) |
| App-Datenschutz („App Privacy“) | **„Daten werden nicht erhoben“ / „Data Not Collected“** |
| Exportkontrolle | durch `ITSAppUsesNonExemptEncryption = false` beantwortet |
| Geräte | nur iPhone |

---

## Deutsch

**Name** (max. 30): `PartPocket`

**Untertitel** (max. 30): `Elektronik-Lager für unterwegs`

**Werbetext** (max. 170):
> Neu: Bauteile aus Herstellerdaten anlegen – Tüte scannen, fertig.
> Suchen, scannen, Bestände buchen, Projekte picken. Für deinen eigenen
> Part-DB-Server, ohne Tracking.

**Schlüsselwörter** (max. 100 Zeichen, Komma ohne Leerzeichen):
```
Part-DB,Bauteile,Lager,Elektronik,Inventur,Stückliste,BOM,Barcode,Maker,Werkstatt
```

**Beschreibung** (max. 4000):
```
PartPocket bringt deine Part-DB-Lagerverwaltung aufs iPhone. Suche Bauteile, scanne Etiketten, buche Bestände und stelle Projekte direkt am Regal zusammen.

PartPocket ist eine Begleit-App für Part-DB, die Open-Source-Lagerverwaltung für elektronische Bauteile. Du brauchst einen eigenen Part-DB-Server (Version 2.x mit aktivierter API). Ohne Server kannst du die App im Demo-Modus mit Beispieldaten ausprobieren.

BAUTEILE FINDEN
• Suche in Name, Beschreibung, Herstellernummer und IPN
• Filter nach Kategorie und Lagerort als aufklappbarer Baum, inklusive Unterorten
• Detailansicht mit Bildern, Beständen je Lagerort, Parametern, Bezugsquellen mit Staffelpreisen und Anhängen
• PDFs wie Datenblätter und Schaltpläne öffnen sich direkt in der App

NEUE BAUTEILE ANLEGEN (ab Part-DB 2.21)
• Herstellernummer eingeben oder den Barcode auf der Tüte des Händlers scannen
• Part-DB holt Beschreibung, Parameter, Datenblätter und Bilder bei den Anbietern, die auf deinem Server eingerichtet sind
• Kategorie wird vorgeschlagen, fehlende Kategorien legt die App auf Wunsch mit allen Oberkategorien an
• Lagerort und Anfangsbestand gleich mit erfassen

SCANNEN
• Part-DB-Etiketten für Bauteile, Bestände und Lagerorte (QR, DataMatrix, Code 39/93/128, EAN)
• Barcodes auf Händlertüten zum Anlegen neuer Bauteile
• Die Erkennung läuft komplett auf dem Gerät

BESTAND
• Entnehmen und Hinzufügen mit Kommentar für das Änderungsprotokoll
• Umlagern an einen anderen Lagerort
• Neue Bestände anlegen, Fotos direkt hochladen
• Leere Bestände entfernen, damit der Lagerort wieder frei ist; Bauteile löschen
• Einkaufsliste: Teile unter Mindestbestand und Bestände, die nachgefüllt werden müssen

PROJEKTE
• Stückliste als Pickliste nach Lagerort sortiert
• Bau-Anzahl einstellen, fehlende Teile auf einen Blick
• Gepickte Teile gesammelt ausbuchen, nach Übersicht und Bestätigung
• Dokumente zum Projekt öffnen

INVENTUR
• Stichprobe: die am längsten nicht gezählten Bestände zuerst
• Vollinventur Lagerort für Lagerort mit Fortschrittsanzeige

DATENSCHUTZ
• Keine Konten beim Entwickler, kein Tracking, keine Werbung, keine Analyse
• Die App spricht nur mit deinem eigenen Server
• Zugangsdaten liegen im iOS-Schlüsselbund
• Nur HTTPS

Weitere Funktionen: mehrere Server, Offline-Ansicht der zuletzt geladenen Daten, Hell- und Dunkelmodus, Deutsch und Englisch.

PartPocket ist Open Source (MIT-Lizenz) und kein offizielles Projekt von Part-DB.
```

**Neuerungen**: siehe Abschnitt „Neuerungen in dieser Version (1.1.0)“ unten.

---

## English

**Name** (max. 30): `PartPocket`

**Subtitle** (max. 30): `Electronics inventory on the go`

**Promotional text** (max. 170):
> New: create parts from supplier data – just scan the bag. Search,
> scan, update stock and pick projects. For your own Part-DB server,
> no tracking.

**Keywords** (max. 100):
```
Part-DB,parts,inventory,electronics,stocktake,BOM,barcode,maker,workshop,components
```

**Description** (max. 4000):
```
PartPocket brings your Part-DB inventory to your iPhone. Search parts, scan labels, update stock and pick project parts right at the shelf.

PartPocket is a companion app for Part-DB, the open-source inventory system for electronic components. You need your own Part-DB server (version 2.x with the API enabled). Without a server, you can try the app in demo mode with sample data.

FIND PARTS
• Search name, description, manufacturer part number and IPN
• Filter by category and storage location in a collapsible tree, including sub-locations
• Detail view with images, stock per location, parameters, suppliers with price breaks and attachments
• PDFs such as datasheets and schematics open right in the app

CREATE NEW PARTS (Part-DB 2.21 or later)
• Enter the manufacturer part number or scan the barcode on the supplier's bag
• Part-DB fetches description, parameters, datasheets and images from the suppliers configured on your server
• A category is suggested; missing categories, including all parent categories, can be created on request
• Add storage location and initial stock in the same step

SCAN
• Part-DB labels for parts, lots and storage locations (QR, DataMatrix, Code 39/93/128, EAN)
• Barcodes on supplier bags for creating new parts
• Recognition runs entirely on the device

STOCK
• Withdraw and add with a comment for the change log
• Move stock to another location
• Create new lots, upload photos directly
• Remove empty lots so the location is free again; delete parts
• Shopping list: parts below minimum stock and lots that need refilling

PROJECTS
• Bill of materials as a pick list sorted by location
• Set the build count, see missing parts at a glance
• Book out picked parts in one go, after review and confirmation
• Open project documents

STOCKTAKE
• Spot check: lots not counted for the longest time first
• Full stocktake location by location with progress

PRIVACY
• No developer accounts, no tracking, no ads, no analytics
• The app talks only to your own server
• Credentials are stored in the iOS Keychain
• HTTPS only

Also: multiple servers, offline view of recently loaded data, light and dark mode, German and English.

PartPocket is open source (MIT licence) and not an official Part-DB project.
```

**What's New**: see section "Neuerungen in dieser Version (1.1.0)" below.

---

## Neuerungen in dieser Version (1.1.0)

Feld „Neuerungen in dieser Version“ in App Store Connect (max. 4000 Zeichen).

**Deutsch**

```
• Neues Bauteil aus Hersteller- und Händlerdaten anlegen (ab Part-DB 2.21): Herstellernummer eingeben oder den Barcode der Tüte scannen. Part-DB übernimmt Beschreibung, Parameter, Datenblätter und Bilder.
• Fehlende Kategorien des Anbieters lassen sich dabei direkt mit anlegen.
• Bauteile können gelöscht werden.
• Leere Bestände entfernen: Ist ein Lagerort eines Bauteils leer, kann er aus dem Bauteil entfernt werden und ist wieder frei. Nach dem Entnehmen oder Umlagern fragt die App direkt nach.
• Filter für Kategorien und Lagerorte als aufklappbare Liste – übersichtlich auch bei vielen Unterebenen.
• Die Part-DB-Version im Konto wird jetzt aktualisiert; nach einem Server-Update erscheint ein Hinweis.
```

**English**

```
• Create new parts from manufacturer and supplier data (Part-DB 2.21 or later): enter the part number or scan the barcode on the bag. Part-DB fills in description, parameters, datasheets and images.
• Missing supplier categories can be created right away.
• Parts can be deleted.
• Remove empty stock entries: when a part's storage location is empty, it can be removed from the part and is free again. The app offers this right after withdrawing or moving stock.
• Category and storage location filters are now a collapsible tree – easy to use even with many levels.
• The Part-DB version shown under Account is now kept up to date; you get a notice after a server update.
```

## Hinweise für die Prüfung (App Review Information, Englisch)

**Sign-in required:** Nein ankreuzen bzw. Demo-Modus beschreiben. Feld
„Notes“:

```
PartPocket is a client for Part-DB, an open-source, self-hosted inventory system for electronic components (https://github.com/Part-DB/Part-DB-server). Users connect to their own server, so there is no central account.

To review the app without a server, tap "Try the demo" on the start screen. The demo uses sample data built into the app (no network access) and supports all features: search, part details, PDF viewer, stock changes, moving stock, adding lots and photos, removing empty stock entries, deleting parts, projects with book-out, stocktake and the shopping list. Changes are discarded when you tap "End demo" in the Account tab.

New in 1.1.0 – creating a part from supplier data: in the Parts tab, tap the ⊕ button at the top. In the demo, two sample suppliers ("Demo distributor", "Demo catalogue") are built in. Search for "LM358", "1N4148", "BC547" or "ESP32", tap a result, choose a category (or tap "Create category" to create the suggested one) and tap "Create part". "RC0805" shows the notice that the part already exists. With a real server, Part-DB 2.21 or later queries the suppliers configured there; the app itself only talks to the user's Part-DB server.

Scanning: the scanner tab recognises Part-DB labels. In the demo you can type a code into the manual field instead, e.g. "P0005" (part), "L0001" (stock lot) or "S0003" (storage location).

The app collects no data. It only connects to the Part-DB server entered by the user.
```

**Kontakt für die Prüfung:** Name, Telefon und E-Mail sind Pflicht, Apple
zeigt sie nicht öffentlich an.
