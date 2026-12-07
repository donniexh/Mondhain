# Notizbuch – eigene Notizen im Spiel

Für Claude Code. Neues Modul `Mondhain/Modules/Notizbuch.lua` (in die .toc).
Release nur mit „Freigabe“.

## Kern: selbst schreiben
- Fenster im Mondhain-Stil (`SkinPanel`), ca. 520 × 440, verschiebbar, Größe ziehbar,
  Position/Größe gespeichert.
- Links: Liste der Seiten (Titel + Datum der letzten Änderung), oben Suchfeld (sucht in Titel
  und Text), unten „+ Neue Seite“.
- Rechts: Titelzeile + großes mehrzeiliges Textfeld (ScrollFrame + EditBox, Zeilenumbruch,
  Strg+A/C/V funktionieren). **Speichert automatisch** beim Tippen (kurz verzögert) und beim Schließen.
- Seite löschen über Rechtsklick in der Liste, mit Rückfrage. Seiten per Ziehen umsortieren
  oder anheften (Pin oben).
- Speicherort: kontoweit (SavedVariables), auf allen Twinks gleich. Pro Seite Schalter
  „nur dieser Charakter“.
- Esc schließt das Fenster; während man tippt, nimmt die EditBox die Tastatur, danach wieder frei
  (Bewegen im Spiel darf nicht hängen bleiben).

## Schnell-Notiz
- `/notiz <Text>` oder Tastenkürzel (Belegung im Tastaturmenü unter „Mondhain“): hängt eine Zeile
  an die Seite „Schnellnotizen“ an, mit Zone und Uhrzeit davor, z. B.
  `[07.12. 22:04 · Feralas] Händler mit Rezept bei Feathermoon`.
- `/notiz` ohne Text öffnet das Buch.

## Öffnen
- Eintrag im Addon-Menü (AddonCompartment) und im Mondhain-Launcher, Befehl `/notiz`.

## Nicht in diesem Paket
- Keine vorgefertigten Inhalte, kein Teilen, keine Kartennotizen – erst wenn Ben es möchte.

## Prüfliste
- [ ] Schreiben, Speichern, nach /reload und Neustart noch da.
- [ ] Suche, Löschen mit Rückfrage, Anheften, Umsortieren.
- [ ] Kontoweit vs. nur Charakter.
- [ ] Schnell-Notiz mit Zone/Uhrzeit; Tastenkürzel.
- [ ] Nach Schließen ist die Tastatur wieder fürs Spiel frei.
