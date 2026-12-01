# Mondhain-Paket v1.31

Mondhain 0.55.0 · Multibox 0.6.0 · Gewand Schurke 0.4.0
(unverändert: How to Quest 0.7.0 · Greifzeit 1.20.0 · übrige Gewänder)

**Wichtig:** Eine neue Datei ist dazugekommen (Kürschner-Tagebuch). Bitte das Spiel einmal komplett neu starten, `/reload` reicht nicht.

## Neu: Quests nach Zone teilen
- **Questliste:** Mit Rechtsklick auf eine Gebietsüberschrift (z. B. „Die Todesminen“) teilst du alle Quests mit der Gruppe. Im Rechtsklickmenü jeder Quest steht dafür „Alle aus <Zone> teilen“.
- **Fernsteuerung:** Neben „Quests dieser Zone teilen“ sitzt ein ▾. Darüber wählst du eine Zone oder Instanz aus dem Questlog. Zu jeder steht da, wie viele Quests dem Mitläufer fehlen.
- **Tempo:** Nach jeder Quest wird gewartet, bis alle geantwortet haben, höchstens 10 Sekunden. Erst dann kommt die nächste.

## Neu: Kürschner-Tagebuch
- Steht im Berufefenster (K) unter dem Kürschnerei-Balken.
- Zeigt, wie viele Tiere du gehäutet hast, insgesamt und heute, dazu die drei häufigsten Ausbeuten.
- Fährst du mit der Maus darüber, siehst du die ganze Ausbeute und die Tiere, die du am häufigsten gehäutet hast. Gezählt wird für jeden Charakter einzeln.

## Neu: Artefaktwaffen für den Schurken
- **Meucheln:** Giftdolche
- **Kampf:** Säbel und Pistole
- **Täuschung:** Schattenklingen
- Beim Stufenaufstieg erscheint das Paar, an der Spitze des EP-Bands wandert eine einzelne Klinge mit.

## Gruppenfenster
- **HoTs** erscheinen als farbige Kästchen wie bei ElvUI. Das funktioniert jetzt auch, wenn der AuraContainer fehlt.
- **Mal der Wildnis:** Das Kästchen erscheint nur, wenn das Mal fehlt. Gift der Wildnis zählt mit.
- **Dornen:** Das Kästchen ist entfernt.
- **Schwächungen** (Gift, Benommen …) stehen rechts neben dem Rahmen.
- **Schutz-Cooldowns** stehen links daneben, mit goldenem Rand. Dazu gehören Baumrinde, Gottesschild, Segen des Schutzes, Schildwall, Eisblock und weitere.
- **Bannbare Schwächungen** werden nur noch dezent markiert. Der Rand bleibt, der Schleier ist schwach.
- **Kleinere Schrift.** Der Name rückt neben das Kästchen oben links.
- **Lagerfeuer-„Bonus EP“** wird nicht mehr als Schwächung angezeigt.
- **Neue Befehle:**
  - `/mh auren` zeigt den Zustand der Anzeigen.
  - `/mh auren ziel` listet die Stärkungen deines Ziels mit Zauber-ID.

## Multibox
- **Taste 2 im Kampf** folgt wieder zuverlässig.
  - Vorher blieb sie im Kampf als „Folgen beenden“ oder „Reittier“ stehen, wenn das beim Kampfbeginn gerade galt.
  - Jetzt gilt im Kampf immer: 1 beendet das Folgen und greift an, 2 folgt.
