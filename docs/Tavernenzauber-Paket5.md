# Tavernenzauber – Paket 5: Wirtschaft, Deck, Skillbaum

Für Claude Code. Nach Paket 3 (+ Nachtrag) und Paket 4. Release nur mit „Freigabe“.
**Ersetzt** in Paket 3 die Splitter-/Händler-Tabelle und im Nachtrag Abschnitt C.

## 1. Splitter (alles ×10)
| Einnahme | Splitter |
|---|---:|
| Sieg | 100 |
| Unentschieden | 50 |
| Niederlage | 20 |
| Doppelte: grau / grün / blau / lila / legendär | 50 / 100 / 200 / 500 / 2000 |
| Seltener Boss besiegt (Paket 4) | 500 |
| Wilde Regeln, Bonus pro Sieg | 20 |

| Ausgabe | Splitter |
|---|---:|
| Karte ansehen: grau / grün / blau / lila / legendär | 50 / 100 / 200 / 400 / 1000 |
| Holo-Aufwertung | 500 |
| **Kleiner Booster** – 3 Karten, je Karte: grau 55 % · grün 30 % · blau 11 % · lila 3,9 % · legendär 0,1 % | 1000 |
| **Großer Booster** – 1 Legendäre mit 99 % (sonst lila Holo) + 4 Karten ab blau | 20 000 |
| Umskillen (alle Punkte zurück) | 2000 |

- Bestehende Splitter-Stände einmalig ×10 umrechnen.
- Doppelte aus Boostern → sofort Splitter (mit Animation).

## 2. Legendäre – kein Direktkauf mehr
Legendäre (alle 8, auch Onyxia/Ragnaros/König Mosh) gibt es nur zufällig:
- normaler Wirt im Flug: 3 % pro Spiel (+ Glück-Ast bis 5 %), max. 1 pro Hand, Ansage beim Start,
  Gewinn zusätzlich zur Beute, auch über dem Tagesdeckel;
- seltener Boss: 6 %;
- kleiner Booster 0,1 % je Karte; großer Booster 99 %.
- Bereits besessen → 2000 Splitter. C'Thun nie zufällig.

## 3. Deck statt fester Hand
- In der Sammlung ein **Deck aus 15 Karten** bauen. Pro Spiel werden **7 zufällig gezogen**
  (4×4: 8). Kein fester Starthand-Aufbau mehr.
- Grenzen: max. 2 Legendäre, max. 1 uralte Karte (C'Thun).
- Wer weniger als 15 Karten besitzt: Deck = alle Karten (mind. 10). Starterdeck bleibt 10
  (grau/grün); ab 15 Karten Besitz wird das Deck auf 15 festgelegt.
- Deckbau-Ansicht: Zähler „15/15 · Legendär 1/2 · Uralt 0/1“, ungültige Decks lassen sich
  nicht speichern (Hinweis, kein grauer Knopf).

## 4. XP und Skillbaum
**XP:** Sieg 100 · Unentschieden 50 · Niederlage 30 · Kette ab 3 Karten +20 · alle Feldkarten
eigene +50 · seltener Boss besiegt +300. Nur im Flug mit Beute (am Boden 0).
**Stufen:** Stufe n braucht 500 + 250·(n−1) XP. Jede Stufe = 1 Skillpunkt. Max. Stufe 30.
Es gibt mehr Punkte im Baum als vergebbar (ca. 45 Ränge) → man muss sich entscheiden.

| Ast | Fähigkeit | Ränge | Wirkung je Rang |
|---|---|---:|---|
| **Glück** | Holoschimmer | 5 | +1 % Holo-Chance bei Beutekarten |
| | Legendärer Duft | 4 | +0,5 % Chance, dass der Wirt eine Legendäre dabeihat (max. 5 % gesamt) |
| | Ruf eilt voraus | 3 | seltene Bosse: Einladung hält +3 Tage, 1 zusätzliche pro Tag ab Rang 3 |
| | *Abschluss:* Goldenes Händchen | 1 | 10 % Chance, dass die gewählte Beutekarte direkt Holo ist |
| **Hand** | Neu mischen | 1 | 1× pro Spiel eine Handkarte zurück ins Deck, neu ziehen |
| | Weitsicht | 1 | 8 ziehen, 1 ablegen (4×4: 9 ziehen, 1 ablegen) |
| | Anstoß | 1 | Startspieler wählen statt Münzwurf |
| | Spürsinn | 3 | Rang 1–3: 1/2/3 Wirtskarten zu Beginn aufgedeckt (nicht bei „Verdeckt“) |
| | *Abschluss:* Lieblingskarte | 1 | 1 gewählte Deckkarte ist immer in der Starthand |
| **Händler** | Feilschen | 4 | Booster −5 % je Rang (max. −20 %) |
| | Zerleger | 4 | Doppelte +25 % Splitter je Rang |
| | Neugier | 1 | 1 Karte pro Tag gratis ansehen |
| | *Abschluss:* Stammkunde | 1 | 1× am Tag ein Gratis-Mini-Booster (1 Karte, Kleiner-Booster-Wahrscheinlichkeiten) |

- Abschluss-Fähigkeit erst, wenn im Ast mind. 8 Punkte stecken.
- Skillbaum-Fenster als eigener Reiter („Talente“) mit drei Spalten, Linien zwischen den Knoten,
  gesperrte Knoten grau, Tooltip mit Wirkung pro Rang. Animation beim Punkt setzen.
- Stufenaufstieg: Banner + Ton, „Neuer Talentpunkt!“.

## Prüfliste
- [ ] Splitter ×10 inkl. Umrechnung alter Stände; Booster-Preise; Rabatt wirkt.
- [ ] Kein Legendär-Direktkauf; Legendär-Chancen inkl. Glück-Ast; Testbefehl Booster/Legendär.
- [ ] Deck 15, Ziehen 7/8, Grenzen, kleine Sammlungen.
- [ ] XP nur im Flug; Stufenformel; Talentpunkte; Umskillen.
- [ ] Jede Fähigkeit einzeln testen (insbesondere Weitsicht + Lieblingskarte zusammen).
