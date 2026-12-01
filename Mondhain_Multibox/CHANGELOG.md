# Mondhain_Multibox

## 0.8.0 (Paket v1.38)
- Automatisches Quest-Teilen: nur noch EIN Schalter. Mit How to Quest gilt dessen Häkchen „Neue Quests automatisch teilen“ (Standard aus), /mbx teilen schaltet denselben; vorher teilte Multibox über einen eigenen, standardmäßig eingeschalteten Schalter (Ben 01.12.)

## 0.7.3 (Paket v1.35)
- Taste 2 bleibt wie gehabt (festgeschrieben): Anführer sitzt auf → Mitläufer-Taste 2 ruft das Reittier, sonst folgen; folgt er schon → Folgen beenden + Reittier (Ben 01.12.)
- Fehler behoben: Mitläufer rief das Reittier, obwohl der Anführer gar nicht saß – eine alte „sitzt auf“-Meldung blieb hängen. Der Anführer schickt seinen Reittier-Zustand jetzt regelmäßig mit; hört der Mitläufer 15 s nichts, gilt „sitzt nicht“ (Ben 01.12.)

## 0.7.2 (Paket v1.34)
- Lasche rechts an der Leiste: eingeklappt sitzt sie am Anfang (links), aufgeklappt wächst die Leiste von dort nach rechts heraus; Fernsteuerung linksbündig darunter (Ben 01.12.)

## 0.7.1 (Paket v1.33)
- Lasche sitzt jetzt innen links an der Leiste (in 0.7.0 hing sie links daneben und verschwand am Bildschirmrand); Fernsteuerung rechtsbündig darunter
- Fernsteuerung: Text passt in die Breite („Beute offen: 0 · Log 8 frei“, „Fehlende Quests hier: 0“); mit Mondhain im Tafel-Look (Ben 01.12.)

## 0.7.0 (Paket v1.32)
- Taste 2 im Kampf: beim Kampfbeginn werden nur noch die Makrotexte von 1 und 2 umgestellt, die Tastenbelegung bleibt unangetastet (in 0.6.0 war Taste 2 dadurch überschrieben) (Ben 01.12.)
- Lasche links an der Leiste: Klick klappt Leiste + Fernsteuerung nach links weg (auch im Kampf), nur die Lasche bleibt; Fernsteuerung hängt fest unter der Leiste; alles mit gedrückter rechter Maustaste verschiebbar (kurzer Rechtsklick = Einstellungen wie bisher); mit Mondhain im Gewand-Rahmen (Ben 01.12.)

## 0.6.0 (Paket v1.31)
- Taste 2 im Kampf folgt wieder zuverlässig: im Kampf lassen sich die Tasten nicht umschreiben – war beim Kampfbeginn „Folgen“ an (oder der Anführer gerade aufgesessen), blieb Taste 2 als „Folgen beenden“/„Reittier“ stehen. Jetzt wird beim Kampfbeginn fest eingestellt: 1 = Folgen beenden + Angriff + Zauberfolge, 2 = immer Folgen; nach dem Kampf wieder wie gewohnt (Ben 01.12.)
- Fernsteuerung: neben „Quests dieser Zone teilen“ ein ▾ – Zone/Instanz aus dem Questlog wählen (mit Anzahl, die dem Mitläufer fehlen); mit Mondhain wartet das Teilen nach jeder Quest, bis der Mitläufer geantwortet hat (Ben 01.12.)

## 0.5.1 (Paket v1.29)
- Fernsteuerung: „Quests dieser Zone teilen“ teilt nur Quests aus der aktuellen Zone (Questlog-Überschrift oder Ziel-/Abgabeort laut How to Quest), höchstens so viele, wie ins Log des Mitläufers passen, und bricht ab, sobald sein Questlog voll ist; Anzeige „Quests hier, die … fehlen“ mit freien Log-Plätzen; Folgen-Knopf entfernt (Ben 01.12.)
- Fernsteuerung: Abklingzeiten der Zauberfolge 1 s kürzer angezeigt (gleicht die Funk-Verzögerung aus) (Ben 01.12.)

## 0.5.0 (Paket v1.28)
- Beute offen: Leichen werden jetzt auch über sichtbare Einheiten gemerkt (Ziel, Fokus, Maus, Namensplaketten, Ziele der Gruppe), weil das Kampflog in Forever nichts liefert; Erinnerung „Da glitzert noch was für dich“ jetzt bei Anführer und Mitläufer; /mbx status zeigt eine Beute-Zeile (gemerkte Leichen, offen, ob die Prüfung geht) (Ben 01.12.)
- Taste 2 und Reittier: der Anführer meldet, wenn er aufsitzt; dann ruft Taste 2 beim Mitläufer das Reittier, sitzt er oben, folgt Taste 2 wieder (2× drücken statt 3×). In einem Druck geht es nicht: das Spiel beendet das Folgen beim Aufsitzen, und neu folgen braucht einen Tastendruck (Ben 01.12.)
- Fernsteuerung: Abstand zwischen „Quests, die … fehlen“ und der Zauberfolge; grüner Pfeil über dem Schritt, auf dem die Folge gerade steht (Ben 01.12.)

## 0.4.3 (Paket v1.27)
- Einladungen automatisch annehmen – nur von Multibox-Partnern: wer schon einmal mit Multibox in der Gruppe war, wird von selbst Partner (Meldung im Chat), dazu der eingetragene Anführer. Fremde Einladungen bleiben normal. /mbx partner zeigt die Liste, /mbx partner Name fügt hinzu/entfernt, /mbx partner aus|an schaltet es ab/an. Vorher griff die Annahme nie, weil man ohne Gruppe noch kein Mitläufer ist

## 0.4.2 (Paket v1.26)
- Anführer ist, wer die Krone hat; alle anderen sind Mitläufer. Der Haken an der Leiste schaltet nur noch die Tasten 1–4
- Mitläufer wird zuverlässig gefunden (Namensvergleich ohne Leerzeichen/Realm/Groß-klein; bei nur einem Mitspieler automatisch)
- Nur der Anführer teilt Quests automatisch – kein Ping-Pong mehr
- „Fehler (Leiste): Wrong object type“ behoben, die Zauberfolge-Zeile erscheint wieder

## 0.4.0 (Paket v1.25)
- Neue Quests automatisch teilen: Schalter /mbx teilen (Standard an). Teilt auch, wenn die Verbindung zum Mitläufer hakt; in beide Richtungen – nimmt der Mitläufer selbst eine Quest an, teilt er sie zurück (nicht die, die er gerade vom Anführer bekommen hat)
- Aufbau-Fehler („Fehler (Leiste): …“) zeigen jetzt die Stelle im Code
