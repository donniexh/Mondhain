# How to Quest – Änderungen

## 0.14.2 (Paket v1.61, Ben 12.12.)
- Questgegenstände: „Thomas' Ring“ wurde nicht zur Quest „Belles Ring“ (Ziel „Thomas's Ring“) erkannt – Tooltip sagte „kann vermutlich weg“, das Aufräum-Fenster hätte ihn zum Wegwerfen angeboten. Namen werden jetzt ohne Apostroph/„'s“ verglichen; zeigt der Tooltip schon eine Quest an, kein „kann weg“ mehr (Ben 10.12.)

## 0.14.1 (Paket v1.60, Ben 10.12.)
- Rundreise: Gebietswechsel kostet 2 Min. Aufschlag – erst ein Gebiet fertig, kein Zickzack Hyjal/Winterquell mehr
- Rundreise: springt deine Position weit (Ruhestein, Teleport, Tod), wird die Route automatisch neu berechnet

## 0.14.0 (Paket v1.60, Ben 10.12.)
- Neu: Questgegenstände aufräumen (/htq gegenstaende oder Menü): listet Questgegenstände, die keine laufende Quest braucht; „Nächstes wegwerfen“ oder × je Zeile – ein Platz pro Klick
- Neu: Rundreise zeigt bei Abgaben, wie viele Taschenplätze frei werden (+N Plätze); bei fast vollen Taschen (≤ 4 frei) werden solche Abgaben früher eingeplant
- Neu: Quest abgebrochen → bleiben Gegenstände übrig, öffnet sich das Aufräum-Fenster (im Menü abschaltbar)

## 0.13.1 (Paket v1.56)
- Navi-Fenster: verschwand beim Größe-Ziehen (kein Rundreise → ausgeblendet) – behoben; Breite höchstens 520; Rechtsklick auf den Ziehgriff setzt Breite und Höhe zurück (Ben 03.12.)

## 0.13.0 (Paket v1.50)
- Rundreise/Levelplan: Bist du höchstens 60 m vom NPC weg, visiert ein Klick auf seinen Namen in der Jetzt-Karte ihn an und setzt das orange Kreis-Zeichen auf ihn (Ben 03.12.)
- Reisefenster von Shortest Path wird jetzt IMMER ausgeblendet, auch ohne Rundreise (bei Steve blieb es sonst stehen). Läuft ein Navi ohne Rundreise, zeigt das Rundreise-Fenster es als „Navi“ an. /htqlog spf = Reisefenster wieder zeigen (Ben 03.12.)
- Navi: Klickst du in Shortest Path eine Quest an, wird die Rundreise nicht mehr gelöscht, sondern pausiert. Die Navi-Route steht oben im Rundreise-Fenster (Shortest Paths eigenes Fenster bleibt ausgeblendet), darunter die Rundreise. Ist das Navi fertig, geht es von selbst weiter; Knopf „Zurück zur Rundreise“ (Ben 03.12.)

## 0.12.1 (Paket v1.49)
- Dungeon vorbereiten: schickte zum Annehmen einer Quest, die schon im Log war (frühere Kettenschritte nicht als erledigt markiert / gleiche Quest unter anderer ID). Jetzt wird die Kette von hinten gelesen: spätester Schritt im Log (auch gleicher Name) oder der erste nach dem spätesten erledigten (Ben 03.12.)
- Shortest-Path-Reisefenster wird auch mit eingefärbtem Titel erkannt und ausgeblendet; Jetzt-Karte zeigt aufgeklappt die Quest nicht mehr doppelt (Ben 03.12.)

## 0.12.0 (Paket v1.47)
- Meldungen nicht mehr im Chat: How to Quest und AutoQuest schreiben in einen Verlauf (Knopf mit Zettel am Rundreise-Fenster, Menüpunkt „Verlauf der Meldungen“, /htqlog); neueste Meldung blitzt 4 s unter dem Fenster auf; Antworten auf /htq-Befehle bleiben im Chat; /htqlog chat = zusätzlich im Chat, /htqlog auto = AutoQuest nicht abfangen (Ben 02.12.)
- Gruppenzeile: der eigene Char taucht nicht mehr auf (Absender wird per Kennung erkannt); Ziel-Stopps: „Lauf zum Zielgebiet“ statt „Lauf zu <Ortsname>“ (Ben 02.12.)
- Shortest-Path-Reisefenster: wird öfter gesucht und ausgeblendet (tauchte bei Steve immer wieder auf); erkannt am Titel „Reise …“, der goldene Kompass bleibt sichtbar (Ben 02.12.)
- Rundreise: echte Knöpfe (Als Nächstes / Auf Karte / Im Questlog) statt Text in Klammern; Kopfzeile kürzer („1/4 · 11 min“), überlappt den Titel nicht mehr (Ben 02.12.)

## 0.11.1 (Paket v1.46)
- Rundreise-Fenster: selbst gezogene Größe bleibt (sprang vorher auf die Inhaltshöhe zurück); Rechtsklick auf den Ziehgriff = Höhe wieder automatisch (Ben 02.12.)
- Rundreise: aufgeklappter Stopp hat dritten Knopf „Im Questlog“ (öffnet die Quest im Questlog; noch nicht angenommen → Hinweis) (Ben 02.12.)

## 0.11.0 (Paket v1.45)
- Rundreise neu gestaltet (Entwurf 2, Ben 02.12.): Fortschrittsbalken je Stopp, „Jetzt“-Karte mit Quest-Symbol (! annehmen, ? abgeben, Schwert erledigen) und goldenem Rahmen, Wegschritte als Sätze in Du-Form ohne Koordinaten (aktueller Schritt grün), „Danach“ eine Zeile je Stopp – Linksklick klappt Questdetails auf (Ziele mit Fortschritt, Stufe) mit Knöpfen „Als Nächstes“ und „Auf Karte zeigen“; Gruppenzeile zeigt, was gerade wichtig ist (Klick = ganze Liste); EP klein unten

## 0.10.1 (Paket v1.44)
- Plan an Gruppe senden: der Absender bekommt nicht mehr selbst die Frage „übernehmen?“ (Ben 02.12.)

## 0.10.0 (Paket v1.43)
- Dungeon vorbereiten in der Gruppe: fragt den Stand der Mitspieler ab (eigene Klasse/Fraktion/Stufe/Questlog) und zeigt im Fenster unter „Gruppe:“ und im Chat, welche Dungeon-Quest wem fehlt und welcher Schritt dafür nötig ist (annehmen/erledigen/abgeben) – nur, was für ihn verfügbar ist; Mitspieler schicken Änderungen nach (Ben 02.12.)
- Plan an Gruppe senden: kam bei vielen Stopps nicht an (Spiel drosselt Addon-Nachrichten) – jetzt eigene Leitung „HTQB“, Warteschlange im Takt, gedrosselte Nachrichten werden wiederholt; Meldung erst, wenn alles raus ist (Ben 02.12.)

## 0.9.2 (Paket v1.42)
- Rundreise: Schritte als Anweisung – „Zum Flugmeister laufen (Ironforge)“, „Fliegen nach Aerie Peak“, zuletzt „Zu <NPC> laufen (Gebiet · Koordinaten)“ (Ben 02.12.)

## 0.9.1 (Paket v1.39)
- Dungeon vorbereiten: Dungeon-Quest im Log zählt als bereit (auch wenn schon erfüllt, z. B. „In die Tiefen“); Kettenschritte, die im Dungeon abgegeben werden, ebenso; Abgabeorte zusätzlich aus dem Journal (gleicher NPC wie Annahme, feste Abgabeorte); Ziel-Orte aus dem Journal, wenn Questie keine kennt; „alles eingesammelt“ nur noch, wenn wirklich nichts offen ist – sonst Hinweis auf Schritte ohne bekannten Ort (Ben 01.12.)

## 0.9.0 (Paket v1.38)
- Neu: Verlauf der letzten 3 Reisen – Menü „Letzte Reisen“ bzw. /htq verlauf (1–3); nimmt die Reise mit gleicher Reihenfolge wieder auf (Erledigtes fällt raus), Dungeon-Vorbereitung wird frisch geplant (Ben 01.12.)
- Dungeon Journal: Quests, die in der Rundreise stecken, bekommen in der Questliste und in den Kettenschritten ein kleines Kartensymbol (Tooltip „How to Quest: in der Rundreise“) (Ben 01.12.)
- Dungeon vorbereiten: Klassenquests anderer Klassen raus (Ben: Hexenmeister-Quest „Heiß und brennend“ beim Druiden), ausgeblendete Journal-Einträge raus, „startet im Dungeon“ nach Journal-Kennzeichnung, Alternativ-Schritte (eine von zwei Quests reicht) zählen als erledigt
- Neu: „Dungeon vorbereiten“ (Menü bzw. /htq dungeon Name) – liest die Questketten aus Dungeon Journal (Exehn), plant je Kette den nächsten offenen Schritt (annehmen, erledigen, abgeben) als Rundreise mit Shortest Path; nach jedem Schritt kommt das nächste Kettenglied dazu, bis alle Dungeon-Quests im Log sind. Quests, die im Dungeon starten, bleiben draußen; zu niedrige Stufe und Schritte ohne bekannten Ort werden im Chat genannt (Ben 01.12.)

## 0.8.0 (Paket v1.37)
- Neu: Quest-Zahlen auf der Kontinentkarte – auf jeder Zone ein „!“ mit der Zahl der Quests für dich (annehmbar, nicht grau, nicht zu hoch; in der Gruppe nach dem Niedrigsten); gelb = passt, orange = alle etwas hoch; Maus drüber = Liste, Klick = Zone öffnen; Städte zählen zu ihrer Zone; Menü „Quest-Zahlen auf der Kontinentkarte“ bzw. /htq karte (Ben 01.12.)

## 0.7.1 (Paket v1.36)
- Reisefenster von Shortest Path bleibt während der Rundreise ausgeblendet – auch nach Neustart/Fortsetzen (vorher nur in den ersten 10 s gesucht) (Ben 01.12.)

## 0.7.0 (Paket v1.29)
- „Plan an Gruppenlevel anpassen“ (Menü, Standard an): im Levelplan nur Quests, die der niedrigste Mitspieler auch annehmen kann – Mindeststufe und „zu hoch“ richten sich nach ihm (Ben 01.12.: Paladin 51, Druide 53)

## 0.6.0 (Paket v1.27)
- Warnung bei vollem Questlog – eigenes und das jedes Mitspielers mit How to Quest: rote Zeile im Chat, Schlachtzugswarnung und Ton (einmal, bis wieder Platz ist); im Fenster „Gemeinsame Quests“ steht im Kopf „(3 frei)“ bzw. „(voll)“ (Ben 01.12.)
- Neu: „Meine Quests: nur in diesem Gebiet“ (Menü oder /htq hier) – Levelrunde aus den Quests im Log, deren Ziele und Abgaben im aktuellen Gebiet liegen; nichts Neues annehmen (Ben 01.12.)

## 0.5.1 (Paket v1.26)
- Automatisch teilen: eine Quest, die man gerade von einem Mitspieler geteilt bekommen hat, wird nicht zurückgeteilt (Ping-Pong); mit dem Multibox-Addon teilt nur dessen Anführer
- Gesendeter Plan wird sofort übernommen, wenn er vom Gruppenleiter kommt

## 0.5.0 (Paket v1.25)
- Rundreise wartet bei gemeinsamen Abgaben: ist ein Mitspieler mit der Quest noch nicht fertig, steht „warte auf Steve 3/8“ dabei, und ein anderer Stopp wird vorgezogen
- Neue Quests automatisch mit der Gruppe teilen: Schalter im How-to-Quest-Menü oder /htq teilen (Standard aus; beim Multiboxen übernimmt das die Multibox)
- Tooltip für Quest-Gegenstände: zu welcher laufenden Quest sie gehören (mit Stand) – oder „kann vermutlich weg“

## 0.4.0 (Paket v1.24)
- Neu: Fenster „Gemeinsame Quests“ – pro Quest eine Zeile, pro Mitspieler eine Spalte: fertig (grün), Fortschritt x/y (gelb), fehlt (rot, Klick = Quest teilen). Jeder Client mit How to Quest schickt seinen Stand an die Gruppe; gemeinsame Quests stehen oben
- /htq gemeinsam oder im How-to-Quest-Menü

## 0.3.0 (Paket v1.23)
- Neu: „Meine Quests“ – plant alle Quests aus dem Questlog (offene Ziele + Abgaben, über alle Zonen), nimmt nichts Neues an
- Neu: „Levelplan: beste Zone“ (Abschnitt 4) – vergleicht Zonen nach geschätzter Erfahrung pro Stunde (Quest-EP ÷ Anreise + Arbeit, ausgeruht zählen Tötungsquests mehr), zeigt die besten drei und plant die beste
- Fenster zeigt die erwartete Erfahrung des Plans und EP pro Stunde
- Neu: Plan an die Gruppe senden (Abschnitt 5) – der Mitläufer (Multibox-Modus an) übernimmt sofort dieselben Stopps, andere werden gefragt; jeder Client hakt selbst ab
- Gewand-Stil: mit Mondhain Rahmen und Akzentfarbe des aktiven Gewands (Druide Holz, Paladin Gold)
- /htq quests · beste · senden

## 0.2.2 (Paket v1.20)
- Fenster: Höchstgröße (460 px), darüber mit dem Mausrad scrollen; unten rechts Breite und Höhe ziehen (bleibt gespeichert); Titel nur noch „Levelplan“/„Rundreise“ (überlappte die Gesamtzeit)

## 0.2.1 (Paket v1.17)
- Levelplan: erst alle Aufträge eines Questgebers erledigen, dann einmal zurück und alles abgeben (Ben 30.11.: 4 Quests vom selben NPC, zweimal hin- und hergelaufen) – fertige Quests werden hinter den letzten offenen Auftrag desselben Abgabe-NPC eingereiht; reine Abgabe-Stopps davor werden nach hinten geschoben (außer man nimmt dort ohnehin Quests an)

## 0.2.0 (Paket v1.17)
- Levelplan Abschnitt 3: Questziele als eigene Stopps („Erledigen: Wolf getötet: 3/10“) – je Ziel der dichteste Fleck in der Zone (Gegner, Objekte, wer den Gegenstand droppt; aus Questie); offene Quests im Log kommen beim Planen mit rein, neu angenommene werden sofort eingeplant; erledigte Ziele verschwinden von selbst
- Arbeitszeit je Stopp („4 min + 6 min Arbeit“) und in der Gesamtzeit: Gegner × dein Tempo, Gegenstände × 2 Gegner (50 % Drop), Objekte 20 s, Sonstiges 1 min
- Dein Tempo wird gemessen: Kampfdauer ÷ Erfahrungs-Gewinne + 8 s Plündern/Weiterlaufen, gleitender Mittelwert je Charakter (Start: 30 s pro Gegner)

## 0.1.1 (Paket v1.16)
- Neu: Questlog aufräumen – bricht graue Quests ohne Fortschritt ab (nicht fertig, kein Ziel begonnen); vorher Nachfrage mit Liste; Menü am Kartenknopf oder /htq aufraeumen

## 0.1.0 (Vorab v1.16-20)
- Eigenständiges Addon (vorher Modul „Rundreise“ in Mondhain, Vorab v1.16-01 … -19); Mondhain optional
- Rundreise: fertige Quests in der schnellsten Reihenfolge abgeben (Abgabeorte aus Questie, Reisezeiten und Führung über Shortest Path Forever, sonst Luftlinie + Blizzard-Wegpunkt)
- Levelplan (aktuelle Zone): annehmbare Quests (ohne graue, max. 4 Stufen über dir, so viele wie ins Questlog passen) + Abgaben in einer Route; angenommene werden abgehakt, neu fertige automatisch eingefügt
- Route bleibt fest (auch über /reload), Abstecher bei Stopps in Laufnähe, Linksklick = als Nächstes, Rechtsklick = herausnehmen, neu berechnen nur auf Knopfdruck
- Fenster mit Reiseschritten (abhakbar), Gesamtzeit, frei verschiebbar; Richtungspfeil zum nächsten Wegpunkt; Shortest Paths Reisefenster und Kompass werden ausgeblendet
- Bedienung: mit Mondhain über den Kartenknopf im Questtracker, sonst eigener Knopf; /htq rundreise · levelplan · neu · stop · pfeil · bericht · knopf · reset
- Gespeicherte Daten aus Mondhain werden einmalig übernommen

## To-Do
- Quest-Gegenstände: Tooltip „Gehört zu: [Quest]“ / „kann weg“
