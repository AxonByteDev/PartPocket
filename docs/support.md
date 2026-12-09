---
title: PartPocket – Hilfe / Support
---

# PartPocket – Hilfe / Support

[Deutsch](#deutsch) · [English](#english)
{: .lang-links}

## Deutsch

### Kontakt

Fragen, Fehler und Wünsche bitte als **Issue** auf GitHub melden:
<https://github.com/AxonByteDev/PartPocket/issues>

Bitte gib dabei deine iOS-Version und deine Part-DB-Version (steht im
Konto-Tab) an.
Schicke **niemals** deinen API-Token oder Zugangsdaten mit.

### Häufige Fragen

**Brauche ich einen eigenen Server?**
Ja, PartPocket ist eine App für [Part-DB](https://github.com/Part-DB/Part-DB-server)
ab Version 2.x mit aktivierter API. Zum Ausprobieren gibt es auf dem
Startbildschirm den Demo-Modus.

**Die Anmeldung über den Browser klappt nicht.**
OAuth muss in Part-DB aktiviert sein. Alternativ kannst du dich mit einem
API-Token anmelden (in Part-DB unter Benutzereinstellungen → API-Tokens).
Für Bestandsänderungen braucht der Token mindestens die Stufe „Edit“.

**Wie lege ich neue Bauteile aus Anbieterdaten an?**
In der Bauteilsuche oben auf ⊕ tippen, Herstellernummer eingeben oder den
Barcode auf der Händlertüte scannen. Das braucht Part-DB ab Version 2.21
und mindestens einen in Part-DB eingerichteten Info-Provider (z. B. für
einen Distributor). Der Benutzer braucht die Rechte „Bauteile anlegen“ und
„Bauteile aus Info-Providern anlegen“, der API-Token mindestens die Stufe
„Edit“. Antwortet ein Anbieter mit einem Fehler, wird er übersprungen und
die Treffer der anderen werden trotzdem angezeigt. Welche Anbieter
durchsucht werden, stellst du über die Schalter oben ein; die App merkt
sich die Auswahl je Server.

**Der ⊕-Knopf fehlt.**
Er erscheint nur, wenn der Server Part-DB 2.21 oder neuer meldet. Nach
einem Server-Update aktualisiert die App die Version beim nächsten Start
oder wenn du den Konto-Tab öffnest.

**Wie entferne ich einen leeren Bestand oder lösche ein Bauteil?**
Ist ein Bestand auf 0, steht in seinem Menü „Bestand entfernen“. Der
Lagerort selbst bleibt erhalten. Ganze Bauteile löschst du in der
Detailansicht über das Menü oben rechts; dafür braucht der Benutzer in
Part-DB das Recht „Bauteile löschen“.

**Warum nur HTTPS?**
Damit Zugangsdaten nicht unverschlüsselt übertragen werden.

**Welche Daten sammelt die App?**
Keine. Siehe [Datenschutzerklärung](privacy).

## English

### Contact

Please report questions, bugs and requests as an **issue** on GitHub:
<https://github.com/AxonByteDev/PartPocket/issues>

Include your iOS version and your Part-DB version (shown in the Account
tab). **Never**
include your API token or credentials.

### FAQ

**Do I need my own server?**
Yes, PartPocket is an app for [Part-DB](https://github.com/Part-DB/Part-DB-server)
version 2.x with the API enabled. To try it out, use demo mode on the start
screen.

**Signing in via the browser does not work.**
OAuth must be enabled in Part-DB. Alternatively, sign in with an API token
(in Part-DB under user settings → API tokens). To change stock, the token
needs at least the “edit” level.

**How do I create new parts from supplier data?**
In the parts search, tap ⊕ at the top, then enter the manufacturer part
number or scan the barcode on the supplier's bag. This needs Part-DB 2.21
or later and at least one info provider configured in Part-DB (e.g. for a
distributor). The user needs the permissions “Create parts” and “Create
parts from info providers”, and the API token at least the “edit” level.
If a supplier returns an error, it is skipped and the results of the
others are still shown. Use the switches at the top to choose which
suppliers are searched; the app remembers your choice per server.

**The ⊕ button is missing.**
It only appears when the server reports Part-DB 2.21 or later. After a
server update, the app refreshes the version on the next start or when
you open the Account tab.

**How do I remove an empty lot or delete a part?**
When a lot is at 0, its menu shows “Remove stock entry”. The storage
location itself is kept. To delete a whole part, use the menu at the top
right of the detail view; the user needs the “Delete parts” permission in
Part-DB.

**Why HTTPS only?**
So that credentials are never sent unencrypted.

**What data does the app collect?**
None. See the [privacy policy](privacy#english).
