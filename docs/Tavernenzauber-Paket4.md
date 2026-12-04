# Tavernenzauber – Paket 4: Seltene Bosse aus Instanzen

Für Claude Code. Erst nach Paket 3 + Nachtrag umsetzen. Release nur mit „Freigabe“.

## 1. Einladung
- Spiel in einer Instanz **nur öffnen** (nicht spielen) → Einladung des Bosses dieser Instanz.
  Siegel-Animation + Meldung: „Imperator Thaurissan hat von dir gehört. Er erwartet dich im nächsten Flug.“
- `db.rareInvites[key] = Zeitpunkt`. Gültig 7 Tage, mehrere gleichzeitig möglich,
  max. 1 neue Einladung pro Boss und Tag (Reset 04:00).
- Im nächsten Flug: unter „Herausfordern“ erscheint der Boss als Auswahl (Porträt mit Goldrahmen).
  Nach dem Spiel (Sieg oder Niederlage) ist die Einladung verbraucht.
- Erkennung: `IsInInstance()` + `GetInstanceInfo()` (instanceID), Fallback über den Namen.
  Befehl `/tavernenzauber ort` gibt Name + ID aus, damit Ben falsche IDs melden kann.

## 2. Bosse (NPC-IDs prüfen)
| Instanz | Boss | NPC | Regelset | Feld | Deck-Thema |
|---|---|---:|---|---|---|
| Todesminen | Edwin VanCleef | 639 | Verdeckt | 3×3 | Mechanik + Wildtiere |
| Burg Schattenfang | Erzmagier Arugal | 4275 | Kette | 3×3 | Untote + Wildtiere |
| Gnomeregan | Robogenieur Thermaplugg | 7800 | Gleich | 3×3 | Mechanik |
| Scharlachrotes Kloster | Hochinquisitorin Weißsträhne | 3977 | Offen | 3×3 | Untote |
| Uldaman | Archaedas | 2748 | Sturz | 3×3 | Elementare + Mechanik |
| Zul'Farrak | Häuptling Ukorz Sandskalp | 7267 | Kette + Offen | 3×3 | Wildtiere + Dämonen/Götzen |
| Maraudon | Prinzessin Theradras | 12201 | Gleich + Offen | 3×3 | Elementare |
| Versunkener Tempel | Eranikus' Schemen | 5709 | Verdeckt + Kette | 3×3 | Drachkin |
| Düsterbruch | König Gordok | 11501 | Sturz + Offen | 3×3 | Dämonen/Götzen |
| Schwarzfelstiefen | Imperator Dagran Thaurissan | 9019 | Sturz + Verdeckt | **4×4** | Elementare + Drachkin |
| Stratholme | Baron Totenschwur | 10440 | Kette + Gleich | **4×4** | Untote |
| Scholomance | Dunkelmeister Gandling | 1853 | Verdeckt + Kette | **4×4** | Untote |
| Schwarzfelsspitze | General Drakkisath | 10363 | Sturz + Gleich | **4×4** | Drachkin |
| Ahn'Qiraj | Prophet Skeram | 15263 | Kette + Verdeckt | **4×4** | Ahn'Qiraj |

- KI immer höchste Stufe, 15er-Deck mit mehr blau/lila, keine Anpassung an die Spielerstärke.
- Legendäre in der Bosshand: 6 % (statt 3 %).

## 3. 4×4-Feld
- 16 Felder, jede Seite **8 Karten**. Neuer **8. Deckplatz**, der nur bei 4×4 mitkommt.
- Fenster wird für 4×4 automatisch größer (ca. 1150 × 780), Felder bleiben 140 px.
  Danach zurück auf die normale Größe. Strg + Mausrad skaliert weiterhin.
- 2–3 Elementfelder statt 1–2. C'Thun-Beschwörung funktioniert gleich.

## 4. Belohnung
- Sieg: Kartenwahl aus dem Bossdeck (zählt nicht zum Tagesdeckel) + 50 Splitter.
- Erster Sieg gegen jeden Boss: seine **Signaturkarte** (lila Holo, nur so erhältlich,
  Figur = der Boss). Werte im Lila-Budget. **Vorschlag für Werte und evtl. Mini-Fähigkeit
  als Liste vorlegen – Ben entscheidet vor dem Einbau.**

## 5. Gästebuch
- Neuer Reiter in der Sammlung: alle Bosse als Porträts.
  Unbekannt = Schatten · eingeladen = Siegel · besiegt = farbig + Signaturkarte.

## 6. Auftritt
- Eigene Animation: Porträt fährt größer ein, goldener Schimmer, eigener Ton.
