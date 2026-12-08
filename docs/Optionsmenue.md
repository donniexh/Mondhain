# Übergabe an Claude Code: Neues Optionsmenü für Mondhain

**Repo:** `donniexh/Mondhain` · **Spiel:** WoW Forever (nicht Classic/Retail)
**Auftraggeber:** Ben (Projektleiter). Claude ist der Fachmann. Antworten kurz und mit Ergebnis, keine langen Erklärungen.

---

## 0. Arbeitsregeln (unbedingt einhalten)

- Zips, Patches, Vorab- und Release-Versionen werden **nur** gebaut oder hochgeladen, wenn Ben ausdrücklich das Wort **„Freigabe“** sagt. „Bau mal“ o. Ä. zählt nicht. Nicht ständig nachfragen.
- Änderungen sammeln und in größeren Paketen liefern, keine Mini-Patches.
- Vorabversionen fortlaufend nummerieren, z. B. `Mondhain-Vorab-v1.59-01`, `-02` …
- Eine Sammel-Zip enthält immer **alle** Addon-Ordner, auch unveränderte. `.toc`-Versionen bei jeder Änderung hochzählen.
- `Mondhain_Multibox` wird **nicht** angefasst.
- Nicht dazuschreiben, dass etwas ungetestet ist. Ben weiß, dass du nicht im Spiel testen kannst.
- Ordnernamen (`Mondhain`, `Mondhain_Paladin` …) und SavedVariables bleiben unverändert. Die große Umbenennung kommt erst ganz am Schluss.

---

## 1. Ausgangslage (Stand Paket v1.58, Mondhain 0.69.9)

Das Menü liegt in `Mondhain/Modules/Options.lua` (≈1.508 Zeilen). Es besteht aus einer Kachelübersicht („Wohin willst du?“) mit 18 Kacheln. Jede Kachel öffnet eine von Hand gebaute Seite mit Zurück-Knopf. Bausteine: `checkbox`, `stepper` (+/−), `button`, `heading`, `pageHeader`. Die Bereiche stehen in der Tabelle `AREAS`.

Ben findet das Menü verwirrend und unlogisch. Er braucht zu lange, bis er etwas findet. Er will mehr Schieberegler und stufenlose Skalierung.

### Gefundene Probleme

1. **Fehler: doppelter Schlüssel `quests`.** `AREAS` enthält zwei Kacheln mit `key = "quests"` (Questtracker ≈ Z. 460, Quest-Automatik ≈ Z. 989). `ShowPage` speichert Seiten über `pages[area.key]` zwischen. Deshalb zeigt die zweite Kachel die Seite der ersten, und `ns.OpenOptions("quests")` öffnet immer die erste.
2. **Keine Gruppierung.** 18 gleichrangige Kacheln, Optik und Funktion gemischt. Zusammengehöriges ist verstreut: Optik in *Mitte*, *Ast* und *Wurzel*; Auren in *Stärkungen* und in *Einheiten* (Ziel-Auren); Kampf in *Kampf*, *Wächter* und *Mitte* (Schwungtimer).
3. **Keine Navigation.** Jeder Wechsel geht über Zurück → Übersicht → nächste Kachel.
4. **Keine Suche.**
5. **Keine Schieberegler.** 33 Stepper und 110 Haken. Bei großen Bereichen sind das sehr viele Klicks (z. B. Tafelbreite 80–300 in 10er-Schritten).
6. **58 Einstellungen mit „(nach /reload)“.** Kein Live-Feedback, besonders bei der Optik.
7. **Skalierung nur im Verschiebemodus:** Mausrad in 5-%-Schritten, 0,4–2,5 (`Core.lua` ≈ Z. 657). Kein Regler, keine Zahleneingabe, keine globale UI-Größe.
8. **Kein Scrollen.** Das Panel wächst mit der Seite (`panel:SetHeight(p.height)`). Lange Seiten (Einheiten ≈ 40 Zeilen) laufen auf 16:9-Bildschirmen aus dem Bild. Steve hat 16:9, Ben ein Curved-Breitbild. Beides muss passen.
9. **Hauptschalter stehen unten** („Wurzel anzeigen“, „Einheiten an“ usw. sind jeweils die letzte Zeile).
10. **Keine Profile**, kein Export/Import, kein Zurücksetzen pro Modul.

---

## 2. Ziel

### 2.1 Zwei Ansichten, eine Datenquelle

- **Einfach** (Standard beim ersten Start): Kachelübersicht wie heute, aber nur mit den wichtigsten Einstellungen (höchstens 5–6 pro Seite). Unten auf jeder Seite steht „Alle Optionen →“ und springt an die passende Stelle der erweiterten Ansicht.
- **Erweitert:** links Suchfeld und Baum (aufklappbare Kategorien), rechts der Inhalt mit Reitern.
- Fester Umschalter **Einfach | Erweitert** oben rechts. Die Wahl wird gespeichert.
- Beide Ansichten lesen **dieselbe Beschreibungstabelle**. Eine Einstellung erscheint im Einfach-Modus, wenn sie `einfach = true` trägt.

### 2.2 Kategorien (Erweitert) mit neutralen Namen

| Bereich | Inhalt (alte Kachel in Klammern) |
|---|---|
| Allgemein | Schrift, Holzrahmen, Fehlerfilter, Tooltip-IDs, Menüknopf, Abwählen per Klick (Anordnung, Einheiten) |
| **Skin** | Skin wählen (Druide, Paladin, Krieger …), Unterbau, Farbe/Palette, Wappen, Deko, Leistenhintergrund (Ast, Wurzel, Mitte) |
| **Layout** | Verschieben, UI-Größe global, Vorgaben, Grundaufstellung, Profile, Export/Import (Anordnung + großer Knopf) |
| Leisten | Aktionsleisten (ein Reiter pro Leiste), Haltungsleiste, Vorratsleiste, Tasten belegen, Wandel-/Mouseover-Zauber (Aktionsleisten, Gestalten, Vorratsleiste, Tasten belegen) |
| Einheiten | Spieler, Ziel, Ziel des Ziels, Fokus, Begleiter, Gruppe, Schlachtzug, Reichweite, **alle Auren** (Einheiten, Gruppe, Stärkungen) |
| Kampf | Kampfanzeige, Aura-Wächter, Schwungtimer, Zauberleiste, Stufenaufstieg, Schadensmesser (Kampf, Wächter, Teile von Mitte) |
| Welt & Komfort | Karte, Infotafeln, Chat, Questtracker, Quest-Automatik, Beute, Händler, Post (Karte, Chat, beide Quests, Beute) |

**Begriffe:**
- *Skin* = wie es aussieht. *Layout* = wo was sitzt und wie groß es ist.
- Aus „Gewand“ wird „Skin“, aus „Ast/Wurzel“ wird „Unterbau“, aus „Wächter“ wird „Aura-Wächter“, aus „Mitte“ wird „Leistenhintergrund“, aus „Tafeln“ werden „Infotafeln“.
- Die Klassen-Zusatzaddons erscheinen im Spiel als „Skin: Paladin“ usw. (nur Anzeigename, Ordner bleiben).
- Keine Hain- oder Druiden-Begriffe mehr in Bezeichnungen. Das Menü muss für jede Klasse passen.

### 2.3 Einfach-Modus: Kacheln

1. **Skin:** Skin wählen, Farbe, Deko an/aus
2. **Layout:** UI-Größe, Vorgaben Kompakt/Normal/Groß/Streamer 16:9, Knopf „Layout bearbeiten“
3. **Leisten:** Anzahl Tasten, Tastengröße, Kürzel an/aus
4. **Spieler & Ziel:** Größe, Schriftgröße, Porträt an/aus
5. **Gruppe:** an/aus, Größe, Testmodus
6. **Karte & Chat:** Kartengröße, Chatbreite, Chathöhe
7. **Komfort:** Auto-Plündern, Quest-Automatik, Händler
8. **Anordnung:** Verschieben, Grundaufstellung, Profil

Der große Knopf unten heißt jetzt **„Layout bearbeiten“** (vorher „Verschieben & Größe“).

**Vorgaben** sind benannte Wertesätze, die per Klick viele Einstellungen passend zueinander setzen. Sie sind für Casuals der wichtigste Hebel.

### 2.4 Bedienelemente

- **Regler** (ersetzt alle Stepper): Schieberegler, Zahlenfeld für die exakte Eingabe und ↺ für den Standardwert. Mausrad über dem Regler: 1 Schritt, mit Umschalt 10 Schritte. Optional `softMin`/`softMax` wie bei ElvUI (Regler-Bereich kleiner als der per Eingabe erlaubte).
- **Live:** Wo technisch möglich, wird beim Ziehen sofort angewendet (gedrosselt, z. B. alle 0,05 s). Möglichst viele der 58 Reload-Einstellungen auf Live umbauen.
- **Reload-Balken:** Was übrig bleibt, bekommt keinen grauen Hinweis am Label mehr. Stattdessen sammelt ein Balken unten „N Änderungen brauchen Neuladen · [Jetzt neu laden]“.
- **Hauptschalter** („Aktiv“) steht oben auf jeder Seite. Ist er aus, ist der Rest der Seite ausgegraut.
- **Auswahl** (Dropdown), **Farbe**, **Textfeld**, **Knopf** als weitere Bausteine.
- Jede Einstellung hat einen Tooltip mit einem Satz Erklärung.

### 2.5 Stufenlose Skalierung

- Global: **UI-Größe 50–150 %** als Regler unter Layout.
- Pro Element ein Regler **„Größe“ 40–250 %** in 1-%-Schritten auf der jeweiligen Seite. Er nutzt dasselbe `db.scale` wie der Verschiebemodus.
- Verschiebemodus (`Core.lua`): Ein Klick auf eine Schablone öffnet eine kleine Leiste mit Größenregler und X/Y-Feldern. Mausrad dort in 1 %, mit Umschalt in 5 % (heute 5 % fest). Grenzen 0,4–2,5 bleiben.

### 2.6 Suche

- Wird beim Bauen aus der Beschreibungstabelle erzeugt und durchsucht Name und Tooltip.
- Ergebnisse als Liste mit Pfad („Einheiten › Ziel › Schriftgröße“).
- Ein Klick springt hin und hebt die Zeile kurz hervor.
- Die Suche findet immer alles. Ein Treffer, der nur im Erweitert-Modus existiert, schaltet dorthin um.

### 2.7 Profile

- Profile anlegen, kopieren, löschen, pro Charakter zuweisen.
- Export/Import als Text (serialisiert + kodiert, zum Weitergeben an andere Spieler).
- Zurücksetzen pro Bereich.

---

## 3. Technik

### 3.1 Beschreibungstabelle statt handgebauter Seiten

Jede Einstellung wird eine Zeile, zum Beispiel:

```lua
{ typ = "regler", name = "Schriftgröße", tip = "Größe der Schrift auf Spieler- und Zielfenster.",
  pfad = "unitFrames.look.fontSize", min = 9, max = 18, schritt = 1,
  live = function(v) ns.UnitFrames:ApplyLook() end, einfach = true }
```

- `pfad` zeigt auf **bestehende** `ns.db`-Felder. Keine Migration der SavedVariables nötig, Bens Einstellungen bleiben erhalten.
- Für Sonderfälle gibt es eigene `get`/`set`-Funktionen statt `pfad` (heute z. B. `G:SetShowSolo`, `ns.Loot:SetAutoLoot`).
- `reload = true` markiert Einstellungen, die den Reload-Balken auslösen.
- Ein einziger Baumeister zeichnet aus der Tabelle die Seiten für beide Ansichten. Suche, Zurücksetzen, Profile und Reload-Balken funktionieren damit automatisch für jede Einstellung.
- Sonderseiten, die keine einfachen Zeilen sind (Vorratsleiste-Raster, Klickzauber-Tabelle, Aura-Wächter-Liste, Tasten belegen), bleiben als eigene `baue = function(p)`-Bausteine erhalten und werden nur in das neue Gerüst gehängt.

### 3.2 Fenster

- Etwa 900 × 620, feste Höhe, Inhalt scrollt. Auf 16:9 und Breitbild nutzbar (Clamp, ggf. eigener Skalierungsfaktor für das Fenster).
- Look bleibt Mondhain: dunkler Grund, Holzrahmen (`ns.WoodFrame`), Orange-Akzent (`1, 0.49, 0.04`).
- **Kein AceConfig/AceGUI** (sieht nach Standard aus). Eigener, schlanker Renderer.
- Aufruf bleibt gleich: `/mh`, Menüknopf, `ns.ToggleOptions()`, `ns.OpenOptions(key)`.

### 3.3 Was angepasst werden muss

- `ns.OpenOptions(key)`: neue Schlüssel. Alte Schlüssel über eine Zuordnungstabelle weiter annehmen.
- `Core.lua` `MOVER_PAGES` / `moverPage()` (≈ Z. 332): Rechtsklick auf eine Schablone öffnet die passende neue Seite.
- Den Doppelschlüssel `quests` auflösen (z. B. `questtracker` und `questauto`).
- Prüfen, ob die Skin-Addons (`Mondhain_Paladin`, `_Krieger`, `_Schamane`, `_Priester`, `_Schurke`, `_Hexenmeister`) eigene Optionsseiten oder Paletten in `Options.lua` registrieren (Palette und Wappen nutzen `MenuUtil.CreateContextMenu`), und sie in den Bereich **Skin** einhängen.
- Versionstext oben rechts bleibt (`ns.VersionText()`).

---

## 4. Ausbaustufen

**Stufe 1: Fundament**
- Beschreibungstabelle und Renderer
- Neues Fenster mit Baum und Scrollen
- Bausteine Regler, Haken, Auswahl, Knopf, Farbe, Textfeld
- Umschalter Einfach/Erweitert
- Reload-Balken
- Doppelschlüssel `quests` beheben

**Stufe 2: Umzug**
- Alle Bereiche in die 7 Kategorien überführen
- Stepper durch Regler ersetzen
- Hauptschalter nach oben
- Neutrale Namen
- So viele Reload-Einstellungen wie möglich auf Live umbauen
- Einfach-Kacheln mit `einfach = true` befüllen
- `MOVER_PAGES` anpassen

**Stufe 3: Komfort**
- Suche
- Größenregler pro Element und im Verschiebemodus (1 %)
- Globale UI-Größe
- Vorgaben (Kompakt/Normal/Groß/Streamer 16:9)
- Profile mit Export/Import und Zurücksetzen pro Bereich

## 5. Fertig ist es, wenn …

- jede bisherige Einstellung im neuen Menü existiert, also nichts verloren gegangen ist (Abgleich gegen die alte `AREAS`-Tabelle),
- jeder Zahlenwert ein Regler mit Zahlenfeld ist,
- keine Seite über den Bildschirm hinausläuft,
- Bens bestehende Einstellungen nach dem Update unverändert greifen,
- die Suche jede Einstellung findet,
- der Einfach-Modus ohne Fachbegriffe auskommt.
