# Grabräuber von Ahn'Qiraj – neues Rätselspiel

Für Claude Code. Neue Datei `Greifzeit_Raetsel/Grabraeuber.lua` (in die .toc), nutzt `Kit.lua`,
6. Reiter „Grab“ in `Switcher.lua`. Release nur mit „Freigabe“.

## Idee
Isometrisches Labyrinth in Zügen. Jeder Schritt des Spielers = ein Zug, danach bewegen sich
alle Gegner und Fallen einmal. Kein Zeitdruck: nichts passiert, solange man nicht zieht.
Ziel: Schatz holen und zum Ausgang.

## Steuerung (nur Maus)
- Klick auf Nachbarfeld = 1 Schritt. Klick auf ein entferntes freies Feld = kürzester Weg wird
  angezeigt, Laufen Schritt für Schritt (stoppt, sobald ein Gegner in Sicht kommt).
- „Zurück“ (beliebig oft, auch Rechtsklick) und „Neu starten“. Bestraft wird nichts.
- Mausrad: Zoom, Rechtsklick-Ziehen: Ansicht verschieben (bei 12×12).

## Darstellung
- Raster 8×8 bis 12×12, isometrisch. Kacheln 128×64 (Raute), Blöcke 128×128
  (Bilder in `Media/Grabraeuber/`, Vorschau `docs/Grabraeuber-Vorschau.png`).
- Zeichenreihenfolge nach (Zeile + Spalte), Figuren auf ihrem Feld mit DrawLayer/Sublevel.
- **Vordere Wände halb durchsichtig**, sobald Spieler oder Gegner dahinter steht (sonst verdeckt).
- Gegner-Laufwege als dünne Pfeile auf dem Boden anzeigen (Schalter „Laufwege“, Standard an).
- Bewegung der Figuren als kurze Gleit-Animation (0,15 s), nicht springen.

## Elemente
| Typ | Verhalten |
|---|---|
| Skarabäus | läuft feste Strecke hin und her, meidet Fackeln |
| Mumie | folgt dem Spieler 1 Feld/Zug, sobald Sichtlinie besteht (gerade Linie, keine Wand) |
| Anubisath-Wächter | nur gerade, 2 Felder/Zug, dreht an Wänden um |
| Sandwurm | markiert 1 Zug vorher ein Feld (Sandwirbel), taucht dort auf |
| Speerfalle | an/aus im Takt (z. B. 2 Züge aus, 1 an) |
| Treibsand | wer draufläuft, rutscht 1 Feld in Laufrichtung weiter |
| Steinblock | schiebbar (Sokoban), blockiert Gegner |
| Druckplatte | öffnet Tür, solange etwas darauf steht (Spieler, Block, Mumie) |
| Fackel | Skarabäen betreten die 4 Nachbarfelder nicht |
| Säule | blockiert Sichtlinie |
| Münze / Truhe / Ausgang | Münze optional, Truhe Pflicht, dann Ausgang |
Gegner berührt Spieler → Level verloren, aber direkt „Zurück“ möglich.

## Inhalt
- 3 Kapitel à 10 Level: **Ruinen**, **Tempel**, **C'Thuns Kammer**. Level 10 jedes Kapitels ist
  ein Bosslevel; Kammer: Das Auge von C'Thun schaut reihum über eine Zeile/Spalte (vorher
  angezeigt) – wer im Blick steht, verliert. Säulen geben Deckung.
- Level als Lua-Tabellen (ASCII-Raster + Gegnerliste), leicht erweiterbar. Erst 3 Level je
  Kapitel bauen, Rest nach Bens Rückmeldung.
- **Tägliches Grab:** generiertes Level aus `Kit.daySeed`, für alle gleich; Rangliste der Zugzahl
  über die Gruppe (Addon-Nachricht wie in den anderen Rätseln).
- 3 Sterne je Level: Ausgang · alle Münzen · höchstens X Züge.

## Belohnung / Tavernenzauber
- Je Stern 50 Splitter (nur erstes Erreichen), Tägliches Grab 200.
- Kapitel abgeschlossen: eine Ahn'Qiraj-Karte als Holo (zufällig aus den noch fehlenden).

## Grafik
- Von Claude fertig: Boden (2 Varianten), Wand, Steinblock, Säule, Treibsand, Druckplatte,
  Speerfalle an/aus, Ausgang.
- Kommt von Ben (Gemini): Schatzjäger, Mumie, Skarabäus, Anubisath-Wächter, Sandwurm, Truhe,
  Münze, Fackel, Auge von C'Thun – bis dahin Platzhalter (farbige Kreise mit Buchstaben).

## Prüfliste
- [ ] Züge, Zurück, Neustart, Wegfindung mit Stopp bei Sichtkontakt.
- [ ] Alle Elemente einzeln, Kombination Block + Druckplatte + Tür.
- [ ] Verdeckung: vordere Wände durchsichtig.
- [ ] 3 Level je Kapitel lösbar (Löser-Testbefehl `/grab loese` per Breitensuche).
- [ ] Tägliches Grab für alle gleich; Splitter/Karten kommen im Tavernenzauber an.
