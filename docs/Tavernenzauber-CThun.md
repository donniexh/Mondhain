# Tavernenzauber – C'Thun und erweiterte Hand (Paket 2)

Für Claude Code. Baut auf v1.56 auf. Release nur mit Bens „Freigabe“.

## 1. Die 9 Karten ohne Figur werden Ahn'Qiraj

Die 9 Karten ohne Figur (Krabbe, Seuchenratte, Funke, Sturmkrähe, Holzgötze, Blutgötze,
Schattenpirscher, Flugmaschine, Greifenveteran) werden ersetzt – gleiche Kartennummern,
neue Familie **Ahn'Qiraj** (Symbol `Fam_Qiraji.tga`). Drachenei und Goblinbombe bleiben.

| Nr. | Karte | Seltenheit | O/R/U/L | NPC-ID |
|---:|---|---|---|---:|
| 1 | Prophet Skeram | grün | 4/3/5/2 | 15263 |
| 23 | Schlachtwache Sartura | grün | 5/4/2/4 | 15516 |
| 31 | Fankriss der Unnachgiebige | blau | 6/3/5/4 | 15510 |
| 40 | Viscidus | blau | 3/6/4/6 | 15299 |
| 43 | Prinzessin Huhuran | blau | 5/5/3/5 | 15509 |
| 46 | Ouro | lila | 7/4/7/3 | 15517 |
| 49 | Imperator Vek'lor | lila | 6/7/2/7 | 15276 |
| 60 | Imperator Vek'nilash | lila | 7/2/7/6 | 15275 |
| 69 | Auge von C'Thun | lila | 6/6/6/5 | 15589 |

Die Familienzähler (je 10) verschieben sich dadurch – ist so gewollt.
**Lila-Duo:** Vek'lor + Vek'nilash = Zwillingsimperatoren: +1 alle Kanten, und wird einer
umgedreht, dreht der andere (falls benachbart) mit zurück.

## 2. C'Thun – die uralte Karte

- Neue Karte Nr. 70, **A/A/A/A**, NPC-ID 15727, eigene Seltenheit **uralt**
  (Rahmen `Rahmen_uralt.tga`: schwarz-violett, rote Medaillons, Goldranken).
- **Freischaltung:** Wer alle 9 Ahn'Qiraj-Karten besitzt, bekommt C'Thun
  (Meldung: „Das Flüstern beginnt …“). Nie Beute, nie in Wirtshänden.
- **Beschwörung statt Legen:** C'Thun kann nicht normal gelegt werden. Voraussetzung:
  **3 eigene Ahn'Qiraj-Karten auf dem Feld** (in deiner Farbe). Ablauf: C'Thun anklicken →
  die 3 Karten leuchten → auf eine davon klicken. Alle 3 verschwinden, C'Thun erscheint auf
  dem angeklickten Feld, die 2 anderen Felder sind wieder frei. Zählt als Zug, einmal pro Spiel.
- Beim Erscheinen normaler Vergleich mit den Nachbarn (A schlägt alles unter A).
- Effekt: Bildschirm kurz dunkel, rotes Auge, tiefer Ton; Figur = 3D-Modell, langsam pulsierend.
- C'Thun im Deck zählt als 1 der Handkarten.

## 3. Erweiterte Hand: 7 statt 5

- Deck und Hand: **7 Karten** (Spieler und Wirt). Wirtsdecks bleiben 15, ziehen 7.
- Spielfeld bleibt 3×3. Gelegt wird abwechselnd, bis das Feld voll ist oder keiner mehr
  Karten hat. Durch C'Thun werden 2 Felder frei – dafür braucht es die größere Hand.
- Wertung wie bisher: eigene Karten auf dem Feld + übrige Handkarten.
- Sammlung/Deckbau: 7 Plätze statt 5.

### Einpassen ins Fenster

- Hand als **Fächer**: Karten überlappen (sichtbarer Streifen ca. 38 px statt 64), die Karte
  unter der Maus und die gewählte heben sich 14 px und liegen oben (FrameLevel).
- Gegnerhand genauso, verdeckt (Rückseite `Rueckseite.tga`).
- Fenster bei Bedarf auf ca. 640 × 480 vergrößern; Größe/Position (`duellPoint`) bleibt.

## 4. KI

- Wirt spielt mit 7 Karten. C'Thun und Beschwörung nur für den Spieler (Boss später).
- KI soll eigene Karten neben 3 Ahn'Qiraj-Karten des Spielers bevorzugt umdrehen
  (Beschwörung verhindern).

## Prüfliste

- [ ] 9 Karten ersetzt, alte Besitzstände dieser Nummern bleiben gültig (gleiche Nummer).
- [ ] Alle 9 Ahn'Qiraj besessen → C'Thun kommt einmalig.
- [ ] Beschwörung nur mit 3 eigenen Ahn'Qiraj auf dem Feld; 2 Felder frei; einmal pro Spiel.
- [ ] Hand 7, Fächer lesbar, Auswahl klappt, Gegnerhand verdeckt.
- [ ] Zwillingsimperatoren-Effekt.
- [ ] CHANGELOG „Nächster Patch“.
