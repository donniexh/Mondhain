# Saurier-Alarm – Änderungsprotokoll

## 0.4.0 (Paket v1.55)
- 0.4.0: Trockenroute (Ben 03.12.): neuer Rundweg West → Nordost → Ost → Südost → Mitte → Süd → Südwest, der nirgends durchs Wasser geht (kein Absitzen); berechnet aus Shortest Paths Navigationsdaten (alle Reihenfolgen geprüft: zuerst kein Wasser, dann Abstand zum Ufer, dann kurz), 4 Zwischenpunkte nur dort, wo Shortest Path sonst durchs Wasser abkürzt, geprüft auch mit versetzten Start-/Zielpunkten; der alte Ring ging an 4 Stellen durchs Wasser, der neue an keiner und ist kürzer (~5,7 statt ~7,7 km); Route startet am nächsten Gebiet und schließt den Ring, eben geleerte Gebiete bleiben in der Reihe (Hinweis „eben geleert“); Weltkarte zeigt den neuen Weg; alte Route weiter über Umschalt-Klick auf Route oder /saurier route schnell

## 0.3.0 (Paket v1.54)
- 0.3.0: Spawn-Karte (Ben 03.12.): jede Sichtung wird mit Zone, Koordinaten, erster/letzter Uhrzeit und Art gespeichert; jedes Tier zählt nur einmal (GUID, ohne GUID: gleiche Art in der Nähe innerhalb 2 Min.); Position wird genauer, wenn man näher kommt (Maus/Ziel/Nahkampf); Weltkarte fasst nahe Sichtungen zu Stellen zusammen (Größe = Anzahl, Zahl im Punkt, Tooltip mit Zeiten), Zeitraum 30 Min./Heute/Alles; Punkte auch auf der Minikarte (rund/eckig/drehend, abschaltbar); Fremdkills (graue Leiche) werden vermerkt und zählen für die Respawn-Messung; Fenster zeigt die besten Stellen; Löschen je Zeitraum mit Rückfrage; bis 2000 Einträge; alte Sichtungen aus 0.2.0 werden übernommen; /saurier ton, mark, mini, zeit, hilfe funktionieren

## 0.2.0 (Paket v1.53)
- 0.2.0 (Ben 03.12.): Einstellungsfenster (/saurier, Addon-Liste an der Minimap) mit Häkchen, Probealarm, Karte, Statistik; Weltkarte Un'Goro: 7 Sichtungsgebiete, Rundweg im Uhrzeigersinn, eigene Sichtungen der letzten 30 Min.; Respawn wird selbst gemessen (Kill → nächste Sichtung im Gebiet); Laufroute über Shortest Path (Knopf Route, /saurier route): Ring im Uhrzeigersinn ab dem nächsten Gebiet, gerade geleerte Gebiete ans Ende

## 0.1.0 (Paket v1.52)
- 0.1.0: erste Version (Ben 03.12.): Warnung bei Teufelssauriern in Un'Goro über Namensplaketten/Maus/Ziel, Hinweis oben mit Klick = anvisieren, Warnton, Totenkopf; /saurier, /saurier test|ton|mark
