# Tavernenzauber 2.0 – Spezifikation

Addon: `Greifzeit_Raetsel`, Datei `Duell.lua` (heute 835 Zeilen). Kartenspiel im Stil
Triple Triad: 3×3-Feld, je 5 Handkarten, Werte an den 4 Kanten, höherer Wert dreht
die Nachbarkarte. Gegner = Wirt (NPC-Ziel oder berühmter Wirt).

**Problem heute:** zu einfach. Steve hatte nach einem Abend fast alle Karten
(Neustart bis zur guten Hand, Siegprämie zu leicht, zu wenig Karten, kein Pfiff).

## Ist-Stand Duell.lua

- `CARDS`: `{name, icon, top, right, bottom, left}`, 30 Karten, Stufen 1–5 (je 6).
- db-Felder: `duellDeck, duellHand, duellWins, duellLosses, duellSkill, duellHolo,
  duellRulesSeen, duellSound, duellPoint`.
- Funktionen: `cardFrame, paint(f,id,owner,hidden,holo), setHolo, aiMove` (nach Skill),
  `captures, doMove, finish, newGame, place, refresh, buildColl/paintColl,
  buildRules/mod_toggleRules, setFaces, snd`.
- Kartenoptik: Rahmen in Stufenfarbe, goldene Innenkante, Werte an den Kanten,
  Besitzerstreifen; Holo = Schimmerband + Regenbogen. Handkarten 62 px, Abstand 64.
- Wirtshand wird an die Spielerstärke angepasst, Köderkarte aus der nächsten Stufe.
- Gemeinsames UI: `Kit.lua` (`GreifzeitRaetselKit`: window, button, text, edge, sound,
  rng, daySeed, db). Reiter-Leiste: `Switcher.lua`.
- Greifzeit-API: `GreifzeitAPI.IsFlying()`, `.OnTakeOff(fn)`, `.OnLand(fn)`, `.MenuItems`.

## 1. Karten verdienen

- Nach einem Sieg: **1 aus 3 verdeckten Karten** aus der Wirtshand ziehen (Karten
  werden umgedreht gezeigt, Spieler klickt eine).
- **Max. 3 neue Karten pro Tag** (Tag = `Kit.daySeed`). Danach gibt es nur Splitter.
- **Doppelte → 4 Splitter.** 10 Splitter = Karte aufwerten (auch zu Holo).
- Rangaufstieg (Skill) erst nach **5 Siegen** statt 3.

## 2. Neustart-Grenzen

- Belohnungen **nur im Flug** (`GreifzeitAPI.IsFlying()`). Am Boden = Übungsmodus
  (deutlich anzeigen, keine Karten/Splitter, Statistik getrennt oder gar nicht).
- Flug **> 2 Min.**: max. **2 Neustarts**, kürzer: **1**. Flugdauer aus Greifzeit
  (OnTakeOff-Zeitpunkt + geschätzte Dauer, sonst nach 2 Min. Flugzeit freischalten).
- Laufendes Spiel abbrechen = **Niederlage**.
- Nach Sieg/Niederlage kommt **automatisch ein neuer Gegner** (kein Neuwürfeln der Hand).

## 3. Gegner

- Mehrere Wirte mit Themendecks, je **15 Karten**, ziehen zufällig 5:
  - Farley (Wildtiere), Gryshka (Orcs/Kriegsbestien), Gnomen-Ingenieur (Mechanik),
    Kultist (Untote).
- Der Wirt richtet sich nach der **überflogenen Zone** (z. B. Un'Goro → Saurier).
  Zone über `C_Map.GetBestMapForUnit("player")`, Tabelle Zone → Wirt, Rest zufällig.
- Jeder Wirt hat eine **Hausregel** (siehe 5), wird beim Start angesagt.

## 4. Kartenbestand und Reset

- **60 normale Karten** in 6 Familien: Wildtiere, Drachkin, Untote, Elementare,
  Dämonen/Götzen, Mechanik – je 10, verteilt auf die Seltenheiten.
- **8 Legendäre** (4 Paare, siehe 7).
- 5 Seltenheiten: grau / grün / blau / lila / orange.
- Wertebudget (Summe der 4 Kanten): grau 8–12, grün 12–16, blau 16–20,
  lila 20–24, legendär 25–28. Keine Kante > 9 (A = 10 nur bei Legendären).
- Neues Kartenfeld: `{name, icon, top, right, bottom, left, rarity, family, element}`.
- **Kompletter Reset** mit dem Patch: Alle starten mit **10 Starterkarten**
  (grau/grün, gemischte Familien). Wer vorher Karten hatte (`duellDeck` nicht leer),
  bekommt eine **Veteranen-Holo-Karte**. Migration einmalig über Flag `duell2`.
  Alte Felder `duellDeck/duellHand/duellHolo` danach entfernen.

## 5. Mehr Pfiff – Regeln

- **Hausregeln** (eine pro Wirt):
  - *Gleich*: Zwei Kanten gleich groß wie die Nachbarn → beide drehen.
  - *Kette*: Gedrehte Karten drehen ihrerseits Nachbarn (Combo).
  - *Offen/Verdeckt*: Wirtshand sichtbar bzw. verdeckt.
  - *Sturz*: Gleiche Werte drehen auch.
- **Elementfelder**: 1–2 Felder pro Spiel mit Feuer/Frost/Natur (Symbol im Feld).
  Karte mit passendem Element +1 auf alle Kanten, andere −1.
- **Bossmodus (Endgame, optional später)**: 4×4-Feld, je 8 Karten, Boss spielt
  Legendäre. Sieg = +10 Splitter.

## 6. Legendäre

- Nie als Beute, nie in normalen Wirtshänden (nur der 4×4-Boss).
- Freischalten mit **40 Splittern** je Karte (in der Sammlung).

## 7. Paare (wirken, wenn beide Karten besessen UND beide auf dem Feld sind)

**Legendäre Paare** – +1 alle Kanten, plus:
- Onyxia + Nefarian: schwächste angrenzende Gegnerkarte dreht.
- Ragnaros + Majordomus Exekutus: Beim Legen −1 auf alle Nachbarn.
- Hakkar + Jin'do: Gedrehte Karten bekommen −1.
- König Mosh + Tyrannischer Teufelssaurier: drehen auch diagonal.

**Blau „Rudel/Sippe“**: Gleiche Familie angrenzend → +1 auf der berührenden Kante.

**Lila-Duos**:
- Schattenpirscher + Schreckenswolf: +1 alle Kanten.
- Sturmkrähe + Donnerechse: zufällige angrenzende Gegnerkarte −1.
- Grimmtotem-Schamane + Erdelementar: können nicht zurückgedreht werden, solange
  sie nebeneinander liegen.

In der Sammlung: **Kettensymbol** an gepaarten Karten, Tooltip nennt Partner + Effekt.
Effekte beim Auslösen kurz anzeigen (Schriftzug über dem Feld + Sound).

## 8. Grafik

- Kartenrahmen je Seltenheit: `Rahmen_<grau|gruen|blau|lila|orange>.tga` (256×256, Mitte
  transparent). Werte-Medaillons sitzen bei 14 % vom Rand (oben/rechts/unten/links),
  Ecke links oben = Familie, rechts oben = Element, untere Ecken = Seltenheitssteine.
  Die Zahlen setzt der Code mittig auf die Medaillons.
- **Holo = animiertes Bild:** Statt des Icons zeigt die Holo-Karte die Kreatur als
  **3D-Modell** (`PlayerModel`/`ModelScene` im Bildfenster, `SetDisplayInfo(displayID)`,
  Stand-Animation, langsames Drehen). Die Figur lebt: alle 8–12 s eine zufällige
  Zusatzanimation (Brüllen/Emote, per `SetAnimation`), beim Legen eine Angriffsanimation,
  beim Umdrehen durch den Gegner eine Treffer-Animation. Animations-IDs je Modell im
  Spiel prüfen; fehlt eine, bleibt die Stand-Animation. Jede Karte bekommt dafür ein Feld `display`
  (DisplayID); ohne passendes Modell bleibt das Icon.
- Darüber: `Holo_Folie.tga` (kachelbar, Blend ADD, per `SetTexCoord` seitlich
  durchlaufen lassen), Glanzband (vorhanden) und `Holo_Funkeln.tga`
  (Flipbook 4×4 à 64 px, dezent: höchstens 1 kleines Funkeln alle paar Sekunden).

## Umfang

**Erstes Paket:** Punkte 1–4, Hausregeln, Elementfelder, Paare.
**Später:** weitere Fähigkeiten über die Paare hinaus, 4×4-Bossmodus.

## Umsetzungshinweise

- Werte-Modifikatoren (Element, Paar, Rudel) zentral in einer Funktion
  `effValue(cell, side)` berechnen; `captures` nutzt nur diese.
- KI (`aiMove`) muss Hausregel, Elemente und Paare kennen, sonst wird sie zu schwach.
- Regelfenster (`buildRules`) um Hausregeln, Elemente, Splitter, Paare erweitern;
  `duellRulesSeen` zurücksetzen, damit es nach dem Update einmal aufgeht.
- Tageszähler für neue Karten + Neustartzähler pro Flug in der db.
- Fenstergröße/-position (`duellPoint`) beibehalten.
- Syntax prüfen mit `luac -p`. Kein Release ohne Ben's „Freigabe“.

## Prüfliste

- [ ] Alter Spielstand → Reset + Veteranen-Holo, nur einmal.
- [ ] Am Boden: Übungsmodus, keine Beute.
- [ ] Flug < 2 Min: 1 Neustart, > 2 Min: 2; Abbruch = Niederlage.
- [ ] Sieg → 1 aus 3 verdeckt; 4. Karte am Tag → Splitter; Doppelte → 4 Splitter.
- [ ] 10 Splitter aufwerten, 40 Splitter Legendär.
- [ ] Wirt passend zur Zone, Hausregel angesagt und korrekt.
- [ ] Elementfelder ±1 sichtbar und korrekt.
- [ ] Jedes Paar einzeln auslösen; Kettensymbol + Tooltip in der Sammlung.
- [ ] KI spielt sinnvoll mit allen Regeln.
- [ ] Skill steigt erst nach 5 Siegen.

## Grafikdateien

Alle fertig (TGA, Zweierpotenzen), liegen bereits in
`Greifzeit_Raetsel/Media/Tavernenzauber/`. Pfad im Code:
`Interface\AddOns\Greifzeit_Raetsel\Media\Tavernenzauber\<Name>`.

- `Rahmen_grau|gruen|blau|lila|orange` 256² · `Holo_Folie` 256² · `Holo_Funkeln` 256² (4×4)
- `Tisch` 1024² (Beschlagrahmen = Spielfläche) · `Feld_Zelle`, `Feld_Feuer|Frost|Natur` 128²
- `Rueckseite` 256² · `Banner_Sieg|Niederlage` 512×256 · `Siegel_Veteran` 128²
- `Schild_Gleich|Kette|Offen|Sturz` 128² (Hausregeln) · `Portraitrahmen` 256² (Ring + Namensschild)
- Symbole 64²: `Fam_Wildtiere|Drachkin|Untote|Elementare|Daemonen|Mechanik`,
  `El_Feuer|Frost|Natur`, `Sym_Kette|Splitter|Schloss`
