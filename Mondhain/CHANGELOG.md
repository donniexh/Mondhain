# Mondhain – Änderungsprotokoll

## Offen (To-Do)
- Optionsmenü Rest (docs/Optionsmenue.md): Profile (anlegen, kopieren, je Charakter), Export/Import als Text, Zurücksetzen je Bereich; Tooltip-Satz für jede Einstellung; Reload-Einstellungen nach und nach auf „wirkt sofort“ umbauen; Auswahl-/Farb-Bausteine
- Tavernenzauber: Signaturkarten der Bosse – Vorschlag in docs/Tavernenzauber-Signaturkarten-Vorschlag.md, Einbau nach Bens Entscheidung (Ben 04.12.)
- Gruppenauren im Schlachtzug testen und anpassen (Ben 01.12.): Schwächungen/Schutz innen, Platz, Größe
- Templerbollwerk (Paladin, neu in Forever) in die Schutz-Liste – Zauber-ID per /mh auren ziel holen
- Artefakte für Schamane und Priester (Bilder von Gemini)
- Einrichtungs-Assistent wie bei ElvUI (Ben 26.11. 05:29): Schritt für Schritt „Willst du das? Ja/Nein“ für die Kernfunktionen – Konzept an Ben, Bau nach seiner Freigabe
- FINALE (Ben 26.11. 05:11): Menü neu nach dem Gerüst von ElvUI (Kategorien links als Baum, Einstellungen rechts, Punkte schnell auffindbar); Ast-/Sockel-Einstellungen klassenneutral verallgemeinern (kein „Teldrassil-Ast“, „Mondsichel“, „Liane“ in den Texten, wenn ein Gewand alles anders macht – Begriffe aus dem Gewand oder neutral: Unterbau, Mittelstück, EP-Anzeige, Ruf-Anzeige)
- Bearbeitungsmodus: Breite einstellbar machen (Regler bzw. eigene Geste neben dem Skalieren per Mausrad), zuerst für Schwungtimer, dann für alle Leisten/Rahmen, bei denen Breite Sinn ergibt
- Greifzeit: eigenes Wappen-Set für die Fraktionen (optional, braucht Bilder)
- Symbolrahmen-Gewänder für weitere Klassen (Krieger: Stahl/Nieten, Schurke: Leder/Naht …) und Wahl im Menü
- Gewänder für Jäger, Magier, Hexenmeister (Bilder von Gemini)
- Gewänder Krieger/Schamane/Priester/Schurke im Spiel prüfen: Größe von Kappen, Bannern, Waffe, Übergänge im Balken
- Einführung/Tutorial für neue Charaktere beim Menü-Umbau (Ben 30.11.)
- Elite-/Rare-Drache: prüfen, ob Blizzards Drachengrafik in Forever da ist – sonst eigener Drache
- Paladin: Aschbringer und Kerzen im Spiel prüfen (Größe/Lage)
- Post (Ben 28.11.): im Postfach-Reiter „Senden“ die Gilde (und Freunde/Twinks) als Liste zum Auswählen des Empfängers
- Greifzeit_Raetsel (Ben 30.11.): eigenes, optional ladbares Zusatzmodul zu Greifzeit (5. Ordner im Paket), Knobelspiele für Flüge – Wappenmalerei (Nonogramm, Bild der überflogenen Zone als Sammelstück ins Album), Runenschloss (Mastermind), Mondbrunnen (Lights Out), Flugmeister-Kette (jeden Flugpunkt einmal, Zeitbudget); Rätsel des Tages (gleich für alle, Züge/Zeit); Gildenhalle (wer hat welche Erfolge/Rätsel/Album-Stand, per Addon-Nachricht). Leylinien gestrichen
- Beute-Erinnerung (Multibox, Ben 30.11.): Gegner-Tode aus dem Kampflog merken, per CanLootUnit(GUID) prüfen, ob für diesen Charakter noch Beute drauf liegt („da glitzert noch was für dich“); per Addon-Nachricht auch auf dem anderen Bildschirm („Steve: 3 Leichen offen“). Zuerst Testbefehl, ob CanLootUnit in Forever antwortet
- Rundreise Ausbau: offene Quests mit Zielgebieten, Händler/Bank/Lehrer als Stopps
- Sprachausgabe: fehlt noch „Zorn der Gerechtigkeit“ (Aufnahme von Ben)
- Gildenkalender (eigenes Add-on): Wochenzeiten eintragen, Schnittmenge, Abgleich im Spiel, Text zum Kopieren für WhatsApp/Discord – Eckpunkte von Ben offen (Raster, Kreis, Termin festmachen)
- Artefakt-EP-Leisten je Klasse (eigene Entwürfe, lange Formen)
- Questpunkte: Flächen/Knöpfe im Spiel nachjustieren
- Greifzeit: Flugzeiten-Startwerte aus InFlight (MIT-Lizenz), sobald Ben die Zip schickt; Abgleich für Forever-Vielflieger-Tempo über eigene Flüge

## Paket v1.62 (Mondhain 0.70.26, Lagerfeuergeschichten 0.3.1)
- Aktionsleisten: Zauber (Symbol und Tastenkürzel) werden rot, wenn das Ziel außer Reichweite ist; abschaltbar unter Optionen → Aktionsleisten → Reichweite (Ben 19.12.)
- Ruckeln in vollen Städten (Ironforge): Wächter liest Auren nur noch, wenn das Spiel eine Änderung meldet (sonst alle 5 s), mit festen Puffern statt neuer Tabellen; Spielerauren-Uhren ohne Müll je Lauf – zusammen ~29 KB/s weniger Speicher-Müll laut /mh last (Ben 16.12.)
- Forever-Client-Patch 14.12. (Build 1.60.1): globales `GetItemInfo` fehlt jetzt – GearScore im Charakterfenster, Post-Sammler, Verkaufswert im Tooltip/Questbelohnung brachen ab; laufen jetzt über `C_Item` (Ben 16.12.)
- Wächter: Kampflog wird nicht mehr angemeldet – Forever sperrt das seit dem Patch (ADDON_ACTION_FORBIDDEN bei jedem Laden); Erkennung über Auren (Ben 16.12.)
- Unbekannte Ereignisse (UNIT_COMBO_POINTS, LEARNED_SPELL_IN_TAB) werden still ausgelassen statt Einheitenfenster/Händler beim Start abzubrechen (Ben 16.12.)
- Fehlerflut im Kampf: Buff-Knopf-Reichweite und Rechtsklick aufs Zielporträt prüfen geheime Werte zuerst (Ben 16.12.)
- Bearbeitungsmodus: Warnungen „Couldn't find region MondhainHolder_xp/_micro/_pet“ beim Laden behoben – Halter gibt es jetzt sofort (Ben 16.12.)
- Charakterfenster: GearScore (Formel wie GearScore, Farbe nach Ø-Qualität) und Ø Gegenstandsstufe oben links über dem Kopf-Platz; `/mh gs` schaltet ihn an/aus (Ben 16.12.)
- Gruppenfenster: Wildwuchs fehlte weiter (im Schlachtzug war er da) – die Gruppenrahmen entstehen beim Einloggen, bevor das Zauberbuch den Namen auflöst. Forever-IDs von Rang 2/3 jetzt fest drin, und kommt später eine neue ID dazu, bauen sich die Kästchen von selbst neu auf (Ben 16.12.)
- Bearbeitungsmodus: Rechtsklick auf eine Schablone öffnet ein Menü mit dem Namen des Elements – „Einstellungen: <Seite>“ springt auf die richtige Seite und hebt die passende Zeile hervor, dazu Größe 100 %, waagrecht/senkrecht mittig, Schablone ausblenden; Elemente ohne eigene Seite landen nicht mehr woanders („Abklingzeiten: Stärkungen“ ging auf „Auren“, jetzt Blizzards Abklingzeiten-Manager) (Ben 14.12.)
- Gruppe/Schlachtzug: Wildwuchs fehlte als HoT-Kästchen – jetzt oben rechts am Lebensbalken (orange), die Zauber-ID holt Mondhain über den Namen aus dem Zauberbuch (Ben 15.12.)
- Aktionsleisten: Leiste 1 (und Wandeltasten) wechseln jetzt auch in der Mondkingestalt – Forever gibt der Eule keine eigene Blizzard-Seite, Mondhain erkennt sie über ihren Platz in der Gestaltleiste (Ben 15.12.)
- Zielfenster: Auren wieder sichtbar – die neuen Tooltips an den Ziel-Auren ließen sich in Forever nicht anhängen (geschützte Symbole) und brachen den Aufbau jedes Symbols ab; jetzt nur versucht, sonst ohne Tooltip (Ben 15.12.)
- Leistung wie ElvUI/oUF: Gruppen-/Raidrahmen melden sich je Einheit beim Spiel an (Ereignisse von Namensplaketten und fremden Einheiten erreichen Mondhain nicht mehr), im Schlachtzug kein ständiges Auren-Nachlesen mehr; Zauberleisten, Ast, Buff-Knopf, Combo/Energie, Begleiter und Ziel des Ziels hören nur noch auf den Spieler bzw. das Ziel; Wächter fragt die eigene GUID nicht mehr bei jedem Kampflog-Eintrag (Ben 14.12.)
- Bearbeitungsmodus: Mausrad-Größe skaliert um den Mauszeiger – das Element bleibt unter der Maus stehen statt zur Ecke zu rutschen; Größenregler skaliert um die Mitte (Ben 14.12.)
- Leistung: Aktionsleisten sammeln alle Meldungen (Ziel, Ausrüstung, Status, Tastenwechsel) und zeichnen einmal im nächsten Bild; Ausrüstungswechsel anderer Spieler werden ignoriert (im Schlachtfeld vorher 30 KB Müll/s) (Ben 14.12.)
- Chat: Beitritts-/Verlassen-Spam im Schlachtfeld kam zurück – Blizzard meldet die Chatfenster immer wieder für Systemmeldungen an, Mondhain hatte nur einmal abgemeldet. Jetzt wird jedes erneute Anmelden sofort abgefangen, dazu Nachkontrolle alle 2 s (Ben 14.12.)
- Leistung: Raidrahmen bauten sich bei jedem Neusetzen der Einheit komplett neu auf – im Schlachtfeld rund 200× pro Sekunde (93 KB Müll/s, größter Einzelposten). Jetzt nur bei echter Änderung und gesammelt einmal pro Bild (Ben 14.12.)
- Leistung: Meter-Gestaltung durchläuft die Fenster ohne neue Tabellen (vorher ~45 KB Müll je Durchlauf), Buff-Uhren am Spieler höchstens 2× pro Sekunde, Symbol-Liste nur alle 2 s neu. `/mh last` misst jetzt auch benannte Zeitgeber, Bild-Läufer und Hooks (Ben 14.12.)
- Leistung (Speicher-Müll, laut `/mh last` rund 400 KB/s): Buff-Uhren am Spieler höchstens 4× pro Sekunde statt jedes Bild, Meter-Gestaltung alle 2 s statt 0,5 s, Wächter-Anzeige 5× statt 10× pro Sekunde, Aktionsleisten fassen Abklingzeit-/Nutzbar-Meldungen eines Bildes zusammen. `/mh last` misst jetzt auch Hooks und die Ereignisse der Einheitenfenster (Ben 14.12.)
- `/mh last` zeigt jetzt je Mondhain-Teil, wie viel Speicher-Müll er erzeugt (Mondhain: rund 140 KB/s in Sturmwind) (Ben 14.12.)
- `/mh last` misst jetzt auch Bilder pro Sekunde, Ruckler (Bilder über 100 ms) und den Speicher-Zuwachs je Addon – Rechenzeit allein war unauffällig (Ben 14.12.)
- Leistung: neue Messung `/mh last` – misst 10 s lang, welcher Mondhain-Teil wie viel Zeit braucht (alle Dauerläufer und Ereignisse), und zeigt dazu die Spiel-Messung aller Addons. Spiegel-Balken unter dem Spieler laufen mit 30 statt jedem Bild (Ben 14.12.)
- Leistung: Mondhain ruckelte (v. a. im Schlachtfeld). Gruppen-/Raidrahmen reagieren nur noch auf Einheiten mit eigenem Rahmen (vorher auf alle 40 Spieler und Namensplaketten, jedes Mal über alle Rahmen); Buffs werden gesammelt alle 0,2 s neu gezeichnet, die Nachkontrolle läuft im Schlachtzug reihum. Wächter, Reichweite und Ziel des Ziels laufen seltener (Ben 14.12.)
- Wächter: im Schlachtfeld dauerhaft „Dornen/Mal fehlt“, obwohl gebufft – die Buff-Liste ist dort unvollständig. Im Schlachtfeld wird aus der Liste kein „fehlt“ mehr geschlossen; gewarnt wird nur, wenn das Spiel das Ende meldet oder die Zeit des eigenen Buffs abläuft (Ben 14.12.)
- Zielfenster: Maus über einen Buff/Debuff zeigt wieder den Tooltip (Ben 14.12.)
- Wächter: Dornen/Mal galten im Schlachtfeld nach 15 s als abgelaufen – aus dem Kampflog wurde eine geratene Dauer angenommen, wenn das Spiel den Buff nicht lesen lässt. Bei Buffs wird jetzt nichts mehr geraten; „weg“ gilt nur, wenn das Spiel es meldet. Neu: `/mh wächter warum` zeigt je Buff in einem Fenster, was jeder Weg sagt (Ben 14.12.)
- Wächter: meldete Dornen/Mal der Wildnis als fehlend, obwohl sie drauf waren (Schlachtfeld, auch außerhalb des Kampfes) – „gar nichts lesbar“ wurde als „kein Buff da“ gewertet. Jetzt wird über dieselben Plätze gelesen wie bei den Rahmen; ist nichts lesbar, fragt der Wächter gezielt nach Name/Zauber-ID (Ben 14.12.)
- Ruckeln im Schlachtfeld behoben: der Buff-Knopf rechnete bei jeder Auren-Änderung jedes Raidmitglieds neu (40 Leute = hunderte Mal pro Sekunde) – jetzt höchstens alle 0,5 s, Gruppenwechsel ebenso. Das Zielfenster setzt den Auren-Container nur noch beim Zielwechsel neu (Ben 14.12.)
- Schlachtfeld-Spam, vierter Anlauf: der Filter kommt im Schlachtfeld nicht an den Text. Mondhain schaltet dort jetzt den Chatfenstern die Systemmeldungen ganz ab und beim Verlassen wieder an (nur am Fenster, die Chat-Einstellungen bleiben unberührt). Ehre, Beute, Gilde und Schlachtfeld-Ansagen bleiben (Ben 14.12.)
- Zielfenster: Buffs über Forevers AuraContainer – Blizzards Zielfenster lieferte keine Symbole mehr (0 gefunden) und das eigene Auslesen ist im Schlachtfeld/Kampf gesperrt. Der Container läuft auch im Kampf und im Schlachtfeld weiter (betrifft auch To-do 3). `/mh ziel` zeigt, welcher Weg läuft (Ben 14.12.)
- Zielfenster: jeder Aktualisierungsschritt (Farbe, Leben, Kraft, Bild, Stufe, Auren …) ist jetzt einzeln abgesichert – bricht einer an gesperrten Werten ab, kommen die Buffs trotzdem (Ben 14.12.)
- Zielfenster im Schlachtfeld: Gegner hatten keine Klassenfarbe und nur einen Totenkopf als Bild. Ist die Klasse gesperrt, färbt jetzt das Spiel selbst den Balken; als Bild steht im Schlachtfeld/Arena bei Spielern das Klassensymbol. Gegner ohne lesbare Reaktion werden rot statt grün (Ben 14.12.)
- Schlachtfeld-Spam, dritter Anlauf: im Schlachtfeld ist der Meldungstext oft gesperrt und nicht lesbar – solche Systemmeldungen kommen dort jetzt höchstens einmal alle 10 s. Zusätzlich fängt Mondhain die Meldung direkt am Chatfenster ab, falls sie am Filter vorbeiläuft. `/mh bgfilter` zeigt das Ergebnis in einem eigenen Fenster statt im Chat (Ben 14.12.)
- Schlachtfeld/Arena: dort keine „Mal der Wildnis fehlt“-Symbole mehr (fremde Buffs sind dort gesperrt). Neu: `/mh fehlt` (mit Ziel) zeigt, warum ein Buff als fehlend gilt (Ben 14.12.)
- Schlachtfeld-Chatfilter: hört jetzt auch auf Schlachtfeld-Meldungen (BG-System), erkennt die gleiche Meldung in mehreren Chatfenstern über die Zeit statt die Zeilennummer. `/mh bgfilter` zeigt, ob er läuft und was er geschluckt hat (Ben 14.12.)
- Gruppen-/Schlachtzugsrahmen: „Mal der Wildnis fehlt“ (rotes Symbol oben links) kam auch, wenn ein anderer Druide gebufft hatte – erkannt wird der Buff jetzt auch am Namen (Mal/Gabe der Wildnis, jeder Rang). Spieler weit weg (z. B. im Schlachtfeld), deren Buffs das Spiel gar nicht liefert, werden nicht mehr als „fehlt“ markiert (Ben 14.12.)
- Schlachtfeld: „8 Spieler sind der Schlacht beigetreten.“ und „2 Spieler haben das Schlachtfeld verlassen: …“ kamen ständig neu und schob den Chat weg – jetzt nur noch einmal, Wiederholungen werden geschluckt; ändert sich die Zahl, kommt sie wieder. Gilt in allen Chatfenstern, auch ohne Mondhain-Chatgestaltung (Ben 14.12.)
- Buff-Knopf für bis zu 10 Spieler: im Schlachtzug kümmert er sich um Gruppe 1 und 2, das Fenster „Buffs verteilen“ hat 10 Zeilen. Umschaltbar oben rechts im Fenster oder im Menü › Stärkungen („Für 10 Spieler“); aus = nur die eigene 5er-Gruppe. In einer normalen Gruppe ändert sich nichts (Ben 13.12.)

## Paket v1.61 (Mondhain 0.70.1, How to Quest 0.14.2)
- Aktionsleiste 1 blättert jetzt um, wenn du einen Mob übernimmst (Quest-Mob, Gedankenkontrolle) oder in einem Fahrzeug sitzt – dessen Fähigkeiten liegen dann auf Leiste 1 und ihren Tasten; danach zurück auf die normale Gestaltseite. Vorher blieb die Leiste stehen und die Quest war nicht spielbar. `/mh form` zeigt zusätzlich Übernahme/Fahrzeug und ob die Begleiterleiste Aktionen hat und sichtbar ist (Ben 12.12.)
- How to Quest: Questgegenstände mit Apostroph im Namen („Thomas' Ring“) werden ihrer Quest wieder zugeordnet, nicht mehr als „kann weg“ angeboten (Ben 10.12.)
- Retail (Midnight): Mondhain lädt jetzt auch in Retail (Interface 120105/120107/120200) – Basis: Aktionsleisten, Gruppen-/Einheitenfenster, Ast und Rahmen. Gewänder, HowToQuest und die Forever-Extras bleiben nur für Forever (Ben 10.12.)
- **Neues Optionsmenü** (Ben 08.12., docs/Optionsmenue.md): zwei Ansichten, oben rechts umschaltbar, die Wahl bleibt gespeichert
  - Einfach (Standard): 8 Kacheln (Aussehen, Größe, Leisten, Spieler & Ziel, Gruppe, Karte & Chat, Komfort, Anordnung) mit je 3–5 Einstellungen ohne Fachbegriffe, unten „Alle Optionen →“
  - Erweitert: links ein Baum mit 7 Bereichen (Allgemein, Skin, Layout, Leisten, Einheiten, Kampf, Welt & Komfort), rechts die Seite; das Fenster hat feste Größe (900 × 620), der Inhalt scrollt, auf kleinen Bildschirmen schrumpft das Fenster
  - Suche oben: findet jede Einstellung, zeigt den Pfad („Einheiten › Spieler & Ziel › Schriftgröße“), Klick springt hin und hebt die Zeile hervor
  - alle Zahlen sind Regler: Schieber, Zahlenfeld, ↺ für den Standard; Mausrad 1 Schritt, mit Umschalt 10; wirkt beim Ziehen sofort
  - Hauptschalter stehen oben auf der Seite, aus = Rest ausgegraut
  - statt „(nach /reload)“ an jeder Zeile sammelt ein Balken unten die Änderungen: „N Änderungen brauchen Neuladen · Jetzt neu laden“
  - neutrale Namen: Skin statt Gewand/Farbstimmung, Unterbau statt Ast/Wurzel, Leistenhintergrund statt Mitte, Infotafeln, Aura-Wächter, Haltungsleiste; „Verschieben & Größe“ heißt jetzt „Layout bearbeiten“
  - Fehler behoben: die zwei Kacheln „Quests“ hatten denselben Schlüssel, die Quest-Automatik zeigte die Tracker-Seite (jetzt „Questtracker“ und „Quest-Automatik“)
  - neu: UI-Größe gesamt 50–150 %, Vorgaben Kompakt/Normal/Groß/Streamer 16:9, Größenregler 40–250 % für jedes verschiebbare Teil (Layout › Größe einzelner Teile, dazu auf den Seiten Spieler & Ziel und Gruppe)
- Bearbeitungsmodus: Mausrad ändert die Größe um 1 % (Umschalt: 5 %); ein Klick auf eine Schablone öffnet eine Leiste mit Größenregler und genauer Position (X/Y)
- Spielerfenster: Schwächungen auf dir erscheinen jetzt als Symbole über dem Rahmen (bis 5 je Reihe, Uhr, Stapel, Rand nach Typ) – auch im Kampf; der farbige Bannrand (allein unterwegs) kommt ebenfalls im Kampf, nicht mehr nur danach. Beides über Forevers AuraContainer wie im Gruppenfenster (Ben 08.12.)

## Paket v1.60 (Mondhain 0.69.13, Lagerfeuergeschichten 0.3.0, How to Quest 0.14.1)
- Ziel des Ziels: Leben/Kraft blieben im Kampf stehen (WoW meldet für diese Einheit nichts) – wird jetzt 5× pro Sekunde selbst nachgesehen (Ben 10.12.)
- Kürschner-Tagebuch: erscheint jetzt in Forevers eigenem Berufefenster (ProfessionsFrame) unter dem Kürschnerei-Balken, schon beim ersten Öffnen (Ben 10.12.)
- Wächter: Freizaubern & Co. zusätzlich über Kampflog und UNIT_AURA erkannt (im Kampf ist die direkte Abfrage geheim); /mh wächter diag zeigt, welcher Weg greift (Ben 10.12.)
- Lagerfeuer-Sitzknopf: Klick lässt Lagerfeuergeschichten erzählen (Emote nur direkt im Klick erlaubt) (Ben 10.12.)

## Paket v1.59 (Mondhain 0.69.9, Lagerfeuergeschichten 0.2.0, Greifzeit – Rätsel 0.14.0)
- Lagerfeuer-Knopf endlich verschiebbar: beim Aufbau stand ein falscher Befehl (Blink-Animation) – der Aufbau brach ab, bevor die Schablone angelegt und der Knopf versteckt wurde (deshalb stand er im Bearbeitungsmodus fest und blieb auch ohne Feuer sichtbar, seit 03.12.); Schablone wird jetzt als Erstes angelegt (Ben 05.12.)
- Markieren ging nicht mehr (Schnell-Markierung am Ziel und Schlachtzugleiste, Klick kam an, aber nichts passierte): Knöpfe markieren jetzt über Blizzards sichere Aktion „raidtarget“ (wie der Löschen-Knopf) statt per /tm-Makro – Klick setzt, nochmal nimmt weg; Klickmodus (Drücken/Loslassen) ausdrücklich gesetzt und folgt der Einstellung; Ziel-Schwächungen lassen alle Klicks durch (Ben 05.12.)
- Stärkungen am Ziel sitzen wieder direkt am Rahmen (schwebten über zwei leeren Schwächungs-Reihen); darüber eigene, dann fremde Schwächungen, die Reihen rücken zusammen, wenn etwas fehlt (Ben 07.12.)
- **Notizbuch** (neu): eigene Seiten im Spiel schreiben – Liste mit Suche, Anheften und Umsortieren per Ziehen, Rechtsklick zum Löschen (mit Rückfrage), speichert beim Tippen und beim Schließen; kontoweit, pro Seite „nur dieser Charakter“. `/notiz <Text>` hängt eine Zeile mit Uhrzeit und Zone an „Schnellnotizen“, `/notiz` öffnet das Buch; auch im Mondhain-Schnellmenü (Rechtsklick auf den Menüknopf), im Addon-Menü und über Tasten (Tastaturmenü → Mondhain) (Ben 07.12., docs/Notizbuch.md)
- Größen einstellbar (Einheiten → Auren am Ziel): Stärkungen 12–48, eigene und fremde Schwächungen getrennt; eigene Stärkungen oben rechts jetzt ab 16 Pixel (Ben 07.12.)
- Lagerfeuergeschichten 0.2.0: Spruch kommt jetzt beim Hinlegen in den Schlafsack (Buff „Ausruhen“, Zauber-ID 1331671 – nur dieser Buff) statt beim Hinsetzen: am Lagerfeuer liegen alle im Schlafsack, gesessen wird kaum; wer beim Einloggen schon im Schlafsack liegt, bekommt keinen Spruch; unlesbarer Buff zählt nicht als Aufstehen (Ben 05.12.)
- Greifzeit – Rätsel 0.14.0: Grabräuber von Ahn'Qiraj gestrichen (hat nicht gezündet) – Spiel, Bilder, Reiter „Grab“, Menüpunkt, /raetsel grab und die Belohnungs-Schnittstelle zum Tavernenzauber sind raus; schon verdiente Splitter und Ahn'Qiraj-Karten bleiben (Ben 08.12.)

## Paket v1.58 (Mondhain 0.69.8, Multibox 0.8.3, Greifzeit – Rätsel 0.13.0)
- Buff-Knopf eigenständig in Mondhain (Modules/BuffButton.lua), nicht mehr an die Multibox gekoppelt: läuft auch ohne Multibox, Einstellungen je Charakter; beim ersten Start werden Buff-Liste, Platz, Größe und Taste aus der Multibox übernommen, der Knopf ist dabei immer an; Mondhain-Menü › Stärkungen: zeigen, „Buffs verteilen …“, Bildmitte; Multibox-Taste 4 holt ihr Ziel jetzt beim Mondhain-Knopf (gleiche Liste), im Multibox-Fenster öffnet „Buffs festlegen (Mondhain) …“ das Mondhain-Fenster, /mbx buff holt den Mondhain-Knopf; Update braucht einen Neustart des Spiels (neue Datei) (Ben 04.12.)
- Tavernenzauber leichter (Ben fand es nach 3 Siegen hoffnungslos): die Wirt-Stufe zählt nur noch Siege seit dem Neustart der Sammlung (vorher alle alten Siege – Ben spielte mit grauen/grünen Karten gegen lila); Wirte spielen deutlich seltener den besten Zug und verschätzen sich auf leicht öfter; ihre Hand ist schwächer (72–98 % deiner Kartenstärke statt 86–104 %); Schwierigkeit steigt pro Sieg langsamer (+0,05 statt +0,08). Pendelt sich bei etwa 2 von 3 Siegen ein; Bosse bleiben unverändert hart (Ben 04.12.)
- Fehlalarm beim Boss-Pull behoben (Ben 05.12., 5er-Instanz): bei jedem Boss meldeten Wächter (Dornen, Mal der Wildnis) und die roten „fehlt“-Symbole an den Gruppenrahmen, dass allen die Buffs fehlen. Ursache: Forever sperrt die Auren beim Boss schon („Encounter“), bevor der Kampf zählt – die leere Liste galt als „Buff weg“. Jetzt wird die Sperre abgefragt (Kampf, Boss, Mythisch+); gesperrt und 3 s danach wird nur noch „ist da“ übernommen, nie „fehlt“ neu gemeldet; unlesbare Auren-Nummern lassen den letzten Stand stehen; der Buff-Knopf rechnet dann auch nicht neu
- Wächter: Einzel- und Gruppenbuff zählen gegenseitig – Gabe der Wildnis erfüllt den Mal-der-Wildnis-Wächter und umgekehrt, ebenso Seelenstärke/Gebet der Seelenstärke, Arkane Intelligenz/Brillanz, Göttlicher Willen/Gebet der Willenskraft, Schattenschutz/Gebet des Schattenschutzes; gilt auch im Kampf (Abfrage nach allen Namen und Nummern) und an den Gruppenrahmen (Ben 05.12.)
- Schwächungen über dem Zielrahmen, auch im Kampf und beim Boss (neues Modul TargetDebuffs.lua, über Forevers AuraContainer wie bei den Gruppenrahmen): Reihe 1 direkt über dem Rahmen = deine eigenen (Krallenhieb, Zerfetzen, Feenfeuer, Mondfeuer …) groß mit goldenem Rand und Restzeit als Zahl, Reihe 2 darüber = alle anderen kleiner mit Bann-Farbe als Rand; die alte Auren-Leiste zeigt dann nur noch Stärkungen und rückt darüber; aus mit /mh zieldebuffs (nach /reload). Braucht einen Neustart des Spiels (neue Datei) (Ben 05.12.)
- Lagerfeuer-Knopf im Bearbeitungsmodus verschiebbar: er hängt jetzt (wie der Buff-Knopf) an einem immer vorhandenen Halter mit Schablone – vorher war der Knopf meist unsichtbar und seine Schablone erschien nicht; Mausrad = Größe, Pfeiltasten = feinschieben, Umschalt + Ziehen am Knopf geht weiter; Platz bleibt erhalten (Ben 05.12.)
- Tavernenzauber, Paket 5 (docs/Tavernenzauber-Paket5.md): Wirtschaft ×10 – vorhandene Splitter einmalig mal 10; Sieg 100 Splitter (immer, auch mit Kartenwahl), Remis 50, Niederlage 20, Wilde Regeln +20, Boss 500; Doppelte grau 50 bis lila 500, Legendär doppelt 2000; Holo kostet 500. Legendäre nicht mehr direkt kaufbar. Neuer HÄNDLER (Knopf oben rechts in der Sammlung): kleiner Booster 1000 (3 Karten, ~55/30/11/4 % grau bis lila, 0,1 % Legendär), großer Booster 20000 (99 % Legendäre, sonst lila Holo, + 4 Karten blau/lila); Öffnen mit Umdreh-Animation, NEU bzw. +Splitter auf jeder Karte; fehlende Karten in der Sammlung „ansehen“ (50–1000 Splitter, danach blass sichtbar). Deck: 15 Karten (höchstens 2 Legendäre, 1 Uralte), gezogen werden 7 (4×4: 8) zufällig daraus; Sammlung ist der Deckbau (Klick rein/raus, Rechtsklick verwirft, SPEICHERN nur bei gültigem Deck, Zähler DECK 12/15 · Legendär 1/2 · Uralt 0/1); kleine Sammlungen spielen mit allem. Erfahrung nur im Flug: Sieg 100, Remis 50, Niederlage 30, je Kette (3+ Karten gedreht) 20, alle Felder 50, Boss +300; Stufe 1–30 (500 + 250 je Stufe), je Stufe ein Talentpunkt. TALENTE (neuer Knopf unten): drei Äste – Glück (Holoschimmer, Wirtsduft bis 5 % Legendäre, Ruf: Einladungen länger und 2 am Tag, Abschluss Goldenes Händchen), Hand (Neu mischen, Weitsicht: 8 ziehen 1 ablegen, Anstoß: du wählst wer beginnt, Spürsinn: verdeckte Boss-Karten sehen, Abschluss Lieblingskarte immer auf der Hand – Alt-Klick in der Sammlung), Händler (Feilschen bis −20 %, Zerleger bis +100 % Splitter für Doppelte, Neugier: einmal am Tag gratis ansehen, Abschluss Stammkunde: täglich ein Mini-Booster gratis); Abschluss eines Asts nach 8 Punkten darin (Hand-Ast: nach allen 6); UMSKILLEN 2000 Splitter (zweimal klicken). Test: /tavernenzauber test booster | groß | legendär | xp <n> (Ben 04.12.)
- Greifzeit – Rätsel 0.13.0, neues Spiel GRABRÄUBER VON AHN'QIRAJ (docs/Grabraeuber.md): isometrisches Labyrinth in Zügen, 6. Reiter „Grab“, Menü-Eintrag, /grab oder /raetsel grab. Nur Maus: Klick aufs Nachbarfeld = Schritt, auf ein entferntes Feld = Weg (Vorschau beim Drüberfahren, hält an, sobald ein Gegner in Sicht kommt), Klick auf dich = warten, Rechtsklick oder ZURÜCK = Zug zurück (beliebig oft), Rechts ziehen = verschieben, Mausrad = Zoom; Figuren gleiten, vordere Wände werden durchsichtig, Laufwege der Gegner als Pfeile (Schalter LAUFWEGE). Elemente: Skarabäus (hin und her, meidet Fackeln), Mumie (folgt bei Sichtlinie), Anubisath-Wächter (2 Felder geradeaus), Sandwurm (Wirbel, taucht im nächsten Zug auf), Speerfalle im Takt, Treibsand, Steinblock + Druckplatte + Tür, Säule (Deckung), Münze, Truhe, Ausgang. 3 Kapitel (Ruinen, Tempel, C'Thuns Kammer) mit je 3 Leveln, im dritten der Kammer blickt das Auge von C'Thun reihum über Zeilen/Spalten (lila = nächster Blick); 3 Sterne je Level (Ausgang · alle Münzen · Zugvorgabe), je neuer Stern 50 Splitter für den Tavernenzauber, Kapitel geschafft = fehlende Ahn'Qiraj-Karte als Holo; Tägliches Grab (Labyrinth aus dem Tagessamen, für alle gleich, 200 Splitter einmal am Tag, Rangliste der Gruppe per Addon-Nachricht). Bilder: Kacheln aus der Übergabe, Figuren von Ben freigestellt (Schatzjäger = Spieler, Murloc = Skarabäus, Naga = Anubisath, Tentakel = Sandwurm, Münze, Truhe, Hydra = Auge-Platzhalter); Mumie und Fackel noch Kreise mit Buchstaben. Prüfbefehle: /grab loese (Breitensuche, spielt die Lösung vor), /grab alle (alle Level offen). Braucht einen Neustart des Spiels (neue Dateien) (Ben 04.12.)

## Paket v1.57 (Mondhain 0.69.7, Multibox 0.8.2)
- Buff-Knopf (Multibox) kann nicht mehr verschwinden: keine Automatik nach Klasse mehr, kein Ausschalter mehr im Rechtsklick-Fenster; an/aus und „in die Bildmitte holen“ jetzt im Mondhain-Menü unter Stärkungen; einmalig für alle wieder eingeschaltet (bei Steve war er weg) (Ben 04.12.)

## Paket v1.56 (Mondhain 0.69.6, How to Quest 0.13.1, Greifzeit – Rätsel 0.12.0)
- Tavernenzauber, Nachtrag Paket 3 (docs/Tavernenzauber-Paket3-Nachtrag.md): Starterdeck nur grau/grün; einmaliger Neustart der Sammlung für alle (Flag duell3) – Sammlung, Holo und Tageszähler neu, Splitter bleiben, wer Karten hatte bekommt den Drachenwelpling als Holo mit Veteranensiegel (statt Auge von C'Thun); C'Thun ohne alle 9 Ahn'Qiraj wird entfernt; Tag beginnt um 4 Uhr, Kartenwahl bei Sieg 1, 2, 3 und 10, 20, 30, 40, 50 des Tages (höchstens 8), sonst +2 Splitter, Anzeige „Heute: 17 Siege · nächste Karte bei 20 · 5/8 Karten“; Legendäre: nur Onyxia, Ragnaros, König Mosh kaufbar (2500 Splitter), die anderen fünf hat ein Wirt im Flug mit 3 % dabei (angesagt, Karte sichtbar, bei Sieg deine – auch über dem Tagesdeckel, doppelt = 200 Splitter); normale Wirte spielen Grundregeln, neue Option „Wilde Regeln“ (Sammlung oder /tavernenzauber wild): 1–2 zufällige Regeln je Spiel, +2 Splitter pro Sieg. Booster gibt es noch nicht (Ben 04.12.)
- Tavernenzauber, Paket 4 (docs/Tavernenzauber-Paket4.md): seltene Bosse aus 14 Instanzen (VanCleef bis Skeram) – Spiel in der Instanz öffnen = Einladung mit Siegel (7 Tage, höchstens 1 neue pro Boss und Tag), im nächsten Flug unter HERAUSFORDERN mit Goldrahmen; feste Regelsets, starke Decks, KI immer höchste Stufe, Legendäre zu 6 %; große Bosse (Schwarzfelstiefen, Stratholme, Scholomance, Schwarzfelsspitze, Ahn'Qiraj) auf 4×4 mit 8 Karten je Seite (8. Platz der festen Hand), Fenster wächst auf 1150 × 780, 2–3 Elementfelder; Sieg = Kartenwahl aus dem Bossdeck (zählt nicht zum Deckel) + 50 Splitter; Gästebuch in der Sammlung (Schatten / Siegel / besiegt); Auftritt mit großem Porträt, Goldschimmer und Ton; /tavernenzauber ort zeigt Instanzname + ID. Signaturkarten noch nicht drin – Vorschlag in docs/Tavernenzauber-Signaturkarten-Vorschlag.md (Ben 04.12.)
- Greifzeit – Rätsel 0.12.0, Tavernenzauber 2.0 (erstes Paket nach docs/Tavernenzauber-2.0.md): 60 Karten in 6 Familien (Wildtiere, Drachkin, Untote, Elementare, Dämonen/Götzen, Mechanik) + 8 Legendäre, Seltenheiten grau/grün/blau/lila/legendär mit Wertebudget; Wirte mit Themendecks je nach überflogener Zone (Farley, Gryshka, Skindle, Kultist Norman, Belm, Saelienne), jeder mit Hausregel (Offen, Verdeckt, Gleich, Kette, Sturz); 1–2 Elementfelder (Feuer/Frost/Natur, ±1); 7 Paare mit Kettensymbol und Tooltip, blaue Karten mit Rudel-Bonus; Beute nur im Flug: 1 aus 3 verdeckten Karten, höchstens 3 neue am Tag, Doppelte = 4 Splitter, 10 Splitter = Holo, 40 = Legendäre; Neustarts pro Flug 1 (ab 2 Min. 2), Aufgeben = Niederlage; nach jedem Duell kommt der nächste Gegner von selbst; Stufe steigt alle 5 Siege; kompletter Reset mit 10 Starterkarten, alte Sammler bekommen Nr. 69 als Holo mit Veteranensiegel (seit Paket 2: Auge von C'Thun); Regelfenster neu, geht nach dem Update einmal auf. Grafik aus der Übergabe (Media/Tavernenzauber): Kartenrahmen je Seltenheit mit Werte-Medaillons, Familien- und Elementsymbole, Tisch, Felder und Elementfelder, Hausregel-Schild, Porträtringe, Rückseite, Banner Sieg/Niederlage, Veteranensiegel, Schloss für Legendäre; Holo-Karten mit Folie und Funkeln, mit 3D-Figur (dreht sich, Zusatzanimation alle 8–12 s, Angriff beim Legen, Treffer beim Umdrehen; 68 von 70 Karten mit Figur (Bosse und Anführer, Liste docs/Tavernenzauber-Figuren.md), Figur per DisplayID oder NPC-ID; im Spiel nachtragen: Kreatur ins Ziel, /tavernenzauber modell <Karte> (wird gespeichert); /tavernenzauber ohne listet Karten ohne Figur, Liste auch in docs/Tavernenzauber-Figuren.md; Prüfansicht /tavernenzauber modelle). Später: Bossmodus 4×4, weitere Fähigkeiten (Ben 03.12.)
- Tavernenzauber, Paket 2 (docs/Tavernenzauber-CThun.md): die 9 Karten ohne Figur sind jetzt die Familie Ahn'Qiraj (Skeram, Sartura, Fankriss, Viscidus, Huhuran, Ouro, Vek'lor, Vek'nilash, Auge von C'Thun), gleiche Nummern, Besitz bleibt; Lila-Duo Zwillingsimperatoren (+1, drehen benachbart gemeinsam); C'Thun (uralt, A/A/A/A) kommt, sobald alle 9 Ahn'Qiraj gesammelt sind („Das Flüstern beginnt …“), wird mit 3 eigenen Ahn'Qiraj auf dem Feld beschworen (Bildschirm dunkel, rotes Auge, Figur pulsiert), einmal pro Spiel, nie Beute; Hand 7 statt 5 in zwei Spalten, Wirt zieht 7, kann eine Seite nichts legen, zieht die andere weiter; KI dreht bevorzugt Ahn'Qiraj, wenn du C'Thun hältst; Sammlung nach Familien in Reihen; Veteranen behalten Nr. 69 als Holo mit Siegel (Ben 03.12.)
- Tavernenzauber für Dummies: Comic-Anleitung in 11 Bildern (Wirt Farley erklärt in Sprechblasen, Kultist Norman flüstert über C'Thun), geht beim ersten Spiel von selbst auf, später Knopf ANLEITUNG oder /tavernenzauber anleitung (Ben 03.12.)
- Tavernenzauber Spieler-Duell: Spieler ins Ziel und HERAUSFORDERN (oder /tavernenzauber duell <Name>), der andere bekommt eine Annehmen/Ablehnen-Abfrage; beide spielen mit ihren eigenen Sammlungen, Züge laufen per Addon-Nachricht, Aufgeben geht, keine Beute, eigene Bilanz; beide brauchen Greifzeit – Rätsel (Ben 03.12.)
- Tavernenzauber größer: Fenster 900 × 640, Spielfeld 140 px (Karte füllt das Feld), Handkarten 88 px in 2 Spalten (4 + 3) ohne Überlappung, Zahlen 16 pt (auf dem Feld 20 pt) mit dunkler Kontur; Größe per Strg + Mausrad (0,7–1,5), Rechtsklick auf den Titel setzt zurück, wird mit der Position gespeichert; nach dem Update einmal mittig. ANLEITUNG meldet, wenn die neue Datei noch nicht geladen ist (Ben 04.12.)
- Tavernenzauber: Karten auch per Ziehen & Ablegen aufs Feld (Klicken geht weiter); hängt der Zug des Wirts, bekommst du den Zug zurück; Fehler beim Spielen erscheinen kurz im Chat und in BugSack (Ben 04.12.)
- How to Quest 0.13.1: Navi-Fenster verschwand beim Größe-Ziehen – behoben, Breite höchstens 520, Rechtsklick auf den Ziehgriff setzt die Größe zurück; Details im CHANGELOG von How to Quest (Ben 03.12.)
- Post-Sammler: Schließen-Kreuz (weg bis zum nächsten Öffnen des Briefkastens, Knopf „Post-Sammler“ holt ihn zurück), Fenster verschiebbar (Lage bleibt gespeichert, Rechtsklick auf den Rand = Standardplatz); ist ein Brief offen, rückt er neben den Brief, damit „Zurücksenden“ frei bleibt (Ben 03.12.)

## Paket v1.55 (Mondhain 0.69.5, Saurier-Alarm 0.4.0, Greifzeit – Rätsel 0.11.0)
- Post-Adressbuch: Twinks mit Vor- und Nachnamen (Forever), Post kommt beim richtigen Charakter an; alte Einträge nur mit Vornamen sind markiert und werden beim nächsten Einloggen des Twinks ersetzt (Ben 03.12.)
- Saurier-Alarm 0.4.0: Trockenroute – Rundweg ohne Wasser (kein Absitzen), alter Ring ging an 4 Stellen durchs Wasser; alte Route per Umschalt-Klick/„/saurier route schnell“; Details im CHANGELOG von Saurier-Alarm (Ben 03.12.)
- Greifzeit – Rätsel 0.11.0, „Wo ist das?“: Fenster deutlich größer (550×700 statt 330×540), Kontinentkarte 520×330 statt 300×200, Ausschnitt 520 breit; Karte mit Mausrad zoombar bis 8-fach (zur Maus hin), Ziehen verschiebt, kurzer Klick = Tipp; Knöpfe +, -, 1× oben rechts; jede Runde startet wieder mit der ganzen Karte (Ben 03.12.)

## Paket v1.54 (Mondhain 0.69.4, Saurier-Alarm 0.3.0)
- Saurier-Alarm 0.3.0: Spawn-Karte – jedes Tier zählt einmal, Stellen auf der Weltkarte (Größe = Anzahl, Tooltip mit Zeiten, Zeitraum 30 Min./Heute/Alles), Punkte auf der Minikarte, Fremdkills, beste Stellen im Fenster; Details im CHANGELOG von Saurier-Alarm (Ben 03.12.)
- Änderungsprotokoll aufgeräumt: Eintrag v1.53 nachgetragen; To-Do „Artefaktwaffen Krieger/Hexenmeister – Bilder von Gemini“ gestrichen, die Bilder liegen bei (Ben 03.12.)

## Paket v1.53 (Mondhain 0.69.3, Saurier-Alarm 0.2.0)
- Saurier-Alarm 0.2.0: Einstellungsfenster, Weltkarte Un'Goro mit sieben Gebieten und Rundweg, eigene Sichtungen, Respawn-Messung, Laufroute über Shortest Path (Ben 03.12.)

## Paket v1.52 (Mondhain 0.69.2, Saurier-Alarm 0.1.0 neu)
- Lagerfeuer-Knopf verschieben: Umschalt + Ziehen (jederzeit) oder Ziehen im Bearbeitungsmodus (/mh verschieben); im Bearbeitungsmodus immer sichtbar (Ben 03.12.)

## Paket v1.51 (Mondhain 0.69.1, Greifzeit – Rätsel 0.10.0)
- Greifzeit – Rätsel 0.10.0 (Ben 03.12., „etwas, das den Kopf nicht so anstrengt“): Memory, Mondbrunnen und Wappenmalerei raus. Neu: „Wo ist das?“ (Kartenausschnitt ohne Namen, auf der Kontinentkarte tippen, Entfernung und Punkte, 5 Runden, Tagesrätsel, optional nur bekannte Zonen), „Murlocs hauen“ (9 Löcher, goldener Murloc +5, Gnom –2, 45 s oder ENTSPANNT ohne Uhr), „Gnomengarten“ (9 Beete, 4 Sorten, wächst mit der Zeit und bei jedem Flug, gießen beschleunigt, selten golden, Erntebuch). Runenschloss und Tavernenzauber bleiben; Reiterleiste entsprechend.
- Lagerfeuer-Knopf: eigenes Feuer wird erkannt über den Zauber des Gegenstands „Einfaches Lagerfeuerset“ (279981 ist die Gegenstands-ID, kein Zauber) oder am Zaubernamen; Symbol = Symbol des Lagerfeuersets, Ruhezeit nach dem Einloggen 30 s, Wächter: wer den Knopf ohne Grund einblendet, wird protokolliert und der Knopf wieder versteckt (Ben 03.12.)

## Paket v1.50 (Mondhain 0.69.0, How to Quest 0.13.0, Greifzeit – Rätsel 0.9.0)
- Greifzeit – Rätsel 0.9.0: neues Rätsel Wappenmalerei (Nonogramm 10×10, Malen nach Zahlen; fertiges Bild = Wappen der überflogenen Zone, kommt ins Album; Tagesrätsel; Album-Ansicht); Reiter-Leiste über jedem Rätselfenster zum Wechseln zwischen den Spielen (Ben 03.12.)
- Lagerfeuer-Knopf neu und schlicht: erscheint nur, wenn „Lagerfeuer in der Nähe“ neu auftaucht (vorher nicht da) oder du selbst ein Feuer stellst; 15 s Ruhe nach Einloggen/Zonenwechsel (dort kommen Buffs verspätet); 90 s sichtbar; weggeklickt bis du das Feuer verlässt (max. 10 Min.); /mh lagerfeuer zeigt die letzten Ereignisse (Ben 03.12.)

## Paket v1.49 (How to Quest 0.12.1, Greifzeit – Rätsel 0.8.1, Mondhain 0.68.4)
- Tavernenzauber: Handkarten überlappen nicht mehr (untere Zahl war verdeckt), Zahlen sitzen nicht mehr auf Rahmen/Band (Ben 03.12.)

## Paket v1.48 (Greifzeit – Rätsel 0.8.0, Mondhain 0.68.3)
- Tavernenzauber: neues Kartendesign (Rahmen in Stufenfarbe, Goldrand, Werte an den vier Rändern, Besitzerband), Hologrammkarten (wandernder Lichtstreif + Regenbogen; Wirt spielt manchmal Holo, Sieg bringt Holo), Regelwerk-Seite (Knopf REGELN) mit Beispiel, Kurzregel beim ersten Spiel, Holo-Zähler in der Sammlung (Ben 02.12.)

## Paket v1.47 (Mondhain 0.68.2, How to Quest 0.12.0, Multibox 0.8.1)
- Multibox „Buffs verteilen“: Gabe der Wildnis (und Gebet der Seelenstärke, Arkane Brillanz) wählbar; Gruppen- und Einzelversion zählen füreinander (Ben 02.12.)
- Fernsteuerung (Multibox): Maus über „Fehlende Quests hier“ zeigt, welche Quests dem Mitläufer fehlen und warum (Log voll / Stufe zu niedrig / noch nicht geteilt oder Vorquest fehlt) (Ben 02.12.)

## Paket v1.45 (Mondhain 0.68.1, How to Quest 0.11.0, Greifzeit – Rätsel 0.7.1)
- Tavernenzauber: Geräusche beim Karte wählen, legen, schnappen, Sieg, Niederlage und Unentschieden (Ben 02.12.)
- How to Quest: Rundreise im neuen Look (siehe dortiges Änderungsprotokoll)

## Paket v1.44 (Mondhain 0.68.0, How to Quest 0.10.1)
- Vorratsleiste: bis zu 12 Fächer (3 Reihen à 4, vorher 8); wer den alten Standard 8 hatte, bekommt 12 (Ben 02.12.)
- Schlafsack-Uhr: Fenster größer, Text mit mehr Abstand (Ben 02.12.)
- Gruppen-/Schlachtzugsfenster: alle Knöpfe werden vorab angelegt (wie ElvUI) – im Kampf eingeladene Mitspieler erscheinen sofort (Ben 02.12.)
- Lagerfeuer-Knopf: poppt auf, wenn ein Feuer in Reichweite kommt (neuer „in der Nähe“-Buff), verschwindet nach 90 s ohne Nutzen von selbst; Wegklicken gilt nur für dieses Feuer, am nächsten kommt er wieder; eigenes Feuer stellen zeigt ihn sofort; beim Einloggen/Reload/Zonenwechsel kommt er nicht (Ben 02.12.)

## Paket v1.43 (Mondhain 0.67.0, How to Quest 0.10.0)
- Chat: Maus über einen Namen zeigt Stufe und Gilde (aus Gilde, Freunden, Gruppe und gesehenen Spielern, die Mondhain sich merkt) (Ben 02.12.)

## Paket v1.42 (Mondhain 0.66.0, How to Quest 0.9.2, Greifzeit – Rätsel 0.7.0)
- Gruppenfenster: fehlendes Mal der Wildnis als Symbol mit rotem Rahmen und roter Tönung statt farbigem Kästchen (Ben 02.12.)
- Tavernenzauber: Wirt-Hand passend zur eigenen Stärke, Schwierigkeit steigt mit Siegen/sinkt mit Niederlagen, Wirt spielt nicht immer den besten Zug, keine doppelten Karten; Bilder ohne Farbschleier (Ben 02.12.)

## Paket v1.41 (Mondhain 0.65.0, Greifzeit – Rätsel 0.6.0, Lagerfeuergeschichten 0.1.0 neu)
- Tavernenzauber: Sammlung mit allen 30 Karten, feste Hand, Porträts für dich und den Wirt (Ben 02.12.)
- Neues Addon Lagerfeuergeschichten (Ben 02.12.)
- Schlafsack-Uhr: „Voll!“ erst, wenn „Gut erholt“ bei 3 Stapeln auch aufgefrischt wurde – grundsätzlich, egal wie viel Restlaufzeit war; bis dahin „Frischt auf …“ (Ben 02.12.)
- Lagerfeuer-Knopf: Mondhain-Holzrahmen statt Extra-Knopf-Rahmen, Symbol vom Zauber „Lagerfeuer“ (279981) (Ben 02.12.)

## Paket v1.40 (Mondhain 0.64.0)
- Post-Adressbuch: beim Versenden Liste rechts am Postfenster mit Zuletzt/Twinks/Freunden/Gilde + Suchfeld, Klick trägt den Empfänger ein (Ben 02.12.)

## Paket v1.39 (Mondhain 0.63.0, How to Quest 0.9.1, Greifzeit 1.22.0, Greifzeit – Rätsel 0.5.0 neu)
- Post-Sammler mit Reitern Alle/Leder/Kräuter/Erz/Stoff/Bauteile, Schieberegler, Layout ohne Überstände (Ben 02.12.)
- Kürschner-Tagebuch: erkennt den Beruf auch am Namen (Ben 01.12.)
- Flugrätsel als neues Addon Greifzeit_Raetsel; Greifzeit in der Addon-Liste an der Minimap

## Paket v1.38 (Mondhain 0.62.0, How to Quest 0.9.0, Multibox 0.8.0, Greifzeit 1.21.0)
- Optionen: Farbstimmung und Mittelstück als Auswahlliste statt Durchklicken; Gewänder unter eigener Überschrift (Ben 01.12.)

## Paket v1.37 (Mondhain 0.61.0, How to Quest 0.8.0)
- Lagerfeuer-Knopf prüft zusätzlich alle 2 s selbst nach – blieb stehen, weil das Verschwinden des „in der Nähe“-Buffs nicht zuverlässig gemeldet wurde (Ben 01.12.)

## Paket v1.36 (Mondhain 0.60.0, How to Quest 0.7.1)
- Lagerfeuer-Knopf verschwindet, sobald der Lagerfeuer-Bonus aktiv ist; Rechtsklick blendet ihn für dieses Feuer aus; /mh lagerfeuer zeigt den Zustand, /mh lagerfeuer aus|an schaltet ihn ab/an (Ben 01.12.)

## Paket v1.35 (Mondhain 0.59.0, Multibox 0.7.3)
- Lagerfeuer-Knopf: blieb stehen, wenn von Hand der Lagerfeuer-Bonus (1229451) eingetragen war – alte Einträge werden verworfen, Bonus/Sitzen/Violette Flammen zählen nie als „in der Nähe“ (Ben 01.12.)

## Paket v1.34 (Mondhain 0.58.0, Multibox 0.7.2)
- Zielfenster: Markierungsknöpfe doppelt so groß (40 px), gesetztes Symbol mit gefülltem Akzent-Hintergrund (Ben 01.12.)
- Zielfenster: vier Markierungsknöpfe unten links (Totenkopf, Kreuz, Quadrat, Mond) – Mob anklicken, Symbol klicken, nochmal = entfernen; geht im Kampf; gesetztes Symbol leuchtet in der Akzentfarbe (Ben 01.12.)
- Markierungsleiste standardmäßig aus (Bodenmarkierungen über die Schlachtzugsteuerung); im Menü wieder einschaltbar (Ben 01.12.)

## Paket v1.33 (Mondhain 0.57.0, Multibox 0.7.1)
- Lagerfeuer-Knopf: Buffs fest eingetragen – „Lagerfeuer in der Nähe“ (1283391) zeigt ihn, „Einladendes Lagerfeuer“ (1229739, beim Sitzen) blendet ihn aus (Ben 01.12.)
- Mondhain-Tafel (ns.SkinPanel, auch für Zusatz-Addons): dunkle Rindenmaserung aus dem Gewand, Gewand-Rahmen, Überschrift in Akzentfarbe mit auslaufender Linie, Knöpfe mit warmem Rand und Akzent-Schimmer; genutzt von Schlachtzugsteuerung (Kopfzeile, Fenster, Knöpfe, Markierungsleiste), Multibox-Leiste, Lasche und Fernsteuerung (Ben 01.12.: „mehr Mondhain“)
- Anmeldemeldung zeigt die Paket-Version („geladen (Paket v1.33)“)

## Paket v1.32 (Mondhain 0.56.0, Multibox 0.7.0)
- Markierungsleiste (Zielsymbole) ist jetzt auch ohne Gruppe sichtbar (abschaltbar im Menü: „auch ohne Gruppe zeigen“) (Ben 01.12.)
- Neu: Lagerfeuer-Knopf – großer Knopf (Extra-Aktionsknopf-Stil) erscheint, solange ein Lagerfeuer in der Nähe ist; Klick = hinsetzen; verschwindet beim Sitzen/Weggehen; /mh lagerfeuer ID trägt die Zauber-ID des „in der Nähe“-Buffs ein (Ben 01.12.)
- Schlachtzugsteuerung: Rahmen und Akzent im Mondhain-Gewand; Kopfzeile mit gedrückter rechter Maustaste verschiebbar (Ben 01.12.)
- Multibox mit Mondhain: Leiste, Lasche und Fernsteuerung im Gewand-Rahmen (Ben 01.12.)

## Paket v1.31 (Mondhain 0.55.0, Multibox 0.6.0, Gewand Schurke 0.4.0)
- Gewand Schurke 0.4.0: Artefaktwaffen je Spezialisierung – Paar beim Stufenaufstieg, einzelne Klinge an der Spitze des EP-Bands (Ben 01.12.)
- Neu: Kürschner-Tagebuch im Berufefenster (K) unter dem Kürschnerei-Balken – Tiere gehäutet (gesamt/heute) und die drei häufigsten Ausbeuten; Maus drüber zeigt die ganze Liste und die häufigsten Tiere; je Charakter (Ben 01.12.)
- Questliste: Rechtsklick auf eine Gebietsüberschrift → „Alle Quests mit Gruppe teilen“; im Quest-Rechtsklickmenü „Alle aus <Zone> teilen“. Geteilt wird eine nach der anderen – nach jeder Quest wartet Mondhain, bis alle geantwortet haben (angenommen, abgelehnt, Log voll …, höchstens 10 s) (Ben 01.12.: „geht zu schnell“, Dungeon-Quests)
- Multibox-Fernsteuerung: neben „Quests dieser Zone teilen“ ein ▾ – Zone/Instanz aus dem Questlog wählen, mit Anzahl der Quests, die dem Mitläufer fehlen; Teilen nutzt das neue Warten
- Gruppenfenster (Vorab -02, Ben 01.12.): Mal der Wildnis erscheint nur noch, wenn es FEHLT (Gift der Wildnis zählt mit; nicht bei Toten/Offline); Dornen-Kästchen entfernt; Schrift in den Fenstern kleiner; Schwächungen in der Gruppe rechts neben dem Rahmen (Schlachtzug innen, links vom Nachwachsen-Kästchen); Name rückt neben das Kästchen oben links; Lagerfeuer-„Bonus EP“ und Stinky werden auch im Container ausgefiltert; Bann-Schleier deutlich schwächer (Rand bleibt)
- Gruppenfenster: Schutz-Cooldowns (Baumrinde, Gottesschild, Göttlicher Schutz, Segen des Schutzes, Schildwall, Letztes Gefecht, Eisblock, Abschreckung, Entrinnen …) mit goldenem Rand – Gruppe links neben dem Rahmen, Schlachtzug mittig; /mh auren ziel listet Stärkungen des Ziels mit Zauber-ID
- Gruppenfenster: HoTs/Stärkungen als ElvUI-Kästchen auch ohne AuraContainer (Ben 01.12.: v1.30 zeigte noch die alten Symbole – der Container wurde offenbar nicht gebaut). Kästchen nach der ElvUI-Forever-Liste an festen Plätzen mit Uhr; im Kampf fragt Mondhain das Spiel nach dem Zaubernamen. /mh auren zeigt, ob der AuraContainer da ist und warum nicht

## Paket v1.30 (Mondhain 0.54.0)
- Wächter: Stärkungen werden zuerst über die Zauber-ID gesucht (das Spiel ordnet zu, klappt auch im Kampf) – Freizaubern erschien im Kampf nicht, weil die Namenssuche dort nichts findet; IDs werden außerhalb des Kampfes aus den Namen gelernt, Freizaubern (16870) ist fest hinterlegt (Ben 01.12.)
- Gruppenfenster mit Blizzards AuraContainer (wie ElvUI in Forever): das Spiel selbst sucht und aktualisiert die Auren – auch im Kampf mit geheimen Werten. HoTs/Stärkungen als farbige Kästchen an festen Plätzen nach der ElvUI-Forever-Liste (Druide: Verjüngung unten links, Nachwachsen unten rechts, Mal oben links, Dornen oben rechts, Anregen Mitte; Paladin: Segen oben links, Auren unten links …; dazu Priester, Schamane, Magier, Jäger, Krieger, Hexenmeister), eigene HoTs nur von dir, Gruppen-Stärkungen von allen; Schwächungen als bis zu 3 Symbole unten rechts mit Typ-Rand; „von mir bannbar“ als farbiger Rand + Schleier. Ohne AuraContainer bleibt das alte Auslesen (Ben 01.12.)

## Paket v1.29 (Mondhain 0.53.0, How to Quest 0.7.0, Multibox 0.5.1)
- Gruppenfenster: im Kampf neu bekommene bannbare Schwächungen wurden nicht markiert – die Auswahl „von mir bannbar“ läuft wieder zuerst über Blizzards Filter (der klappt auch, wenn im Kampf alles geheim ist), danach erst der Typ-Vergleich (Ben 01.12.)
- Gruppenfenster: „Verbesserter Ruhebonus“ (Lagerfeuer, 1229451) zählt nicht mehr als Schwächung – leuchtete beim Paladin dauerhaft blau (Ben 01.12.); Ausnahmeliste für weitere solche Fälle

## Paket v1.28 (Mondhain 0.52.0, Multibox 0.5.0, Gewänder Krieger/Schamane 0.4.0, Priester/Schurke 0.3.0, Hexenmeister 0.2.0)
- Artefaktwaffen (Krieger, Hexenmeister): groß beim Stufenaufstieg (statt Medaillon) und klein an der Spitze des EP-Bands, wo sie mit der Erfahrung mitwandert (Gewand-Felder levelUpWeapons, xpTip)
- Erfahrung: fertige Quests im Log als grauer Schatten vor dem EP-Band – so viel bringt die nächste Abgabe; im Tooltip „Fertige Quests (n): +x EP“ und ob es für die nächste Stufe reicht (Ben 01.12.)
- Gewänder Krieger und Hexenmeister: Erfahrung und Ruf wie beim Druiden rechts über dem Questlog (keine Waffe mehr über den Leisten); nur der Paladin behält sein Schwert in der Mitte (Steves Wunsch)
- Spielerfenster: allein (ohne Gruppe) bekommt es bei einer bannbaren Schwächung auf dir den farbigen Rand wie im Gruppenfenster; in der Gruppe übernimmt das Gruppenfenster (Ben 01.12.)
- Gruppenfenster: bannbares Gift beim Druiden wurde nicht markiert – „Verderbnis entfernen“ (2782) entfernt in Forever Fluch UND Gift, war nur als Fluch eingetragen; neuere Bannzauber ergänzt (Toxine reinigen, Geist läutern, Krankheit läutern …). Die Prüfung läuft jetzt über alle Schwächungen und fragt je Aura nach (lesbarer Typ oder im Kampf Blizzards Filter „von mir bannbar“) statt nur über den RAID-Filter
- Gruppenfenster: alle Schwächungen sichtbar (bis zu 3 Symbole unten rechts mit Uhr und Stapeln) – auch Gift/Krankheit, die du nicht bannen kannst, und im Kampf (Werte gehen geheim direkt an die Bildteile wie bei ElvUI/HealBot). Bisher zeigte das Fenster nur, was du selbst bannen kannst (Ben 01.12.)

## Paket v1.27 (How to Quest 0.6.0, Multibox 0.4.3)
- siehe How to Quest und Multibox: Meine Quests nur in diesem Gebiet, Warnung bei vollem Questlog, Einladungen nur von Multibox-Partnern automatisch annehmen

## Paket v1.26 (Mondhain 0.51.0, How to Quest 0.5.1, Multibox 0.4.2, Krieger/Schamane 0.3.0, Priester/Schurke 0.2.0, neu: Hexenmeister 0.1.0)
- Multibox 0.4.2: nur der Anführer teilt Quests automatisch, der Mitläufer nie (Ben 01.12.: Ping-Pong); How to Quest teilt eine gerade von einem Spieler geteilte Quest nicht zurück und hält sich beim Multiboxen ganz raus
- Paket kleiner: ungenutzte Bilder entfernt, Artefaktwaffen halbe Größe
- Multibox 0.4.1: Mitläufer wurde trotz Funkverbindung nicht gefunden – Namensvergleich mit Gruppenmitglied robust (Leerzeichen, Realm, Groß/klein); mit nur einem Mitspieler ist er es automatisch
- Multibox: Anführer ist, wer die Krone hat (Gruppenleiter); alle anderen sind Mitläufer. Der Haken an der Leiste schaltet nur noch die Tasten 1–4 um (Ben 01.12.: beide meldeten sich als Anführer). How to Quest übernimmt einen gesendeten Plan sofort, wenn er vom Gruppenleiter kommt
- Schamane ohne Hammer über den Leisten: Erfahrung als Blitzband, Ruf als zweites Band im Aufbau wie beim Druiden (Ben 01.12.: „meh“); Totempfähle bleiben
- Krieger: Artefaktwaffe je Spezialisierung über den Leisten – Waffen Strom'kar, Furor Kriegsschwerter der Valarjar, Schutz Schuppe des Erdwächters mit Schuppenschwert (Bilder aus Bens Gemini-Blatt)
- Neu: Gewand Hexenmeister 0.1.0 – Dunkles Sanktum (Obsidianbalken mit Teufelsrunen, Knochenkette, Teufelsfeuer-Band, Obelisken mit Dämonenschädel, violette Banner, Hörnerrahmen), Seelensplitter für den Ruf, Artefaktwaffen je Spezialisierung (Ulthalesh, Schädel der Man'ari, Zepter des Sargeras)
- Zauberleiste wieder wie beim Druiden im Aufbau (nur der Paladin zaubert über dem Spielerfenster) – Krieger, Schamane, Priester, Schurke (Ben 01.12.)
- Priester und Schurke ohne Extra-Stück über den Leisten: Erfahrung und Ruf laufen wie beim Druiden als leuchtende Bänder im Aufbau mit (Lichtband bzw. Giftschnur) – „aus einem Guss“ (Ben 01.12.)
- Schlachtzugsteuerung: im Kampf umschaltbar gemacht – in Forever fehlten die sicheren Methoden (SetFrameRef), weil mit BackdropTemplate nur dessen OnLoad lief; werden jetzt nachgerüstet (Fehler RaidTools.lua:340)
- Gewand-Rahmen: Ecken lassen sich pro Gewand kleiner zeichnen (frameSize) – Krieger-Stacheln lagen über der Lebenszahl (Ben 01.12.)
- Artefaktwaffen: ein Gewand darf je Spezialisierung eine eigene Waffe über den Leisten haben (glass.swords), Wechsel der Talente tauscht sie aus
- Multibox: „Fehler (Leiste): Wrong object type for function“ behoben – die Abklingzeit-Uhren der Zauberfolge hingen an einem Bild statt an einem Rahmen; dadurch fehlte auch die Folgen-Anzeige über der Leiste

## Paket v1.25 (Mondhain 0.50.0, How to Quest 0.5.0, Multibox 0.4.0, Gewänder Krieger/Schamane 0.2.0, neu: Priester 0.1.0, Schurke 0.1.0)
- Wandeltasten gehören jetzt dem Charakter (ein neuer Charakter startet ohne die Druiden-Wandeltasten; bisherige bekommt der erste Druide)
- Tastaturbelegung: Mondhain nutzt die Belegung des Spiels selbst – fremde Spieler behalten ihre eigene, Bens Charaktere teilen seine (Spieleinstellung „kontoweit“)
- Gewänder mit eigener Bauweise: Krieger (Kriegslager), Schamane (Totemlager), neu Priester (Kapelle) und Schurke (Diebesgasse) – Balken, Leiste, Lichtband, Pfähle mit Kappe, Banner, Rahmen, Meilensteine, Waffe über den Leisten und Ruf-Reihe aus Bens Gemini-Blättern
- Gewand-Schnittstelle: arch.noBase (Pfahl ohne gespiegelten Fuß), arch.base (eigener Fuß)
- Schlachtzugsteuerung: Fenster wird erst gezeigt, wenn es fertig gebaut ist; Bau in Schritten, jeder Fehler steht mit Stelle im Chat (Ben: Fenster stand beim Einloggen offen, auch allein – Bau brach vorher ab); „in Gruppe“ heißt jetzt: mindestens ein Mitspieler
- Multibox 0.3.6: Fehlermeldungen beim Aufbau mit Stelle im Code
- Schlachtzugsteuerung: Lasche bleibt immer sichtbar (Kopfzeile mit [+]/[-]), das Fenster klappt darunter auf und zu; im Kampf schaltet der geschützte Code, außerhalb der normale – nie beide; Rechtsklick aufs Fenster klappt ein; klappt das Umschalten nicht, steht der Grund im Chat

## Paket v1.24 (Mondhain 0.49.0, How to Quest 0.4.0, neu: Gewand Krieger 0.1.0, Gewand Schamane 0.1.0)
- Schlachtzugsteuerung ließ sich nicht mehr schließen: das Fenster ist jetzt selbst geschützt (der sichere Umschalter darf es im Kampf ausblenden), außerhalb des Kampfes zusätzlich normaler Umschalter
- Einstellungen je Charakter: Wächter-Liste, alter Wächter, Vorratsleiste, Mouseover-Plätze und das Gewand gehören jetzt dem Charakter. Ein neuer Charakter startet leer (keine Dornen/Mal der Wildnis beim Krieger), Fensterplätze bleiben für alle gleich. Die bisherigen Einstellungen übernimmt der erste Druide oder Paladin, der sich anmeldet
- /mh charaktere zeigt alle Charaktere, /mh charakter Name übernimmt dessen Einstellungen (dann /reload)
- Gewand-Schnittstelle: Waffe über den Leisten darf eine eigene Lichtfarbe haben (swordGlowColor)

## Paket v1.23 (Mondhain 0.48.0, How to Quest 0.3.0, Multibox 0.3.5)
- Schlachtzugsteuerung lässt sich jetzt auch im Kampf öffnen und schließen (sicherer Umschalter)
- Einheiten- und Gruppenfenster: Auren werden wie bei ElvUI über „Plätze“ gelesen (liefern im Kampf weiter Daten), jede Aura einzeln geschützt – eine unlesbare friert nicht mehr alle ein; Stapelzahl über Blizzards Anzeigetext; Tooltip über die Aura-Kennung
- Vorratsleiste: Zauber lassen sich anheften (aus dem Zauberbuch aufs [+] oder ein Fach ziehen); Umschalt+Rechtsklick auf ein Fach öffnet das Bearbeiten; Whitelist-Gegenstände kommen zuverlässig zurück (eigener Merker für den Neuaufbau, Neuaufbau auch bei jeder Taschenänderung, Sicherheitsprüfung alle 5 s)
- Multibox: Fernsteuerung zeigt Steves Zauberfolge mit Abklingzeit-Uhr (gold = nächster Schritt, weiß = gerade gewirkt); Neustart-Optionen „30 s ohne Tastendruck oder mit Alt“ und „nur mit Alt“
- Mondhain gibt Rahmen und Akzentfarbe an How to Quest weiter (Gewand-Stil)

## Paket v1.22 (Multibox 0.3.4)
- Multibox Zauberfolge (Taste 1): Neustart nach Zeit wählbar – 15, 30 oder 60 s ohne Tastendruck (reset=30 …), statt bei Ziel- oder Kampfwechsel; die Anzeige der Folge springt dann ebenfalls auf den Anfang

## Paket v1.21 (Mondhain 0.47.1)
- Wächter: Procs wie Freizaubern jetzt auch im Kampf – Forever verschlüsselt im Kampf Name und Dauer der Auren, die Antwort auf „Aura mit diesem Namen da?“ zählt jetzt trotzdem als „ist da“; ist sie sicher weg, geht das Symbol aus (Buff-fehlt-Warnungen bleiben im Kampf vorsichtig)

## Paket v1.20 (Multibox 0.3.3, How to Quest 0.2.2)
- Multibox Taste 2: nach dem Aufsitzen folgt der Mitläufer von selbst wieder (vorher drei Tastendrücke); Reittier per Namen statt per /run (Forever sperrt /run); klappt das Wieder-Folgen nicht, kommt einmal ein Hinweis
- Fernsteuerung „Folgen“: Rückmeldung, wenn Forever das Folgen aus der Ferne nicht zulässt

## Paket v1.19 (Multibox 0.3.2)
- Fernsteuerung: Nachrichten mit „;“ statt „|“ getrennt („|“ ist im WoW-Chat ein Steuerzeichen – Verdacht, dass deshalb nichts ankam); in Instanzgruppen über den Instanz-Kanal; /mbx status zeigt jetzt Funk-Diagnose (gesendet/empfangen, letztes Ergebnis, bekannte Partner)

## Paket v1.18 (Multibox 0.3.1)
- Fernsteuerung: Herzschlag – der Mitläufer meldet sich alle 10 s (vorher nur bei Änderungen → Fenster beim Anführer verschwand nach einer Minute); Fenster erscheint in einer Gruppe immer, ohne erkannten Mitläufer mit „warte auf Mitläufer …“

## Paket v1.17 (0.47.0)
- Multibox 0.3.0 – Fernsteuerung: beide Clients funken per Addon-Nachricht. Mitläufer (Multibox-Modus an) nimmt vom Anführer selbst an: Gruppeneinladung, geteilte Quests, Begleitquests, Wiederbelebung, Beschwörung; folgt auf Knopfdruck; meldet Folgen, freie Taschenplätze, Haltbarkeit, offene Beute (falls das Kampflog in Forever erlaubt ist) und seine Questliste. Anführer bekommt das Fenster „Fernsteuerung“ (Folgen, Quests teilen), eine Raidwarnung „… folgt nicht mehr!“ und teilt neue Quests automatisch, wenn sie dem Mitläufer fehlen. Mitläufer bekommt „Da glitzert noch was für dich (n)“. /mbx fern, /mbx status
- Alle Markierungen löschen (8. Anlauf, wie ElvUI): Zielsymbole über Blizzards sichere Knopf-Aktion raidtarget/clear-all (unsichtbarer Helfer MHRCALL, per /click), Bodenmarkierungen wieder /cwm 1–8 (/cwm 0 nimmt Forever nicht an)
- (vorher) Alle Markierungen löschen (7. Anlauf, nach Bens Test): /tm [@player] !1 … !8 holt alle Zielsymbole von den Gegnern auf dich, /tm [@player] 8 schaltet den Totenkopf auf dir wieder ab (/tm 0 nimmt Forever nicht an), /cwm 0 räumt die Bodenmarkierungen
- (vorher) Markierungen löschen (6. Anlauf): Forever hat die Midnight-Sperren – auch /run RemoveRaidTargets() wird geblockt. Knopf nimmt jetzt per /tm die Zielsymbole von Ziel, Fokus, dir und Gruppe und räumt alle Bodenmarkierungen ab (/cwm 0); „alle Zielsymbole“ ist für Addons nicht mehr möglich
- (vorher, geblockt) Alle Markierungen löschen (5. Anlauf): Zielsymbole jetzt über Blizzards RemoveRaidTargets() im Makro des Knopfs (zählt als eigener Klick); Addon-Code darf Symbole in Forever weder lesen noch setzen (ADDON_ACTION_FORBIDDEN)
- (vorher) Forever gibt Addons Zielsymbole nur als „geheime Zahl“ (Vergleich warf Fehler) → keine Direktsuche mehr, alle Symbole werden über dich weggeholt; Rückmeldung bzw. Ursache im Chat
- (vorher) Alle Markierungen löschen (4. Anlauf): Zielsymbole zuerst direkt von sichtbaren Einheiten (Ziel, Fokus, Gruppe und deren Ziele, Namensplaketten), Rest über dich wegholen; Rückmeldung im Chat („x direkt, y über dich“) bzw. die Ursache, wenn Forever es blockt – vorher wurden Fehler still verschluckt
- Questtracker-Kopf auf schmaleren Bildschirmen (Steve, 16:9): statt Überlappen stufenweise schmaler – Suchfeld kürzer, dann „an/ab“ statt „annehmen/abgeben“, dann Zonenname kürzer; Zonenname endet immer vor der Suche

## Paket v1.16 (0.46.0)
- Rundreise/Levelplan ausgelagert in das eigenständige Addon „How to Quest“ (eigener Ordner HowToQuest, Mondhain optional); Mondhains Kartenknopf im Questtracker, Optionen und /mh tour … nutzen es, wenn es geladen ist (alle Rundreise-Einträge unten gelten jetzt für How to Quest)
- Neu: Levelplan (Abschnitt 2) – für die aktuelle Zone alle annehmbaren Quests (Questie: Stufe, Volk, Vorquests; ohne graue und mehr als 4 Stufen über dir; höchste Stufe zuerst, nur so viele wie ins Questlog passen) plus fertige Quests mit Abgabe in der Zone in einer Route; gleicher NPC = ein Stopp („Abgeben: … · Annehmen: …“); angenommene Quests werden abgehakt, neu fertig gewordene automatisch als Abgabe eingefügt. Kartenknopf im Questtracker öffnet jetzt ein Menü (Rundreise / Levelplan / neu berechnen / beenden), /mh levelplan
- Rote Spam-Fehler ausgeblendet: nicht genug Energie/Wut/Mana, Fähigkeit/Zauber/Gegenstand noch nicht bereit, anderer Zauber läuft u. ä.; gesprochene Fehlermeldung und wichtige Meldungen (außer Reichweite, Taschen voll …) bleiben; abschaltbar unter Optionen → Einheiten
- Rundreise: auch Shortest Paths goldener Kompass oben (lag über unserem Pfeil) wird während der Rundreise ausgeblendet – Suche bricht nicht mehr nach dem ersten Fund ab, sucht nach jedem Stoppwechsel erneut
- Richtungspfeil: folgt dem nächsten Wegpunkt von Shortest Path (z. B. Flugmeister), ohne Wegpunkt dem Abgabe-NPC; Entfernung und Richtung über Weltkoordinaten (vorher falscher Maßstab: 950 m statt 1863 m)
- Rundreise: Abstecher – liegt ein späterer Stopp in Laufnähe (~300 m) und der aktuelle deutlich weiter weg, wird nur dieser Stopp vorgezogen (Ben 30.11.: Gadgetzan stand an 2. Stelle hinter Un'Goro); Linksklick auf einen Stopp = als Nächstes anfahren; übrige Reihenfolge bleibt
- Rundreise: Route bleibt fest (Ben 30.11.) – nach /reload/Ausloggen exakt dieselbe Reihenfolge; Abgabe oder Herausnehmen entfernt nur den Stopp, Wieder-Hineinnehmen fügt an der günstigsten Stelle ein; neu gerechnet wird nur über den Knopf „Route neu berechnen“ im Rundreise-Fenster oder den Kartenknopf (jeweils mit Nachfrage)
- Gestaltleiste: der Reisegestalt-Knopf (und seine Taste) nimmt im Wasser automatisch die Wassergestalt ([swimming]-Makro, geht auch im Kampf); abschaltbar unter Optionen → Gestalten
- Rundreise: Questtracker zeigt bei fertigen Quests „in der Rundreise“ / „ausgewählt“ / „herausgenommen“; Rechtsklick-Menü passt sich an (herausnehmen, wieder hineinnehmen, auswählen, starten)
- Optionen → Quests: Abschnitt „Rundreise“ (Richtungspfeil an/aus, Fenster und Pfeil an den Standardplatz)
- Richtungspfeil: Ersatz-Berechnung der Kartengröße, falls Forever C_Map.GetMapWorldSize nicht kennt (Pfeil blieb sonst unsichtbar)
- Richtungspfeil: Fehler im Sekundentakt (Wegpunkt kommt in Forever als einfache Tabelle {x, y} ohne GetXY) behoben; bei einem Fehler schaltet sich der Pfeil jetzt einmal ab und meldet es, statt dauernd Fehler zu werfen
- Rundreise-Fenster: Reiseschritte werden abgehakt (geschaffte automatisch, sonst per Klick); Rechtsklick auf einen Stopp nimmt ihn aus der Rundreise (bleibt bis zum Ende draußen), Rest wird neu sortiert; Tooltips erklären beides
- Richtungspfeil schlanker: nur Pfeil und Entfernung, auf anderem Kontinent unsichtbar
- Ausblenden von Shortest Paths Fenster greift nur noch an Fenstern unter UIParent (traf vorher auch die Markierung in der Spielwelt)
- Rundreise: Richtungspfeil wie TomTom (oben in der Mitte, frei verschiebbar) – zeigt auf den nächsten Wegpunkt von Shortest Path, sonst auf den Abgabe-NPC; grün = richtig, gelb/rot = falsche Richtung, darunter Entfernung und Ziel; /mh pfeil schaltet ihn an/aus
- Rundreise-Fenster: größere Schrift, jederzeit mit der Maus verschiebbar, „→“ (fehlt in der Spielschrift, zeigte ein Kästchen) durch „nach“ ersetzt; Shortest Paths eigenes Reisefenster wird während der Rundreise ausgeblendet (am Text „Halt x von y“ erkannt) und danach wieder gezeigt
- Rundreise-Fenster (an Blizzards Trackerplatz, verschiebbar): „Jetzt“ mit Abgabe-NPC, Quests und den Reiseschritten von Shortest Path (Flug, Schiff, Ruhestein, Laufen, Wartezeit), darunter die weiteren Stopps mit Zeiten; oben Anzahl Quests und Gesamtzeit für alles (inkl. ~15 s je Abgabe); × beendet die Rundreise
- Questpunkte/Rundreise: Questies Zonentabelle wurde mit load() gelesen, das in WoWs Lua 5.1 keinen Text annimmt → Abgabeorte ohne Karte; jetzt loadstring()
- Neu: Kopierfenster – /mh kopieren zeigt die letzten 300 Chatzeilen zum Markieren und Kopieren; Rundreise-Fehler öffnen automatisch einen Bericht (auch /mh tour bericht)
- Neu: Rundreise – fertige Quests in der schnellsten Reihenfolge abgeben. Kartenknopf im Questtracker (neben dem Buch): Linksklick plant und führt los, Rechtsklick beendet; Rechtsklick auf eine fertige Quest = nur ausgewählte mitnehmen; /mh tour, /mh tour stop. Abgabeorte aus Questie, Reisezeiten und Führung (Flug, Schiff, Ruhestein) über Shortest Path Forever, ohne das grob nach Entfernung mit Blizzards Wegpunkt. Mehrere Quests beim selben NPC = ein Stopp, nach jeder Abgabe wird neu sortiert, Liste mit Zeiten im Chat

## Paket v1.15 (0.45.0)
- Stufenaufstieg-Vorschau: „Vorschau (nächster Baum)“ unter Optionen bzw. /mh stufe schaltet bei jedem Aufruf das Zeichen des nächsten Talentbaums durch, /mh stufe 2 zeigt gezielt Baum 2
- Ruckler beim Drehen (Ben 29.11.): Schwungtimer-Spiegel unter dem Spielerrahmen durchsuchten jedes Bild Blizzards Leisten und erzeugten laufend Müll – jetzt gemerkt, Anker nur bei Änderung, kein Müll pro Bild
- Neu: /mh last – zeigt, welche Add-ons wie viel Zeit pro Bild brauchen (Schnitt, Spitze, Bilder über 10/50 ms) und welche Bearbeitungsmodus-Teile keine Mitte haben (Blizzard-Warnung „centerX nil“)
- Greifzeit: Abflug-Lied wurde nicht abgespielt – in der Datei steckte das Cover-Bild als Videospur, die WoW nicht lesen kann; jetzt reine Tonspur
- Wächter: dieselbe Ursache bei den Ansagen „Rasende Regeneration“ und „Freizaubern“ – ebenfalls bereinigt
- Alle Markierungen löschen (3. Anlauf): der Server nahm pro Klick nur das erste /tm an (Stern, Kreis, Stern …) – Zielsymbole jetzt nacheinander mit 0,3 s Pause (knapp 3 s), Bodenmarkierungen wie gehabt per /cwm
- Greifzeit: Flüge ohne Flugkarte (z. B. Mondlichtung → Rut'theran über das Gesprächsmenü) bekommen jetzt den Startort und das wahrscheinlichste Ziel aus den bisherigen Flügen – nach dem ersten aufgezeichneten Flug bekannt statt jedes Mal „unbekannter Flugpunkt“
- Gruppen-/Schlachtzugsfenster: Schlachtzugssymbol oben mittig
- Alle Markierungen löschen: jetzt über /tm [@player] (wie das funktionierende Markieren)
- Neu: Haupttank-Fenster im Schlachtzug – Haupttanks und daneben ihr Ziel (Gesundheit, Symbol), Klick = anvisieren; verschiebbar, abschaltbar unter Gruppe
- Multibox: „Leiste verschieben (Maus)“ im Fenster bzw. /mbx move – Leiste hängt an der Maus, Klick setzt sie ab; Ziehen läuft über einen eigenen Treiber; /mbx buff bzw. Knopf „Buff-Knopf zurückholen“
- Mikromenü (Zahnrad an der Karte): wird nicht mehr versteckt, sondern unsichtbar/unklickbar beiseitegelegt – Blizzards Neu-Anordnen warf dabei hundertfach Fehler (GetScreenQuadrant)
- Tasten/Klicks kamen zeitweise nicht an: eine ausgewählte Schablone aus dem Bearbeitungsmodus hörte weiter auf die Tastatur und verschluckte nach einer Pfeiltaste Eingaben – jetzt nur noch im Bearbeitungsmodus aktiv, beim Sperren und bei Kampfbeginn sofort aus
- Multibox-Leiste und Buff-Knopf hängen jetzt an leeren Haltern (wie die Gruppenfenster) – Verschieben per Griff, Rand, Umschalt+Knopf und Bearbeitungsmodus; Mausrad-Größe wirkt mit
- Buff-Knopf: Sichtbarkeit nach Klasse (Druide, Paladin, Priester, Magier) statt unzuverlässiger Zauber-Erkennung
- Gruppenfenster: Auren zusätzlich alle 0,4 s nachgesehen (kamen zu spät)
- Buff-Knopf verschwand: die Automatik speicherte beim Einloggen (Zauber noch nicht geladen) „aus“ – jetzt nur noch eigene Wahl gespeichert, sonst laufend neu geprüft
- Schlachtzug-Werkzeuge schlank wie ElvUI: dunkle Kästchen mit 1-px-Rand, flache Textknöpfe, kein Holzrahmen; „Alle löschen“ repariert (alle 8 Bodenmarkierungen einzeln, Zielsymbole auch von Gegnern)
- Gruppen-/Schlachtzugsfenster: im Bearbeitungsmodus an den gelben Rändern Breite und Höhe ziehen (links, rechts, oben, unten)
- Gruppen-/Schlachtzugsfenster: Größe per Mausrad im Bearbeitungsmodus wirkt jetzt auf die Fenster selbst (vorher nur auf den unsichtbaren Griff)
- Markierungen repariert: Knöpfe lösen jetzt passend zu „Beim Drücken auslösen“ aus; Ziel per /tm, Boden per /wm (Umschalt), Boden weg per /cwm (Rechtsklick)
- Multibox-Leiste: Verschieben am Griff/Rand/Umschalt+Knopf folgt jetzt direkt der Maus (StartMoving griff in Forever nicht)
- Buff-Knopf: eigene Taste oder Maustaste (z. B. Maus 4/5, Mausrad, mit Alt/Strg/Umschalt) im Fenster „Buffs verteilen“ festlegen; Rechtsklick löscht sie
- Ziel: Klick ins Leere hebt das Ziel auf (statt Esc) – Blizzard-Einstellung „deselectOnClick“, abschaltbar unter Einheiten (dann alter Wert zurück)

## Paket v1.14 (0.44.0)
- Schlafsack-Uhr: sobald „Ausruhen“ (Schlafsack) drauf ist, zählt ein Fenster die Zeit bis „Gut erholt“ 3 % herunter (je 1 % pro Minute, berücksichtigt vorhandene Prozente) und meldet sich mit Ansage/Warnton, wenn voll; verschiebbar, mit × wegklickbar, abschaltbar unter Wächter → Allgemein

## Paket v1.13 (0.43.0, Multibox 0.2.13, Greifzeit 1.19.0)
- Lautstärke: alle Aufnahmen lauter abgemischt (Wächter + Greifzeit); zusätzlich Regler „normal / laut / sehr laut“ (Wächter → Allgemein, Greifzeit: /greif laut)
- Gruppenfenster (Klickzauber) und Buff-Knopf: Klick auf jemanden außer Reichweite wirkt nicht mehr auf einen selbst (automatisches Selbstwirken wird für den Klick abgeschaltet)
- Wächter (Buff aktiv / Proc): zwei Haken „Ansage beim Auftauchen“ und „beim Ablaufen“ – einzeln oder beide
- Wächter: Rasende Regeneration (und eigene Buffs) – direkt nach dem Wirken gilt die eigene Uhr, bis die Aura lesbar ist; vorher kam die Ablauf-Ansage schon beim Aufpoppen
- Wächter: eigene Aufnahme für Freizaubern; Aufnahmen werden auch nach dem Namen gefunden (stimme\\freizaubern.ogg)
- Wächter: Symbole wieder anklickbar – Klick blendet es bis Kampfende aus (oder bis sich der Zustand ändert, z. B. Buff wieder drauf)
- Wächter: „Testen“ je Symbol (zeigt es 6 s wie ausgelöst + Ansage); ohne eigene Aufnahme jetzt Warnton statt stummer Systemstimme (umschaltbar unter Allgemein); Aufnahme wird auch unter stimme\<Zauber-ID>.ogg gefunden; Schablonen im Bearbeitungsmodus nur noch mit dem Namen (überlappten sich)
- Schlachtzug-Werkzeuge (wie ElvUI Raid-Utility): Markierungsleiste (Klick: Ziel markieren, Umschalt+Klick: Bodenmarkierung, Rechtsklick: Bodenmarkierung weg, alle löschen, Bereitschaft, Countdown) – frei verschiebbar; Lasche „Schlachtgruppen-Steuerung“ oben, Klick öffnet das Fenster (Schlachtzugsmenü, Gruppe verlassen, Bereitschaft, Rollenabfrage, Haupttank/-assistent, Countdown, Gruppe ↔ Schlachtzug, alle zu Assistenten, Rollen gezählt). Optionen unter „Gruppe“

## Paket v1.12 (0.42.1, Multibox 0.2.12)
- Multibox-Leiste: Griff oben links zum Verschieben (ohne Bearbeitungsmodus); „Leiste in die Bildmitte“ im Fenster und /mbx reset (auch für den Buff-Knopf)
- Buff-Knopf/Taste 4: springt nur auf Gruppenmitglieder in Reichweite (im Zweifel nicht); grüner Haken, wenn alle Buffs sitzen
- Addon-Beutel an der Karte zeigt das Mondhain-Logo statt des Beutels

## Paket v1.11 (0.42.0, Greifzeit 1.18.0)
- Greifzeit 1.18.0: Klänge bei Abflug (Lied, 34 s) und Landung (Ansage + Platsch) – /greif platsch schaltet sie ab (dann Systemstimme „Abflug“/„Gelandet“), /greif stimme schaltet alles stumm; /greif musik: Fahrstuhlmusik im Flug (Datei media/musik/fahrstuhl.ogg folgt)
- Händler: liest Bekannt/Nicht benutzbar nach dem Öffnen noch zweimal nach (einmal war alles weiß, weil die Daten zu spät kamen)
- Questpunkte/Tooltip: auch niedrigstufige Quests (grau) – Option „Auch niedrigstufige Quests zeigen“ (Standard an, schaltet Questies „Triviale Quests“ mit)
- Quest-Ansage im Chat: Quests sind jetzt anklickbare Quest-Links (angenommen, Fortschritt, fertig) – wie beim Verlinken/Teilen

## Paket v1.10 (0.41.2, Multibox 0.2.11)
- Buff-Knopf (Multibox, wie PallyPower, für alle Klassen mit Gruppenbuffs): einzelner Knopf, frei verschiebbar; Linksklick = nächsten fälligen Buff wirken, Rechtsklick = Fenster „Buffs verteilen“ mit zwei Buffs je Char (z. B. Mal der Wildnis für alle + Dornen für den Tank); Zahl = wie viele noch fehlen. Gilt auch für Taste 4

## Paket v1.9 (0.41.1)
- Wächter: „Anhören“ bei jedem Symbol – spielt die Ansage ab (auch bei ausgeschalteter Sprachausgabe) und sagt, ob eigene Aufnahme oder Systemstimme
- Wächter: Arten verständlich benannt (Buff fehlt · Buff aktiv / Proc · DoT am Gegner · Zauber bereit) mit Beispielen; Procs wie Freizaubern werden auch im Kampf erkannt (Abfrage nach Namen), Ansage beim Auftauchen
- Wächter-Menü neu wie WeakAuras/Blizzard: links Liste (Allgemein, + Neues Symbol, nach Art gruppiert), rechts Einstellungen des gewählten Symbols; Symbole lassen sich entfernen (Standard-Symbole über „zurückholen“ wieder da)

## Paket v1.8 (0.41.0)
- Tooltip am NPC: eigene Questzeilen (! Quest annehmbar, ? abgeben, Questziel mit Fortschritt) – auch wenn Questies Symbole aus sind; Questie startet wieder mit seinen normalen Einstellungen
- Wächter neu gebaut (wie Blizzards Abklingzeiten-Manager, nur für alles): jeder Buff, DoT, jede Laufzeit und Abklingzeit ist ein eigenes Symbol – im Bearbeitungsmodus einzeln verschiebbar, haftet magnetisch an Nachbarn, Mausrad = Größe, Rechtsklick = Ansage / Leuchten & Blinken / nur im Kampf / auch zeigen wenn aktiv
- Wächter: eigene Symbole anlegen – Zauber- oder Gegenstandsname eintippen (oder Umschalt+Klick), Art wählen: Nachbuffen, Am Ziel, Laufzeit, Abklingzeit
- Menüknopf: fliegt nicht mehr frei herum, sitzt fest an der Minikarte unten links neben dem Addon-Beutel (Links: Optionen, Rechts: Menü, Strg+Rechts: Neu laden)
- Paladin: die Türme (Fialen) auf dem Balken sind weg
- Paladin: Schrein raus, Ruf jetzt als zehn Altarkerzen rechts auf dem Balken (je 10 % eine mehr, die nächste glimmt an; Zahl per Mouseover)
- Logo: Mondhain hat ein Symbol in der Addon-Liste
- Wächter: eigene Sprachaufnahmen für Dornen, Mal der Wildnis, Segen, Aura und Essen
- Reichweite: auch Gruppenfenster werden blass, wenn jemand zu weit weg ist
- Wächter (Druide): Ansage „Rasende Regeneration“, wenn der Heil-Buff ausläuft

## Paket v1.7 (0.40.20)
- Stufenaufstieg: Stufe sitzt jetzt oben über dem Kampftext; Zeichen größer/deutlicher, bei Ladefehler Hinweis + Talentbaum-Symbol; `/mh levelup` nennt das benutzte Bild
- Gruppenfenster: Auren live auch im Kampf – Forever lässt die Aurenliste im Kampf nicht mehr der Reihe nach abfragen; Mondhain führt jetzt einen Zwischenspeicher aus den Aura-Ereignissen (wie ElvUI/Blizzard), eigene HoTs mit Uhr und bannbare Schwächungen erscheinen sofort
- Questtracker: Option „Alle Quests zeigen“ – alle Quests nach Gebiet gruppiert mit Überschriften, aktuelles Gebiet zuerst (wie Questie); Questies Liste bleibt ausgeblendet (abschaltbar)
- Reichweite: Ziel, Fokus, Ziel des Ziels und Begleiter werden außer Reichweite blass; Entfernungsangabe am Zielfenster nur auf Wunsch (Standard aus). Gemessen über die eigenen Zauber. Optionen → Einheitenfenster
- Wächter: Sprachausgabe – sagt den Zauber an, wenn nachgebufft werden muss („Dornen“). Eigene Aufnahmen (media/stimme/<key>.ogg) haben Vorrang, sonst Systemstimme (wählbar, Standard männlich). Optionen → Wächter, mit Probe-Knopf
- Mondhain 0.40.19: Versionsanzeige oben rechts im Menü (Paket + alle Mondhain-Add-ons), auch per /mh version

## Paket v1.6
- Paladin: Ecktürme sind jetzt Fialen aus dem Schrein (Turmspitze mit Goldzier und Wimpel) statt Zinnen
- Paladin: Ruf als Gruft-Schrein unten rechts in der Ecke (aus Bens Gemini-Bild) – steht auf dem Balken, füllt sich mit dem Ruffortschritt von unten nach oben mit Licht, Schimmer in der Farbe des Rufrangs; ersetzt die Rosette und den rechten äußeren Eckturm
- Mondhain_Paladin 0.2.8: statt Wehrgang nur noch je zwei Ecktürme links und rechts (Ben: „zu aufgesetzt“)
- Paladin: Aschbringer über den Leisten lag unter dem Balken und war kaum zu sehen – jetzt auf eigener Ebene über dem Balken
- Mondhain 0.40.18: Questies eigene Questliste wird ausgeblendet, solange Mondhains Questtracker an ist (Questie merkt sich „Tracker aus“; verfolgte Quests bleiben erhalten)

## Paket v1.5
- Mondhain 0.40.17: Questpunkte auf Weltkarte und Minimap – Daten aus Questies Datenbank (nur gelesen, nichts kopiert), gezeichnet von Mondhain; Questies eigene Kartensymbole werden dabei ausgeblendet. Gebiete je Questziel (mit „wer steht dort“ im Tooltip), einzelne Spawnpunkte (Standard aus), Questgeber ! / ?. Forever-Koordinaten für Mulgore, Östliche Pestländer, Rotkamm, Sturmwind korrigiert. Schalter an Weltkarte und Minimap, Details unter Optionen → Quests
- Tooltip: Verkaufswert bei Gegenständen (auch außerhalb des Händlers, z. B. Questbelohnungen); bei Stapeln Einzel- und Gesamtwert
- Mondhain 0.40.16 / Mondhain_Paladin 0.2.7 (Ben 27.11. 15:49): Paladin ohne Zinnen und Mittelstück in der Mitte; stattdessen Wehrgang links und rechts mit Ecktürmen. Aschbringer quer über den Aktionsleisten (etwas breiter), proportional skaliert und mittig auf dem Balken eingelassen. Zauberleiste neu über dem Spielerfenster (bündig, gleiche Breite, Gewand-Rahmen) statt im Balken
- Mondhain 0.40.15: Wächter – im Kampf nachgebufft, Hinweis blieb stehen (Forever hält im Kampf die Zauber-ID geheim). Jetzt merkt sich Mondhain, welchen Zauber du per Aktionstaste oder /cast auslöst, und ordnet den nächsten erfolgreichen Zauber diesem zu. Notausgang: Klick aufs Medaillon = „erledigt“

## Paket v1.4
- FIX (v1.3-Fehler): Zielfenster leer, Blizzards Spieler-/Zielrahmen wieder da, Kombopunkte weg – die neue geschützte Klickfläche übers Porträt brach den Aufbau des Zielfensters ab und damit den Rest der Einheitenfenster. Jetzt ohne eigenen geschützten Knopf (Rechtsklick aufs Porträt wird mitgelesen); jedes Einheitenfenster einzeln abgesichert, Fehler stehen im Chat
- Mondhain: mit Aggro eingeloggt → Mondhain startet erst nach dem Kampf (vorher halbfertig: Blizzards Spielerrahmen noch da, leeres Zielfenster); Hinweis im Chat
- Mondhain_Multibox: im Kampf eingeloggt → Leiste wird nach dem Kampf gebaut (vorher leere, tote Knöpfe, nicht verschiebbar); ausgeschaltet bleiben die Symbole farbig sichtbar; Umschalt + Ziehen auf einem Knopf verschiebt die Leiste
- Mondhain 0.40.14: Einloggen mitten im Kampf – Ziel-/Fokus-/Begleiterfenster standen leer herum (Blizzard sperrt die Einrichtung im Kampf): bleiben unsichtbar und werden nach dem Kampf fertig eingerichtet (ns.AfterCombat)
- Wächter: nach dem Einloggen 8 Sek. Ruhe, und eine völlig leere Aurenliste im Kampf gilt als „unbekannt“ – kein Dornen/MdW-Gezappel beim Einloggen mit Aggro
- Mondhain_Multibox 0.2.10: im Kampf eingeloggt – Knöpfe zeigen trotzdem ihre Symbole, Belegung folgt nach dem Kampf

## Paket v1.3
- Stufenaufstieg: ein Fehler beim Zeichen nimmt Blitz und Stufe nicht mehr mit; Ursache wird im Chat gemeldet (Druide hatte keine Animation)
- Menü-Zahnrad an der Karte: die ausgeklappte Mikroleiste schließt sich von selbst, sobald die Maus sie kurz verlassen hat
- Wächter: im Kampf (z. B. nach Wechsel in die Normalgestalt) blieb der Nachbuff-Hinweis dauerhaft stehen, weil Forever dann nur einen Teil der Auren herausgibt – im Kampf gilt „nicht gefunden“ nicht mehr als „fehlt“, nur der Ablauf-Timer zählt
- Beutefenster: eigener Standardplatz links der Mitte (nicht mehr auf den Aktionsleisten) und Griffleiste oben zum Verschieben; Platz wird gemerkt
- Rechtsklick aufs Porträt (Ziel, Fokus): kleines Spieler-Menü – Flüstern, Einladen, Betrachten, Handeln, Folgen; Linksklick wählt weiter als Ziel
- Mondhain_Multibox 0.2.9: Segen für die ganze Gruppe vorab festlegen („Ganze Gruppe“ gilt für alle, auch neue Mitglieder; je Char „wie Gruppe“, eigener Segen oder „kein Buff“). Taste 4 durchspammen: wer gerade gebufft wurde, wird 3 Sek. übersprungen, damit nichts doppelt geht
- Bearbeiten-Modus: Ziel, Ziel des Ziels, Fokus und Begleiter bleiben als Platzhalter sichtbar und greifbar, auch ohne Ziel; danach wieder normal
- Mondhain 0.40.13: Questtracker – benutzbarer Quest-Gegenstand als Knopf rechts am Eintrag (Klick benutzt, mit Anzahl und Abklingzeit); erkennt Blizzards Quest-Gegenstand und Gegenstände in den Taschen, die das Spiel der Quest zuordnet

## Paket v1.2
- Mondhain 0.40.12: Blizzards Schadensmesser im Mondhain-Look – dunkle Tafel, Rahmen des Gewands, eigene Balken-Textur (Klassenfarben bleiben), Schrift mit Schatten, Überschrift in Akzentfarbe. Schalter: Optionen → Kampf, /mh meterlook
- Gewänder können einen eigenen Fensterrahmen mitbringen; Mondhain_Paladin 0.2.6: Goldleisten mit Steinen an den Ecken statt Holz – gilt für alle Mondhain-Fenster
- Mondhain_Multibox 0.2.8: Zauberfolge sichtbar – Reihe über der Leiste, nächster Zauber groß und golden mit Abklingzeit; Taste 1 zeigt den nächsten Zauber und leuchtet, wenn er bereit ist (/mbx reihe schaltet die Reihe)
- Mondhain_Multibox 0.2.7: Taste 2 schaltet um – folgt er, bricht sie das Folgen ab (mit eingestelltem Reittier wird gleich aufgesessen), sonst folgen; Taste 1 beendet sofort das Folgen
- Mondhain 0.40.11: Beute-Hinweis kam nicht – Links im neuen Format (|cnIQ…) werden erkannt, geschützte Chatzeilen übersprungen, und zusätzlich zweiter Weg über das Beutefenster (Platz geleert + wirklich in den Taschen gelandet), ohne doppelte Hinweise

## Paket v1.1
- Mondhain_Multibox 0.2.6: Taste 1 startet bei jedem Druck den Nahkampf (/startattack), auch wenn die Zauberfolge auf eine Abklingzeit wartet

## 0.40.10
- Druiden-Zeichen neu (Gemini-Set 2): Gleichgewicht → Mondsichel, Wilder Kampf → Schattenpanther, Wächter → Bärenpranke, Wiederherstellung → Lebenssamen. Mit drei Bäumen: Mond / Bär / Heilung
- Stufenaufstieg: immer der Talentbaum entscheidet (keine Gestalt/Aura mehr). Druide mit vier Spezialisierungen: Wilder Kampf → Katze, Wächter → Bär, Wiederherstellung → Heilung; mit drei Bäumen: Wilder Kampf → Bär. Mondhain_Paladin 0.2.5: eigene Zeichen aus Bens Gemini-Bild – Heilig → Libram mit betenden Händen, Schutz → Löwenschild, Vergeltung → flammender Hammer (neue Bilder → Spiel neu starten)

## 0.40.9
- Stufenaufstieg: Gewänder können das Zeichen nach aktiver Aura wählen; Mondhain_Paladin 0.2.4: Aura der Hingabe → Tank, Vergeltungsaura → Schaden, Aura der Konzentration → Heiler (vorerst Wappen)
- Stufenaufstieg Druide: eigene Zeichen (Bär, Katze, Heilung – aus Bens Gemini-Bildern, im WoW-Stil nachbearbeitet). Wilder Kampf: Katzengestalt → Katze, sonst Bär; Wiederherstellung → Blätterwirbel; Gleichgewicht vorerst Talentbaum-Symbol. Neue Bilder → Spiel ganz neu starten

## 0.40.8
- Neu: Stufenaufstieg-Animation – Lichtblitz in der Akzentfarbe, neue Stufe groß in Morpheus oben, Zeichen der Spezialisierung wächst halbtransparent aus der Mitte (Druide: vorerst Talentbaum-Symbol, eigene Silhouetten folgen; Paladin: Wappen). Blizzards Banner aus. Optionen → Kampf, Test: /mh levelup
- Kampfanzeige richtet sich nach dem Gewand: Paladin bekommt Goldleisten mit Wappen an den Enden, Gold rein, Silberblau raus
- Mondhain_Paladin 0.2.3: Kampfanzeige und Stufenaufstieg im Paladin-Stil
- Neu: Stufenaufstieg – Blitz über den Bildschirm, neue Stufe in Morpheus oben, halbtransparentes Zeichen der Spezialisierung wächst aus der Mitte; Blizzards Banner aus; Test /mh levelup (Druiden-Silhouetten folgen, bis dahin runde Spielsymbole)
- Kampfanzeige folgt dem Gewand (Farbstimmung combat = {…})
- Mondhain_Paladin 0.2.3: Kampfanzeige mit Goldleisten und Wappen, Gold rein / Silberblau raus; Stufenaufstieg mit Libram / Hand / Hammer je Talentbaum
- Questtracker: „(+2)“ hinter dem Questtitel, wenn Gruppenmitglieder die Quest auch haben; Questlog-Liste erkennt auch die Rollliste; /mh questgruppe zeigt, woher die Infos kommen
- Questtracker-Kopf: Suche rückt nach links, damit die Haken „annehmen/abgeben“ den Zähler nicht überdecken; ist es zu eng, weicht der Zähler
- Mondhain_Multibox 0.2.5: Taste 4 bufft schon bei unter 30 Sek. Rest nach

## 0.40.7
- Mondhain_Multibox 0.2.5: Rechtsklick auf einen der vier Knöpfe öffnet die Einstellungen (Zauberfolge, Reittier, Heilzauber, Segen); Reittier aus der Reittiersammlung wird sauber erkannt (Reittier-ID, Ruf über die Sammlung statt über den Namen), Symbol im Slot, Bestätigung im Chat
- Abklingzeitmanager: auch „Stärkungen“, „Wichtig“ und „Nützlich“ bekommen eine Mondhain-Schablone und lassen sich in /mh bearbeiten verschieben (waren bei Steve über den Aktionsleisten nicht greifbar)

## 0.40.6
- Quests melden: Annahme nur mit Titel („Quest angenommen: [Die obere Wildnis]“), Zwischenstände einzeln abschaltbar (Standard aus), „Quest fertig“ erst wenn alle Ziele erfüllt – drei Haken auf der Seite Quests
- Mondhain_Multibox 0.2.4: Länge der Zauberfolge einstellbar (1–10 Zauber, –/+ im /mbx-Fenster)
- Mondhain_Multibox 0.2.3: Taste 4 „Buffs nachlegen“ – pro Gruppenmitglied Buff per Auswahlliste festlegen; ein Druck bufft den, dem er fehlt oder unter 1 Min. hat (Großer Segen zählt mit)
- Mondhain_Multibox 0.2.2: Taste 2 wechselt nach Lage – folgst du schon und sitzt nicht auf, ruft sie das Reittier (eigener Slot im /mbx-Fenster, Reittier oder Zauber hineinziehen)
- Mondhain_Multibox 0.2.1: Leiste jederzeit am Rahmen verschiebbar (nicht nur im Bearbeiten-Modus; im Kampf gesperrt)
- Ast/Sockel über den Leisten (Ben 06:33: Balken schnitt bei Steve durch die oberste Tastenreihe): die Krone richtet sich jetzt auch nach den sichtbaren Tasten der Leisten, nicht nur nach der Platte darunter

## 0.40.5
- Schmales Bild, Teil 2 (Ben 06:28 nach Steves Grundaufstellung): die linke Tafel (Haltbarkeit, Gilde, Gold, Taschen) verschwand hinter dem Chat – sie sitzt jetzt rechts an der Karte, die Vorratsleiste rechts an der Tafel
- Bauweise Stein: mehr Luft zwischen Leisten und Balken (crownGap, 0,45 × Dicke); schmales Bild: Leisten in der Grundaufstellung bündig am unteren Rand
- Zauberbalken Bauweise Stein: rechts gerade abgeschlossen (kurzer senkrechter Pfosten) statt geschwungenem Abstieg (Ben 06:29)
- Questtracker: zwei Spalten schon ab ca. 400 Breite (vorher erst ab 620) – auch bei 16:9 zwei Quests nebeneinander

## 0.40.4
- Grundaufstellung passt sich der Bildbreite an (Ben 06:20: gebaut für Bens Curved-Breitbild, Steve hat 16:9): unter 2200 UI-Breite schmalerer Chat und Questtracker, Leisten 100 % statt 125 %, Spieler/Ziel/Begleiter und Gruppe über Ast und Zauberbalken statt neben den Leisten. Anwenden: /mh grundaufstellung
- Questtracker: ist er schmal, weicht die Questzahl den Haken „annehmen/abgeben“

## 0.40.3
- Akzentfarbe aus dem Gewand (pal.accent): Questzone, Questliste-Markierungen und Questlog-Knopf folgen der Farbstimmung; Paladin in Gold statt Druiden-Orange (Ben 05:58)
- Questtracker: rechts neben der Suche zwei Haken „annehmen“ und „abgeben“ für die Quest-Automatik (Ben 05:59), gleiche Schalter wie in Optionen → Quests
- Questie-Anbindung (Ben 06:02, aus Bens Questie 12.15.0 gelesen): hat man Questie, liest Mondhain dessen Gruppen-Questlogs (QuestieComms:GetQuest) – „Auch in deiner Gruppe“ zeigt dann auch Mitspieler nur mit Questie, mit Fortschritt („Steve (4/6 · 1/1)“ / „fertig“); ohne Questie oder bei anderer Questie-Version still aus
- Mondhain_Paladin 0.2.2: accent Gold

## 0.40.2
- Bearbeiten-Modus: Tafeln (links/rechts), Questtracker und Chat lassen sich an jedem Rand einzeln ziehen – gelbe Leisten links, rechts, oben, unten; die gegenüberliegende Kante bleibt stehen (Ben 05:26). Gezogene Tafelgröße hat Vorrang vor der automatischen Höhe; „Tafeln zurück an ihren Platz“ setzt auch die Größe zurück
- Bauweise Stein, Schrein (Ben 05:28): erst die beiden Banner-Säulen, dazwischen alles Weitere – Zinnen genau zwischen den Säulen verteilt (außen bündig, gleiche Lücken, keine fehlt mehr), Mittelstück in der Mitte zwischen den Säulen; Zinnen können breiter werden, ohne höher zu werden (merlonH)
- Zauberbalken in der Bauweise Stein liegt zwischen den beiden Banner-Säulen statt ab der Kante rechts der Karte – damit sitzt er auch tiefer (auf Höhe des flachen Balkens)
- Schwert kann auf dem Balken aufliegen statt einzusinken (swordSink)
- Schwert: Panzerhand am Heft möglich (glass.swordHand) – Faust über dem Griff, Unterarm bis zur Balkenmitte, darunter abgeschnitten (verschwindet hinter dem Balken)
- Mondhain_Paladin 0.2.1: Zinnen breiter (1,5 × Dicke, Höhe wie bisher), Bens Gemini-Panzerhand hält das Heft (hand.tga, Griffstummel entfernt, gespiegelt – Daumen rechts); Schwert und Hand stecken hinter der Mauer (Ben 05:40): Schwert sinkt 22 % ein, über dem Balken sieht man die Faust, Handgelenk und Unterarm verschwinden dahinter

## 0.40.1
- Zauberbalken beim Paladin (Ben 05:19: Schrift auf dem Balken, dunkler Streifen darunter, Stummel links): gleiche Ursache wie der Ast-Fehler – der Zauber-Zweig wurde danach nicht neu berechnet und stand noch auf dem alten, tieferen Ast. Mit der Reparatur passt er wieder; zusätzlich kann ein Fehler im Sockelschmuck Zauberbalken, EP und Ruf nicht mehr mitreißen
- Gestaltleiste / Paladin-Auren (Ben 05:16: saß bei Steve mitten in den Leisten; beim Druiden „verschwunden“ = lag dort hinter dem Leistengrund): sie stand auf einem eigenen gespeicherten Platz statt in der Tafel (Merker „in der Tafel“ aus, z. B. nach Verschieben im Bearbeiten-Modus) oder die Tafel fehlte. Jetzt prüft sie alle 2 s, solange der Merker an ist, und setzt sich unten mittig in die rechte Tafel; fehlt die Tafel, mittig über die Leisten. Neu: Knopf „Zurück an ihren Platz“ (Optionen → Gestalten) und /mh gestalten tafel; /mh gestalten zeigt jetzt auch den Platz
- Mondhain_Multibox 0.2.0 (Ben 05:13): Leiste größer (Knöpfe 46) mit Rahmen; links ein Haken „aktiv“ – drin: Tasten 1–3 gehen an Multibox, raus: wieder an die Leisten; Knöpfe bleiben immer sichtbar (aus = blass, ohne Tastenziffer), Rahmen leuchtet, wenn aktiv; Rechtsklick auf Haken oder Leiste → Einstellungen (ersetzt den „MB“-Schalter)
- Behoben (Ben 26.11. 05:08, Steves Paladin): „Ast-Fehler Branch.lua:82 … global 'db' (a nil value)“ – die Wahl des Mittelstücks griff auf die Einstellungen zu, bevor sie geladen waren; dadurch brach der Sockelschmuck ab (keine Säulen, Zinnen, Banner, kein Schwert – stattdessen die alte goldene Liane). Probe ohne Spiel jetzt streng: unbekannte globale Namen fallen auf

## 0.40.0
- Eigene Optionsseite „Quests“ (Ben 26.11.: Automatik nicht gefunden – stand ganz unten auf „Aufstellung“ und rutschte aus dem Fenster): automatisch annehmen, automatisch abgeben, Fortschritt melden mit Hauptschalter und Zielen „an mich“ (nur eigener Chat), „an die Gruppe“, „an den Schlachtzug“ (Gilde bewusst nicht), dazu beste Belohnung und Gruppe im Questlog. Meldungen jetzt auch im Schlachtzug möglich
- Gestaltleiste (Ben 26.11. „verschwunden“): Ebene fest über Tafel und Questliste, Zahl der Gestalten abgesichert (geheim/fehlend → 0), Nachfassen 2 s und 6 s nach dem Einloggen und alle 3 s außerhalb des Kampfes, ohne Gestalten ausgeblendet. Ursache im Code nicht eindeutig – falls sie wieder fehlt: /mh gestalten
- MondhainAPI.SkinButton, MakeMovable, Print für Zusatz-Addons
- Neues privates Zusatz-Addon Mondhain_Multibox 0.1.0 (nur Ben/Steve): Modus an → Taste 1 Assist auf den Anführer + Zauberfolge (/castsequence aus bis zu 5 hineingezogenen Zaubern, Neustart wählbar), Taste 2 Folgen, Taste 3 Heilzauber auf den Anführer; Anführer per Name oder leer = party1; Knöpfe auch auf dem Bildschirm (verschiebbar), kleiner MB-Schalter, /mbx, /mbx an|aus; nur außerhalb des Kampfes umschaltbar
- Bauweise (Ben 16:58 „Ecken und Kanten … jede Klasse so individuell wie möglich die Baseline“, Wahl „A + B + C komplett“): ein Gewand kann statt des gewachsenen Asts einen gemauerten Sockel bestellen (def.arch). Verlauf: flach über den Elementen, dazwischen gerade 45°-Schrägen, rechts der Karte steiler (Zaubersymbol bleibt frei), schmale V-Kerben werden zugemauert, keine Wellen, überall gleich dick
- Bauweise Stein, Schmuck: Säulen in jeder Lücke zwischen den Elementen (Marmorschaft bis zum Boden, Goldkapitell unter dem Balken, Fuß unten; an Schrägen ohne Spalt), Goldleiste obenauf, Zinnen auf dem flachen Stück über den Leisten, Banner an den beiden Säulen neben den Leisten (Schrein), Lichtscheibe geht hinter den Zinnen auf (atmet langsam, im Kampf aus). Keine Blätter, Ranken, Irrlichter
- Bauweise Stein: EP- und Ruf-Ast als gerade Balken (45° hoch, dann flach), Zauber-Zweig steigt gerade an und fällt gerade ab; Zinnen und Scheibe liegen unter dem Zauberbalken
- MondhainAPI.version = 40 (Gewänder können prüfen, ob die Bauweise da ist)
- Bauweise Stein gerader (Ben 17:06 „nicht so eingeknickt“): nahe Höhen (unter 0,9 × Dicke) bekommen eine gemeinsame Ebene, Senken bis 12 × Dicke werden zugemauert – auf Bens Bildschirm bleiben zwei Stufen (Chat oben → lange gerade Mitte über Tafel, Karte, Leisten → Questlog oben)
- Bauweise Stein: Maße aus den Bildern des Gewands (Kapitell unten so breit wie der Schaft, Seitenverhältnisse von Zinne und Banner); Mittelstück als Wappen-Bild möglich (arch.crest, steht mittig auf dem Balken, Zinnen lassen Platz, beim Wirken und im Kampf aus)
- Mittelstück wählbar: Gewänder können mehrere Mittelstücke mitbringen (arch.crests); Menü „Ast“ hat dafür den Knopf „Mittelstück: …“, die Zinnen ordnen sich vom Mittelstück aus nach außen; ragt ein schwebender Rahmen darüber, wird es kleiner. Häkchen heißt jetzt „Mondsichel / Mittelstück auf der Krone“
- Buntglas statt EP- und Ruf-Ast (Ben 19:02, für Gewänder mit arch.glass): über dem Questlog stehen zehn Lanzettfenster auf dem Balken, je Fenster ein Zehntel der Stufe; das laufende füllt sich von unten mit Licht, ausgeruhte EP zeichnen blau vor, dunkle Fenster sind entsättigt. Links davon eine Rosette für den Ruf: zwölf Felder leuchten im Uhrzeigersinn auf, Schein in der Farbe der Rufstufe; ohne verfolgte Fraktion keine Rosette. Tooltips wie bisher (Maus auf Fenster/Rosette)
- Großschwert statt Fenster (Ben 19:09 „der kann sich füllen“, arch.glass.sword): liegt auf dem Balken über dem Questlog, die Klinge füllt sich vom Heft zur Spitze mit Licht, ein Lichtfunke wandert mit, ausgeruhte EP blau vorgezeichnet, der ungefüllte Rest ist matter Stahl. Die Ruf-Rosette steht links davon. Ohne sword bleiben die zehn Fenster
- Mondhain_Paladin 0.2.0: Bens Gemini-Schwert (26.11.) für die EP – gespiegelt (Heft links), Grün, Blitz und Splitter am Knauf entfernt; die zerbrochene Klinge leuchtet Splitter für Splitter auf (Klinge ab 40 % des Bildes; Ben 04:23 „größer, bis zum Bildschirmrand wie die Ranken“: 4,5 × Dicke hoch (Ben 04:35 „noch mehr skalieren“), Spitze am rechten Rand, Heft in echten Maßen, Klinge bis 1,7-fach gestreckt, Rosette links am Heft)
- Mondhain_Paladin 0.2.0: Buntglas-Bilder (glas_fenster, glas_rahmen, glas_rose, glas_rose_sektor, glas_rose_rahmen) als Platzhalter
- Mondhain_Paladin 0.2.0: Mittelstücke Silberne Hand (Standard), Kriegshammer, Libram (Bens Gemini-Bilder, Grün und Lichtschein entfernt)
- Mondhain_Paladin 0.2.0: Bauweise Stein mit Bens Gemini-Bildern (Säule nahtlos, Goldkapitell mit Flügeln und Saphir, Marmorzinne mit Goldabdeckung, blaues Banner mit Goldborte; Grün entfernt) und Goldleiste; Lichtscheibe gestrichen (Ben: „nimm was wirklich WoW-Paladin“), Mittelstück folgt

## 0.39.3
- PvP-Wappen größer (Ben 13:40 „so groß wie die Stufe“): 40 hoch an Spieler/Ziel, 32 am Fokus, 26 an kleinen Rahmen
- Kampf-Schwerter am Spielerrahmen (Ben 13:40): Blizzards Bild (UI-StateIcon) fehlt in Forever → eigenes Bild kampf_schwerter.tga (Silberklingen, Goldparier, dunkle Kontur), 28 px an der unteren Porträt-Ecke, mit rotem Schein, pulsiert im Kampf
- Ereignisse: ein fehlerhafter Empfänger schneidet die anderen nicht mehr ab (jeder läuft für sich, Fehler werden gemeldet) – Kampfbeginn/-ende erreichen jetzt sicher alle Module
- Gegenstandsleiste (Ben 13:49): gemerkte Gegenstände, die nicht im Inventar sind, verschwinden aus der Leiste (im Kampf unsichtbar, danach neu geordnet) und tauchen wieder auf, sobald sie im Inventar sind; im Bearbeiten-Modus bleiben alle sichtbar
- Neues Modul Questhilfe (Ben 13:49): Stufe der Quest auf der Annahmetafel und im Questlog vor dem Titel („[24] …“ in Schwierigkeitsfarbe; Quelle: Questdaten, sonst Gesprächsliste/Begrüßung, sonst Questlog). Bei der Belohnungswahl bekommt die Belohnung mit dem höchsten Verkaufswert (Preis × Menge) eine Goldmünze; wartet kurz, falls Gegenstandsdaten noch laden
- Händlerbesuch im Chat (Ben 13:49): beim Schließen „Händler: verkauft für … · repariert für … · repariert über die Gildenbank für … · eingekauft für …“ (nur was vorkam; Geld, das kurz nach dem Schließen ankommt, zählt noch mit)
- Questhilfe Gruppe (Ben 15:52, angelehnt an Questie, eigene Umsetzung): im Questlog steht hinter dem Titel „(+2)“, in den Details „Auch in deiner Gruppe: Steve, …“ (Blizzard-Abfrage IsUnitOnQuest; zusätzlich tauschen Mondhain-Spieler ihre Questlisten per Addon-Nachricht „MondhainQ“). Eigener Fortschritt geht in den Gruppenchat: „[Quest] Wolf getötet: 3/8“, beim Abschluss „[Quest] fertig – kann abgegeben werden“ (gesammelt, kein Spam beim Einloggen, nicht im Schlachtzug). Drei Schalter unter Anordnung
- Bannen in den Gruppenrahmen (Ben 16:16 „wie Retail/Forever, nur bannbare“): nur Schwächungen, die DU entfernen kannst (Filter HARMFUL|RAID, außerhalb des Kampfs zusätzlich gegen die eigenen Bann-Zauber geprüft). Farbiger Rand in Blizzards Typfarbe (Magie blau, Fluch lila, Krankheit braun, Gift grün), Farbschleier von unten über das Leben, unten links das Symbol der Schwächung mit farbigem Rand und Blizzards Typ-Zeichen. Im Kampf (Typ geheim) Farbe über Blizzards Farbkurve, sonst orange
- Quests automatisch annehmen und abgeben (Ben 16:19), zwei getrennte Schalter unter Anordnung (Standard an): Gesprächsfenster/Begrüßung wählen fertige Quests zum Abgeben und neue Quests zum Annehmen (graue/triviale nicht), Annahmetafel nimmt an (auch Begleitquests von Mitspielern), Fortschritt schließt ab, Belohnung wird nur genommen, wenn es keine Auswahl gibt. Shift gedrückt = diesmal nichts automatisch
- Paladin (Ben 16:22, für Steve): Farbstimmung „Licht (Paladin)“ als Übergang bis zum echten Gewand – vergoldetes Holz, Kalkstein-Stamm, goldene Liane statt grün, Goldlaub, Astknoten und Zwickelholz passend, Zauberleiste in dunklem Lichtgold. Neue Bilder *_licht.tga (aus den vorhandenen umgefärbt). Paladine starten einmalig damit, solange keine Farbstimmung selbst gewählt wurde. Wächter für Paladine: irgendein Segen (auch Großer Segen), irgendeine Aura, Zorn der Gerechtigkeit (Standard aus)
- Gewänder als Zusatz-Addon: Mondhain bietet MondhainAPI.RegisterPalette(key, def) (Bilder als volle Pfade, def.class = Klassen-Voreinstellung); alle Bildstellen des Asts gehen über TX() (Ast, Stamm, Zwickel, Knoten rund/gedreht, Blüte, Liane, Ruf-Liane, Laub, Symbolrahmen). Klassen-Voreinstellung greift nach dem Laden aller Addons, solange keine Farbstimmung selbst gewählt wurde
- Neues Zusatz-Addon Mondhain_Paladin 0.1.0 aus Bens Gemini-Bildern: Marmorbalken mit Goldleisten und Saphiren (nahtlos aus der Vorlage geschnitten), Kathedralenstein (dunkler gestellt), goldenes Lichtband (Schachbrett-Hintergrund entfernt, nahtlos), silberblaues Band für Ruf, Goldlaub, EP-Meilenstein Goldbuckel mit Saphir → Lichtstrahl beim Erreichen, Zauberleiste in dunklem Lichtgold

## 0.39.2
- Greifzeit 1.17.0 (gleiches Paket): auf der Flugkarte steht im Tooltip eines Ziels die Flugzeit von hier dorthin („Flugzeit 2:35 · aus 3 Flügen, schnellster 2:31“), sobald die Strecke irgendein Charakter schon geflogen ist; sonst „noch nicht geflogen“. Klappt mit alter (TaxiButton) und neuer Flugkarte (Pins)
- PvP neu (Ben 10:29 „zurück auf Anfang“): Stufen-Plakette links bleibt immer schlicht (Ring + Zahl). Das PvP-Wappen ist ein eigenes Zeichen oben in der Porträt-Ecke – Ziel und Fokus rechts, Spieler links –, über einem Elite-/Rare-Drachen. Allianz/Horde: Schilde aus Bens Vorlage freigestellt (schild_allianz/schild_horde.tga, Saphir bzw. Rubin statt Zahl), Höhe 30 (Fokus 24); „frei für alle“ mit Blizzards Zeichen
- Arbeitsweise (Ben 10:13): Patch nur nach Rückfrage bauen
- Tooltip-IDs nur noch für Zauber (inkl. Buffs/Debuffs) und Gegenstände – keine NPC-, Quest-, Währungs-, Erfolgs-, Reittier- oder Haustier-IDs mehr (Ben 13:24)
- Blizzards Schadensmesser (Ben 11:01 „zeigt nichts mehr an“): Mondhain fasst ihn nirgends gezielt an. Neu: beim Einloggen leise prüfen und richten (nicht unter Mondhains Hintergrund-Ebene, nicht unsichtbar, nicht außerhalb des Bildes); /mh meter zeigt Datenverfügbarkeit samt Grund, Einstellung und Zustand jedes Messer-Fensters und richtet es
- Auren über dem Ziel wieder da (Ben 10:37 „aktuell weg“): ein einziger Fehler beim Umhängen von Blizzards Symbolen sperrte die Anordnung bis zum Neuladen – jetzt abgesichert. Zeigt Blizzards Zielfenster gerade keine Symbole, zeichnet Mondhain sie selbst. /mh ziel zeigt zusätzlich eigenen Weg, Filter und letzten Fehler
- EP-Ast (Ben 10:37): statt Knospen sitzen bei 25/50/75 % Astknoten im Ast (neue Bilder ast_knoten / ast_knoten_mahagoni, in Wuchsrichtung gedreht, Farbe der Farbstimmung); erreicht die Liane einen Knoten, blüht dort die Mondblüte auf

## 0.39.1
- Zauberleiste „Waldnacht“ (Ben 09:56, Vorschlag 2): dunkles Grün mit senkrechtem Verlauf (oben 0,17/0,38/0,21 → unten 0,06/0,15/0,09); Kanal (dunkles Petrol), gesperrt (Grau) und Fehler (dunkles Rot) in derselben Tiefe; Berufsfarben bekommen unten automatisch 35 %
- Tiefe und Glanz (Ben 09:59, Vorschlag B): Schatten unter Zweig/Ranke (16 px, 62 %) und am Ast (12 px, 50 %), Lackschimmer im oberen Drittel (20 %) mit feiner Lichtkante – nur über der Füllung, wandert mit
- Arbeitsweise (Ben 09:59): Änderungen sammeln und in größeren Paketen ausliefern
- IDs im Tooltip (Ben 10:03): Zauber, Stärkungen/Schwächungen, Gegenstände, Spielzeuge, Reittiere, Währungen, Erfolge, Quests, Haustiere und NPC-ID (aus der GUID); hellblau unten im Tooltip, nicht doppelt. Schalter unter Anordnung. Geheime Werte (Auren im Kampf) werden still übersprungen. Die alte Item-ID der Vorratsleiste tritt zurück, solange das an ist
- PvP-Wappen größer (Ben 10:03 „proportional“): 76 statt 60, Versatz wächst mit
- Castbar: Ranke und Ecke so lassen (Ben 10:03 „gut so“)
- EP-Liane mit Blüten (Ben 10:10): bei 25/50/75 % sitzt eine Knospe (ep_knospe) in der Liane; erreicht die Liane sie, springt eine Mondblüte auf (neues Bild ep_bluete.tga, 1,4 s: wächst mit kleinem Überschwingen, dreht sich auf, leuchtet kurz). Nach Stufenaufstieg wieder Knospen; auf Höchststufe alle offen
- Wächter: in Städten und Gasthäusern (Ruhebereich) keine Erinnerungen (Schalter, Standard an)
- Wächter: jede Erinnerung kann einen eigenen Platz bekommen („eigener Platz“ auf der Wächter-Seite → eigene Schablone „Nachbuffen: …“); ohne teilen sie sich die Mitte
- Wächter: Essens-Buff „Satt“ als Erinnerung für alle Klassen (Standard aus; erkennt alle Speisen am Namen)

## 0.39.0
- Zauberleiste links neu nach Bens Skizze 08:38:
  - Grüne Linie: rechts neben der Karte fällt der Hauptast jetzt steil ab (Hang über ~0,9 × Astdicke statt 170 px, nicht weichgezeichnet) – nur wenn der Zauber-Zweig an ist. Links über der Karte bleibt der Ast, wie er ist
  - Rotes L: das Zaubersymbol sitzt frei in der Ecke – links am Hang, unten auf dem Ast (2 px dahinter), oben unter dem Zweig; Größe = Lücke zwischen Zweig und Ast an dieser Stelle (höchstens größte Lücke + 2, max. 84). Die kleine Lücke zwischen Hang und Symbol ist mit Holz gefüllt
  - Rotes X / Strich: Zweig und Ranke beginnen erst 24 px vor der Kartenkante (spitzes Ende), alles links davon ist weg. Die Liegestrecke folgt dem Ast nur nach oben, nie den Hang hinunter – der Zweig läuft von dort gerade über das Symbol
  - Rankenverdickung (0.38.9/10) nur noch, wenn es überhaupt eine Kehle gibt
- Geometrie-Probe (luatest/geo.lua) rechnet Ast und Zweig mit Bens Maßen durch

## 0.38.10
- Rankenverdickung an der Biegung (Ben 08:24, Video): die Oberkante hatte vor dem Anstieg noch eine Mulde, weil der gerade Strang erst in der Senke der Liegestrecke begann. Jetzt startet er dort, wo eine Gerade zum Symbol die Liegestrecke von oben berührt (obere Hülle, gesucht im Bereich 0,9 × größte Lücke vor dem Anstieg), und ist von Anfang an fast voll dick – die Kante läuft gerade bis oben

## 0.38.9
- 0.38.8 zurückgenommen (Ben 08:17 „genau so nicht – die Ranke wird an der Stelle nur dicker“): Zweig wieder flach auf dem Ast und steil vor dem Symbol, die Ecke unten bleibt. Stattdessen wächst bei Heilzaubern ein gerader Rankenstrang von der Liegestrecke (0,68 × größte Lücke vor dem Symbol) bis oben aufs Symbol mit – die Ranke wird in der Biegung dicker, die Oberkante läuft gerade, ohne Knick

## 0.38.8
- Zweig links ohne Knick (Ben 08:16, rote Linie): der Anstieg vor dem Symbol beginnt früher (0,68 statt 0,30 × größte Lücke vor dem Symbol) und läuft fast gerade hoch, nur an den Enden leicht gerundet. Die Ecke unten (Holz im Zwickel, Stumpf, Rahmen) bleibt wie sie ist

## 0.38.7
- Zaubersymbol mit Themen-Rahmen statt dünner Linie (Ben 08:05 „Druiden-Rahmen mit Thema, links und unten dicker“): Gewand „Hain“ – geschnitzte Holzleiste aus dichtem Holz (zweig_fuell, je Farbstimmung, etwas heller als der Ast), dunkle Außenkante, helle Fase oben/links, Schattenfuge unten/rechts; links und unten 0,75 × Zweigdicke (schließt die Fuge zu Zweig und Ast), oben/rechts 0,4. Efeu wächst unten rechts über die Ecke. Oben vom Zweig, unten vom Ast beschnitten wie das Symbol. Als Tabelle ICON_FRAMES aufgebaut, damit Krieger, Schurke & Co. später eigene Gewänder bekommen (db.branch.iconFrame)
- PvP-Stufe (Ben 08:06): Plakette liegt jetzt deckend AUF dem Wappen – Goldring 31 px + dunkle Scheibe 27 px, mittig auf der Schildmitte (Blizzard-Wappen um 3 px nach rechts versetzt, weil die Grafik nicht mittig sitzt; Horde-Versatz geschätzt)

## 0.38.6
- PvP-Stufe besser lesbar: Wappen 60 statt 42 px, dunkle Scheibe 28 statt 22 px, Zahl 17 statt 15 pt (ohne PvP wieder 15)

## 0.38.5
- Zaubersymbol mit dünnem Rahmen im Mondhain-Look (Ben 08:02 „dann is perfekt“): außen 2 px dunkles Holz, innen 1 px Bronzelinie; liegt mit dem Symbol hinter Ast und Zweig (verdeckte Stücke bleiben verdeckt), die Unterkante nur dort, wo das Symbol nicht vom Ast abgeschnitten ist. Ersetzt den dunklen Strich an der rechten Kante

## 0.38.4
- Stufen-Plakette bei PvP (Ziel/Fokus): die Zahl war auf dem gedämpften Wappen nicht lesbar. Jetzt ist das Fraktionswappen (Allianz/Horde wie bei Blizzard, 42 px) selbst der Rahmen – Goldring und dunkle Mitte treten zurück –, die Zahl sitzt auf einer dunklen runden Scheibe in der Mitte

## 0.38.3
- Zauberleiste links nach Bens Skizze 07:58 (Vorschau 6): der Zweig liegt lange flach auf dem Ast (Mitte 0,25 Zweigdicken über der Ast-Oberkante, spitzes Ende) und wächst erst direkt vor dem Symbol steil hoch (sanfte S-Kurve über 0,3 × größte Lücke). Darunter ein Stumpf: kurzer Ast wächst aus dem Hauptast hoch, rechts bündig unter dem Symbol, oben vom Zweig abgeschlossen (senkrechter Strang in 2-px-Streifen, Maserung nach oben, hinter Ast und Zweig). Holz im Zwickel bleibt dahinter

## 0.38.2
- Zauberleiste fertig (Ben 25.11.: „dann solls das sein“): die kleine Lücke links vom Symbol zwischen Anstieg und Hang ist mit Holz gefüllt (Kachel zweig_fuell, Ast-Farbe gedämpft, hinter Ast, Zweig und Symbol) – Vorschau 5

## 0.38.1
- Zaubersymbol fast ganz sichtbar (Ben 25.11.: „wie weit kannst du es verkleinern, dass man ≥ 85 % sieht, ohne dass dahinter etwas sichtbar ist?“, Vorschau 4): quadratisch, Kantenlänge 80 % der größten Lücke unter dem Zweig, oben knapp unter dem Zweig, so weit links in die Ecke, wie höchstens 12 % hinter dem Hang verschwinden; der Zweig hat über dem Symbol schon volle Höhe und steigt davor aus dem Ast. Unten nie mehr unter dem Ast hervor (Streifen enden an der Ast-Unterkante – das war das rot markierte Stück). Links vom Symbol keine Balkenfläche mehr, der Balken beginnt rechts daneben

## 0.38.0
- Zauberleiste: Medaillon entfällt (Bens Kasten 25.11., Vorschau 3 auf seinem Screenshot). Das Zaubersymbol füllt die ganze linke Ecke zwischen Zweig und Ast – füllend zugeschnitten auf das Seitenverhältnis des Kastens, oben vom Zweig-Anstieg beschnitten (schmale Streifen), unten hinter dem Ast. Ebenen von vorn nach hinten: Ast + Zweig + Ranke → Symbol → wachsender Balken; kein Grün hinter oder neben dem Symbol, der Balken beginnt an dessen rechter Kante (schmaler dunkler Strich). Kasten: beginnt, wo die Lücke unter dem Zweig ein Drittel der größten Lücke erreicht, 1,65 × so breit wie die größte Lücke; der Zweig steigt kurz davor aus dem Ast. Sichtbare Ast-Oberkante jetzt mit 0,42 statt 0,5 der Dicke gerechnet (das Strang-Bild hat oben/unten durchsichtige Ränder)
- Schrift rechts vom Symbol; Schablone „Zauber-Medaillon“ entfällt
- Ablauf: Vorschau-Werkzeug /home/claude/art/castmock.py (rendert den Zweig mit den echten Bildern auf Bens Screenshot, Ast-Kante aus dem Bild gemessen)

## 0.37.6
- Zauber-Medaillon ins Dreieck eingefasst (Bens rotes Dreieck 25.11.): der Anstieg des Zweigs ist länger (3,4 Radien) und endet erst rechts vom Medaillon; das Medaillon sitzt im Dreieck zwischen Zweig und Ast, so groß wie die Lücke plus 6 px Überdeckung je Seite (34–56 px). Es liegt jetzt UNTER dem Ast (Rahmen der Balkenfläche), Zweig und Ranke darüber → die Ränder verschwinden im Holz statt obenauf zu liegen
- Schrift beginnt rechts vom Dreieck
- Spitzes linkes Ende (Bens lila Kreis): vor dem Ansatz liegt der Zweig noch 2,4 Zweigdicken flach auf dem Ast und läuft dort spitz aus (Wurzel 12 % → voll über 3,5 Zweigdicken); die Ranke beginnt an derselben Spitze
- Medaillon-Versatz aus der Schablone gilt weiter (relativ zur neuen Grundstellung)

## 0.37.5
- Zauber-Zweig nach Bens roter Linie (25.11.): links steigt der Zweig 2,4 Radien vor dem Medaillon bündig aus dem Ast (steil heraus, oben flach – Viertel-Parabel), wölbt sich knapp über den Ring und läuft gerade; rechts ein langer, sanfter Abstieg (Kosinus, bis 130 px, endet bis zu 60 px hinter der Krone flach im Ast) statt des engen Bogens. Die Ranke bei Heilzaubern liegt genau auf diesem Zweig: beginnt am linken Ansatz, läuft rechts spitz aus. Holzfüllung des Zwickels entfällt; unter dem Bogen und dem Abstieg ist jetzt Balkenfläche (schmale Streifen, stoßen genau aneinander → kein Streifen beim Ausblenden); die Füllung beginnt am linken Ansatz
- PvP am Ziel/Fokus: das Fraktionswappen liegt jetzt gedämpft als Hintergrund in der Stufen-Plakette (z. B. „55“ auf dem Allianz-Wappen) statt als eigene Plakette darunter. Spieler behält seine Plakette am Porträt

## 0.37.4
- Notfall-Fix: 0.37.3 rief in Core.lua beim Laden ns.RegisterEvent auf, bevor es definiert ist → Core.lua brach ab, Mondhain lud gar nicht (Blizzard-Oberfläche pur). Die Pfeiltasten-Auswahl nutzt jetzt ein eigenes Ereignis. Neu im Ablauf: Ladeprobe aller Dateien in TOC-Reihenfolge mit nachgebildeter WoW-API (texlua, /home/claude/luatest/load.lua) vor jeder Auslieferung – hätte diesen Fehler gefunden

## 0.37.3
- Bearbeitungsmodus: Schablone anklicken (goldener Rand, Position wird angezeigt), dann Pfeiltasten = 1 Pixel, Umschalt + Pfeil = 10 Pixel; Esc hebt die Auswahl auf, im Kampf wird sie aufgehoben. Gespeichert wie nach dem Ziehen. Andere Tasten gehen normal ans Spiel weiter
- HUD-Fenster passte erst nach /mh hud an: beim Öffnen ordnet Blizzard das Fenster mehrmals selbst um, das wurde als „Tauziehen“ gewertet und Mondhain gab auf. Jetzt zählt nur, wenn Blizzard Mondhains Höhe gleich wieder kürzt (Schwelle höher), nach 3 s neuer Versuch; beim Öffnen wird mehrmals nachgezogen (0 / 0,1 / 0,4 / 1 / 2 s)
- Zauber-Medaillon: Bens Feinjustierung (+42 / −4) ist jetzt die Grundstellung; der gespeicherte Versatz wurde einmalig geleert, damit er nicht doppelt zählt

## 0.37.2
- Schwungtimer sprang im Kampf zurück über den Zauber-Zweig (Screenshot 25.11.): Blizzard setzt seinen Balken im Kampf an die Stelle (und Breite) aus dem HUD-Bearbeitungsmodus zurück, und im Kampf darf Mondhain ihn nicht zurückholen. Jetzt bleibt Blizzards Balken unsichtbar, und Mondhain zeigt unter dem Spielerrahmen eigene Spiegel-Balken (Waffenhand, Schildhand, Distanz untereinander, so breit wie der Rahmen, Mondhain-Look), die jedes Bild Wert, Grenzen und Texte von Blizzards Balken übernehmen. Klappt das Übernehmen nicht, zeigt Mondhain wieder Blizzards Balken. Der unsichtbare Blizzard-Balken zählt nicht mehr in die Höhe der Ast-Krone
- Wächter-Balken zwischen den Rahmen: rechts 34 px Abstand – die Stufen-Plakette des Ziels ragte über das Ende von „Feenfeuer“

## 0.37.1
- Gabelung richtig erkannt (Bens Pfeile 25.11.): bisher galt „Hang-Oberkante unter Zweig-Oberkante“ – das traf schon weit links zu, wo der Zweig noch auf dem Ast liegt, darum lief die Ranke über den ganzen Ast nach links. Jetzt ist die Gabelung die Stelle, an der sich der Ast vom Zweig löst (Lücke darunter öffnet sich); Zweig und Ranke beginnen genau dort
- Medaillon in die Ecke an der Gabelung gesetzt (Grundstellung 2 Radien rechts der Gabelung, oben am Zweig; der Ring liegt unten links im Holz des Hangs, eingefasst wie ein Stein) statt erst dort, wo der Ring den Hang nur berührt (bei flachem Hang weit rechts)
- Medaillon verschiebbar: Schablone „Zauber-Medaillon“ im Bearbeitungsmodus. Gemerkt wird der Versatz zur Grundstellung (wandert mit dem Ast mit), im Chat steht der Versatz; /mh medaillon setzt zurück. Holzfüllung, Schrift und Balkenbeginn folgen dem Medaillon

## 0.37.0
- Zauberleiste, linkes Ende neu gebaut (Knauf wieder raus): der Zweig wächst an der Gabelung dünn aus dem Hang des Hauptasts. Das Medaillon liegt satt in der Ecke darunter – oben am Zweig, unten am flachen Ast, links am Hang (Größe aus dem Abstand Zweig↔Ast, dann so weit nach links geschoben, bis der Ring den Hang berührt). Der Zwickel zwischen Hang, Zweig und Ring ist mit Holz gefüllt wie eine echte Astgabel (neue Kachel zweig_fuell(_mahagoni).tga aus der Strang-Mitte, ohne Lichtverlauf, gespiegelt kachelbar; liegt unter Ast und Zweig, die decken die Ränder). Die Ranke bei Heilzaubern startet links an der Gabelung im Hang und läuft herüber
- Rechtes Ende spitzer: Bogen etwas gestreckt, der Zweig wird zum Ende hin deutlich dünner und läuft spitz in den Ast
- Ziel-Auren aktualisieren sich jetzt auch im Kampf: Mondhain übernimmt die Symbole aus Blizzards verstecktem Zielfenster (das bekommt die Daten im Kampf) und ordnet sie im eigenen Raster über dem Zielrahmen (Größe, Höchstzahl, Schwächungen zuerst, stabile Reihenfolge nach Aura-Kennung). Filter „nur meine“/„nur bannbare“ greifen, wo lesbar; im Kampf entscheidet Blizzard. Abschaltbar (Optionen → Einheiten → Auren am Ziel). /mh ziel zeigt, was übernommen wird
- Schwungtimer: einmalig wieder an den Spielerrahmen geheftet (war früher von Hand verschoben und hing deshalb nicht mehr darunter) – passgenau unter dem Rahmen, so breit wie er
- Neue Bilder → kompletter Neustart nötig

## 0.36.6
- Holzknauf (Screenshot 25.11.): seine untere Hälfte lag als dunkler Fleck mit senkrechter Schnittkante auf dem Hauptast. Jetzt läuft der Knauf unterhalb des Medaillons weich im Ast aus (Deckkraft nach unten und zur Mitte hin auslaufend), Holz insgesamt heller (weniger Abdunklung an Spitze und Lochrand) – passt zum Ast statt davon abzustechen. Nur Bilder geändert → kompletter Neustart

## 0.36.5
- Zauberleiste: Ranke (Heilzauber) sprießt erst ab der Mitte des Knaufs – vorne an der Spitze ist der Knauf schmaler als die Ranke, sie stand dort in der Luft (Screenshot „Nachwachsen“; dort fehlte zudem der Knauf selbst = neue Bilder aus 0.36.3 erst nach komplettem Neustart geladen)

## 0.36.4
- PvP-Wappen am Ziel saß auf dem Elite-Drachen (rechts oben am Porträt) → jetzt links unten an der Balkenseite, unter der Stufen-Plakette; beide Plaketten bilden eine Spalte. Spieler (oben am Porträt) und Fokus unverändert

## 0.36.3
- Zauberleiste, linkes Ende nach Bens Skizze: das Medaillon sitzt jetzt in einem Holzknauf, der links spitz ausläuft (Tropfenform, Maserung fächert in die Spitze, Kanten leicht wellig wie Rinde) statt im dünnen Halbbogen aus dem unteren Ast. Ein einziges Bild (media/zauber_knauf.tga, Mahagoni-Fassung zauber_knauf_mahagoni.tga, erzeugt aus dem Ast-Strang mit /home/claude/art/knauf.py) → blendet ohne Streifen aus, Farbstimmung wie der Zweig. Größe so, dass die Oberkante bündig in den Zweig übergeht und das Loch unter dem Ring liegt; rechts offen, dort beginnt der Balken. Die Ranke bei Heilzaubern wächst aus der Knaufspitze über die Oberkante in den Zweig
- Neue Bilder → kompletter Neustart nötig

## 0.36.2
- Auren am Ziel einstellbar (Optionen → Einheiten → Auren am Ziel, wirkt sofort): Symbolgröße 16–44 px, Höchstzahl 4–32, Schwächungen an/aus und „nur meine eigenen“, Stärkungen an/aus und „bei Gegnern nur bannbare (Magie)“. Reihen brechen um, so breit wie der Zielrahmen, und wachsen nach oben; Stapelzahl wächst mit der Größe
- Uhr oben rechts griff nicht: Mondhain suchte nur Symbole klassischer Bauart (BuffButton1 …). Jetzt alle Bauarten (auch BuffFrame.auraFrames / AuraContainer); kennt das Symbol Ablauf und Dauer selbst, wird direkt daraus gestellt. Einzelne geheime Auren werden übersprungen statt das ganze Lesen abzubrechen. /mh buffs zeigt jetzt auch, wie viele Symbole gefunden wurden, wie viele eine Uhr haben und woher

## 0.36.1
- Stärkungen/Schwächungen oben rechts mit Uhr: der abgelaufene Teil wird dunkel (Tortenstück, das wächst), Zeit bleibt darunter. Forever verrät Restzeiten im Kampf nicht → außerhalb des Kampfs genau gelesen und je Symbolbild gemerkt; einmal gestellt läuft die Uhr im Kampf von selbst weiter. Neue Stärkungen im Kampf starten mit der zuletzt gemessenen Dauer, eigenes Nachwirken auf dich (z. B. Verjüngung) stellt die Uhr neu. Verschieben sich im Kampf die Plätze und ist das Symbolbild nicht lesbar, verschwindet die Uhr lieber, als falsch zu laufen. Waffen-Symbole (Öl, Wetzstein, Gift): Uhr aus der Restzeit, Gesamtdauer = größte gesehene
- Ziel-Auren: Uhr lief verkehrt herum (dunkel = Restzeit, eine 24-Minuten-Stärkung war fast schwarz) → jetzt dunkel = abgelaufen. Sind die Werte geheim, stellt Blizzards Dauer-Objekt die Uhr, wenn Forever es anbietet

## 0.36.0
- Neues Modul Wächter (Ersatz für die wichtigsten Weak Auras):
  - Nachbuffen: fehlt Dornen oder Mal der Wildnis (Gabe der Wildnis zählt mit), springt das Symbol als Medaillon (Zauber-Ring, runder Ausschnitt, Leuchten) über der Bildmitte auf – im goldenen Schnitt, wo der Blick über der Spielfigur liegt – und blinkt mit „nachbuffen!“, bis die Stärkung wieder drauf ist. Außerhalb des Kampfs ruhige Vorwarnung 30 s vorher mit Restzeit. Nicht bei Tod, Flugroute, Fahrzeug
  - Zeiten am Gegner: Krallenhieb und Feenfeuer (auch Tiergestalt) als Balken mit Symbol, Name und Restzeit zwischen Spieler- und Zielrahmen (Platz und Breite werden aus der Lücke gemessen, solange nicht verschoben); die letzten 3 s pulsiert der Balken = jetzt erneuern. Je Ziel gemerkt (beim Zurückwechseln wieder da), Tod des Ziels und Kampfende räumen auf
  - Forever verrät Auren im Kampf nicht: außerhalb wird genau gelesen und die echte Dauer gemerkt; im Kampf läuft eine Eieruhr ab dem erfolgreichen Wirken (Dornen auf andere zählt nicht für dich). Dauer notfalls aus der Zauberbeschreibung
  - Schablonen „Nachbuffen“ und „Zeiten am Gegner“; Optionen-Seite „Wächter“ (je Zauber an/aus, Vorwarnung, Probe zeigen)
- Neue Datei → kompletter Neustart nötig

## 0.35.4
- PvP-Wappen an Ziel, Spieler und Fokus: ist die Einheit PvP-markiert, sitzt eine runde Plakette an der äußeren oberen Porträt-Ecke (Ziel rechts, Spieler links, spiegelgleich; Fokus rechts) – Ring in Fraktionsfarbe (Allianz blau, Horde rot, Jeder gegen jeden gold), Wappen innen (Blizzards HUD-Symbol, notfalls das klassische). Aktualisiert bei Zielwechsel, beim An-/Ausschalten des eigenen PvP und wenn sich die Markierung anderer ändert. Abschaltbar: Optionen → Einheiten → Mehr

## 0.35.3
- Eigentliche Ursache gefunden: Forever lädt den HUD-Bearbeitungsmodus erst nach dem Login – beim Start gab es EditModeManagerFrame noch nicht, darum hing keiner von Mondhains Haken daran (Fensterhöhe, ausgeblendete Blizzard-Vorschauen für Spieler/Ziel/Gruppe, Schwächungen unter den Beispiel-Stärkungen). Neu: ns.OnEditMode wartet, bis das Fenster existiert (ADDON_LOADED + Nachsehen jede Sekunde), und hängt dann alles ein – auch wenn es gerade offen ist
- Fensterhöhe: setzt Blizzard die Höhe ständig zurück (Tauziehen), gibt Mondhain für dieses Öffnen nach statt zu flackern; nie tiefer als der Bildschirmrand
- /mh hud an · /mh hud aus (statt nur Umschalten); /mh hud info zeigt zusätzlich, ob eingehängt und ob Blizzard zurücksetzt

## 0.35.2
- HUD-Bearbeitungsmodus, zweiter Anlauf (Screenshot: „Kampf“ und „Verschiedenes“ hingen weiter unter dem Fenster, die Knöpfe mitten im Inhalt): 0.35.1 hat Kästen, die bis zum unteren Rand gespannt sind, samt ihrem Inhalt übersprungen – also genau die Häkchen. Jetzt wird jede Kante einzeln geprüft (bleibt sie beim Wachsen stehen?), durch den ganzen Rahmenbaum bis 8 Ebenen tief; gespannte Kästen zählen selbst nicht, ihr Inhalt schon. Platz für die Knopfleiste wird aus den unten festgemachten Knöpfen gemessen. Setzt Blizzard die Höhe neu, passt Mondhain gleich danach wieder an
- /mh hud info (bei offenem HUD-Bearbeitungsmodus): zeigt Höhe, gemessenen Inhalt, unterstes Teil, Knopfleiste, Anker und Soll-Höhe
- Stärkungen/Schwächungen im HUD-Bearbeitungsmodus: Blizzard zeigt dort Dutzende Beispiel-Stärkungen, die über die Schwächungen liefen → solange der Modus offen ist, stehen die Schwächungen direkt unter der letzten Beispielreihe, danach wieder an ihrer Schablone

## 0.35.1
- HUD-Bearbeitungsmodus repariert: die Höhenanpassung aus 0.34.1 schaukelte sich auf – Rand und Hintergrund hängen am unteren Fensterrand und wuchsen mit, alle 0,3 s kamen 56 px dazu, bis das Fenster zerstört war. Jetzt zählt nur Inhalt, der von oben her hängt; Blizzards eigene Höhe ist die Untergrenze, nie höher als der Bildschirm, beim Schließen bekommt das Fenster seine Originalhöhe zurück
- /mh hud schaltet die Anpassung an/aus (aus = Blizzard-Original, zum Vergleichen)

## 0.35.0
- Neues Modul Beute: automatisch plündern (Blizzards Einstellung, in den Optionen an/aus); bei guter Beute (ab Grün, umschaltbar Blau/Lila) ein kleiner Hinweis im Mondhain-Look mit Symbol, Name in Qualitätsfarbe und Herkunft („aus Wildschrammyeti · Feralas“, beim Sammeln z. B. „Kürschnern: …“, Quest-Belohnungen erkannt). Grau/Weiß bleibt still. Bis zu 5 Hinweise gestapelt, je 7 s, Maus drüber hält sie an und zeigt den Tooltip, Umschalt-Klick verlinkt im Chat, Klick schließt. Schablone „Beute-Hinweise“ im Bearbeitungsmodus
- Herkunft bleibt am Gegenstand: im Tooltip steht später „Beute: Wildschrammyeti · Feralas · 24.11. 18:31“; /mh beute listet die letzten 15 Funde
- Optionen: neue Seite „Beute“ (an/aus, automatisch plündern, Hinweise, Tooltip-Zeile, Schwelle, Probe-Hinweis)
- Neue Datei → kompletter Neustart nötig

## 0.34.7
- Stärkungen: Sortierung neu – statt Blizzards Plätze umzuverteilen (das ließ Lücken stehen, z. B. nach Rudelführer beim Verlassen der Bärengestalt, und sprang alle 0,3 s hin und her) ordnet Mondhain die Symbole selbst in einem festen Raster: rechts oben beginnend, Waffen-Symbole, lange Stärkungen, dann Kurzes/HoTs ganz links; Schwächungen darunter. Läuft sofort bei jeder Änderung (Blizzard setzt/zeigt/versteckt ein Symbol), kein Hin-und-her mehr. Dauerhafte Stärkungen werden nicht mehr fälschlich als „kurz“ erkannt (alter Ablaufwert am wiederverwendeten Symbol)
- Schwungtimer (alle drei) direkt unter dem Spielerrahmen, untereinander, so breit wie der Rahmen (centerBlock.swingUnderPlayer)

## 0.34.6
- Dornen-Leiste: im HUD-Bearbeitungsmodus nicht zu greifen → Mondhain übernimmt sie wieder, diesmal ohne Umhängen: die Leiste wird nur an eine eigene Schablone „Dornen-Leiste (Abklingzeiten)“ geheftet (220×30, gut greifbar); setzt Blizzard sie woanders hin, wird sie zurückgeheftet. Verschieben im Mondhain-Bearbeitungsmodus

## 0.34.5
- Stärkungen sortiert: Heilung, HoTs und alles mit höchstens 60 s Restzeit stehen ganz links, lange Stärkungen (Mal, Dornen, Essen …) rechts. Blizzards Plätze bleiben, die Symbole werden darauf neu verteilt (direkt nach Blizzards Anordnen, zur Sicherheit alle 0,3 s). Restzeit aus Blizzards Symbol, notfalls aus dem Zeittext. Abschalten: auras.healFirst = false
- Dornen-Leiste bestätigt: BuffBarCooldownViewer (Abklingzeitmanager) – bleibt bei Blizzard, Verschieben im HUD-Bearbeitungsmodus + Speichern

## 0.34.4
- Stärkungen/Schwächungen über Blizzards eigene Leiste: Forever gibt Auren im Kampf an Addons überhaupt nicht heraus (alle vier Lesewege leer) – Blizzards Leiste liest sie selbst und funktioniert im Kampf. Mondhain setzt sie an seinen Platz (Schablonen „Stärkungen“/„Schwächungen“), skaliert sie auf die eingestellte Symbolgröße und gibt ihr den Mondhain-Look (beschnittene Symbole, dunkler Rand, Zeit/Anzahl mit Kontur). Klassisch hängen die Symbole an der Waffenverzauberungs-Leiste – die wandert mit. Eigene Symbole nur noch im Test zum Ausrichten; alter Weg: auras.blizzardMode = false

## 0.34.3
- Stärkungen im Kampf: Forever gibt sie über den üblichen Weg (nach Nummer) im Kampf nicht heraus → neue Stärkungen (z. B. Nachwachsen) erschienen nicht. Jetzt vier Lesewege nacheinander (Nummer, ForEachAura, Plätze, klassisches UnitAura) und ein eigenes Gedächtnis aus Blizzards UNIT_AURA-Meldungen (neue/geänderte/entfernte Auren kommen dort auch im Kampf mit). Ist im Kampf gar nichts lesbar, bleibt die Anzeige stehen, Abgelaufenes wird aber ausgeblendet
- /mh buffs: zeigt, welcher Weg gerade wie viele Stärkungen liefert (am besten im Kampf aufrufen)

## 0.34.2
- Stärkungen oben rechts: im Kampf ausgelaufene Stärkungen (z. B. Nachwachsen, Verjüngung) blieben als Symbol stehen. Ursache: die „im Kampf nichts lesbar → Bisheriges stehen lassen“-Regel griff auch, wenn die Liste wirklich leer war, und das Auslaufen wird im Kampf nicht immer gemeldet. Jetzt: stehen lassen nur, wenn das Spiel mit einem Fehler antwortet; abgelaufene Symbole lösen sofort ein Neulesen aus; dazu Sicherheitsnetz (im Kampf alle 0,5 s, sonst jede Sekunde neu lesen)

## 0.34.1
- Dornen-Timer & Co. (Blizzards Abklingzeitmanager): bleiben wieder bei Blizzard und werden im HUD-Bearbeitungsmodus verschoben – das klappt dort (Video), während Mondhains Schablone nur noch als Geist in der Mitte hing (zwei Systeme haben sich gestritten). Wer Mondhain ranlassen will: ns.db.manageCooldowns = true
- HUD-Bearbeitungsmodus: mit „Erweiterte Optionen“ ragten Kampf/Verschiedenes unten aus dem Fenster, die Knöpfe standen mitten in den Häkchen – Fensterhöhe passt sich jetzt dem Inhalt an

## 0.34.0
- Charakterfenster (neues Modul): neben jedem Ausrüstungsteil steht seine Verzauberung zur Mitte hin – linke Spalte rechts daneben, rechte Spalte links daneben, Waffenhand links, Schildhand darunter, Distanz rechts; grün = dauerhaft, hellblau = auf Zeit (Öl, Wetzstein). Liest Tooltip-Daten (neuere Schnittstelle oder unsichtbarer Tooltip), notfalls die erste grüne Zeile, die kein „Anlegen:“/„Benutzen:“/Set-Text ist
- Charakterfenster 150 px breiter: rechte Spalte rückt nach außen, Modell, Werte, Name und Waffen zur neuen Mitte (gemessen, nicht geraten); Mondhain-Look: dunkler Grund mit Holzrahmen statt Pergament (auch auf den anderen Reitern), Rand jedes Teils in Qualitätsfarbe, Schließen-Knopf in der Ecke; der breitere Grund zieht das Fenster mit. /mh charakter schaltet das Ganze ab (nach /reload)
- Schwungtimer im Mondhain-Look: Forevers Balken behalten ihre Funktion, bekommen dunkle Spur, Bernstein-Füllung (Schildhand Eichenholz, Distanz Mondlicht), helle Vorderkante, schmalen Holzrahmen, klare Schrift; sitzt wieder über dem Zauber-Zweig samt Rankenlaub (die Höhenangabe dafür fehlte seit dem Umbau)
- Abklingzeitmanager (z. B. Dornen): Rahmen werden auch unter abweichenden Namen gefunden, jede weitere „…CooldownViewer“-Leiste bekommt eine eigene Schablone; leere Leisten haben eine gut greifbare Schablone (160×28); /mh rahmen listet alle Abklingzeit-Rahmen im Spiel
- Fenster-Verschieben: Ziehen-Logik für andere Module nutzbar
- Hain-Tafel: kein „Klick: …“ mehr in den Tooltips (Haltbarkeit, Gilde, Gold); Taschen-Zeile ohne Tooltip – die Zeilen sind einfach klickbar
- Mondhain-Knopf (und Kartenknopf): Tooltip steht seitlich daneben zur Bildschirmmitte hin statt über dem Knopf
- Neue Datei → kompletter Neustart nötig

## 0.33.3
- Vorratsleiste: höchstens 8 Fächer, 4 je Reihe – das fünfte beginnt unter dem ersten (senkrecht: 4 übereinander, dann Spalte rechts daneben); erste Reihe bleibt an ihrem Platz
- Bearbeiten (/mh vorrat): Gegenstand aus der Tasche auf ein Fach ziehen → davor (linke Hälfte) oder dahinter (rechte Hälfte) einfügen, grüne Linie zeigt die Stelle; schon angeheftete Gegenstände so verschieben; [+] hängt hinten an und verschwindet bei 8; volle Leiste meldet sich
- Optionen: „Höchstens so viele Fächer“ 1–8

## 0.33.2
- Zauber-Ast links wie rechts: der Zweig wächst bündig aus dem unteren Ast unter dem Medaillon, steigt links im Halbbogen herum und läuft oben gerade weiter; Medaillon sitzt mittig darin, Spur/Füllung füllen auch den Halbbogen (Maske). Platz: erste Stelle rechts vom Hang, an der der untere Ast unter dem ganzen Bogen flach liegt
- Ranke (Heilzauber) startet unten am Ast, rankt um das Medaillon und dann nach rechts; die Füllung folgt ihrer Spitze
- Schrift bei Ranke 3,5 px tiefer (Laub hängt in den Balken)
- Rechter Bogen enger und knubbelig: in der Biegung bis 1,5-fach verdickt wie ein Knöchel, kein dünner Auslauf mehr

## 0.33.1
- Zauber-Ast: Medaillon sitzt jetzt wirklich in der Ecke – der Zweig wächst aus dem Hang, legt sich links und oben eng um den Ring und läuft dann gerade weiter (keine Holz-Füllung der Gabel mehr nötig); Balken beginnt am Medaillon mit gerader Oberkante
- Ranke nur noch bei Heilzaubern (Blizzard „hilfreicher Zauber“, sonst Namensliste: Nachwachsen, Heilende Berührung, Gelassenheit …); sie sprießt oben aus dem Medaillon. Herstellen und alles andere: nur Füllung
- Ende: kein Zurückziehen mehr – alles blendet gemeinsam aus (0,3 s); unterbrochen: rot/verwelkt kurz stehen, dann ausblenden. Damit das ohne Streifen geht: Balkenstücke stoßen genau aneinander, unter dem Bogen ein einzelnes Stück mit runder Maske, Zweig und Ranke nur an echten Knicken verlängert

## 0.33.0
- Herstellen: Medaillon zeigt den hergestellten Gegenstand statt Blizzard-Logo (Rezeptdaten, sonst klassisches Berufe-/Verzauberfenster, sonst Gegenstand gleichen Namens); Balken und Schein in Berufsfarbe: Leder Sattelbraun, Schneiderei Seidenviolett, Schmiedekunst Glut, Alchemie Türkis, Verzauberkunst Arkan, Ingenieurskunst Messing, Kochkunst Herdfeuer, Erste Hilfe Karmin, Bergbau Erz, Juwelier Edelstein, Inschrift Tinte (sonst Gold). Erkennt Herstellen auch, wenn das Spiel es nicht meldet (offenes Berufefenster + Rezept gleichen Namens)
- Neues Modul Fenster: Blizzard-Fenster (Beruf, Charakter, Zauberbuch, Händler, Post, Bank, Gilde, Auktionshaus, Talente …) mit gedrückter linker Maustaste an freier Stelle verschiebbar; Platz bleibt gespeichert, auch wenn Blizzard das Fenster beim Öffnen zurückschieben will. Geschützte Fenster nicht im Kampf. /mh fenster setzt alle zurück
- Ast nicht mehr rissig/durchlässig: Holzband-Bilder (ast_strang, ast_strang_mahagoni) neu – geschlossene Silhouette statt löchriger Faser-Ränder, Löcher farblich aufgefüllt, Kante leicht abgedunkelt; an Knicken verlängert sich jedes Aststück genau so weit, wie der Knick braucht (vorher klafften außen keilförmige Spalten – sah wie Risse aus, v. a. an Schultern über Parkleiste und Hängen); Holzmuster läuft dabei bündig weiter; Glanzkante liegt ganz im Holz
- Neue Dateien + geänderte Bilder → kompletter Neustart

## 0.32.0
- Zauber-Ast geschlossen: der Zweig biegt sich am Ende als Bogen zurück in den Ast (Viertelellipse, am Ende wieder dünner); Balken und Spur folgen dem Bogen, Restzeit sitzt innen vor dem Bogen
- Wachsende Ranke: mit dem Fortschritt wächst das gemalte Lianenbündel (wie beim Erfahrungs-Ast) vom Medaillon aus um den Zweig, Knospe leuchtet an der Spitze. Danach ziehen sich Ranke und Füllung zum Medaillon zurück (0,35 s), dann blenden Zweig und Medaillon aus. Unterbrochen: rot, Ranke verwelkt braun, kurz stehen, dann zurück
- Tooltips auf Spieler, Ziel, Fokus, Ziel des Ziels und Begleiter beim Drüberfahren
- Neues Modul Tooltip: fester Anker (Schablone „Tooltip“ im Bearbeitungsmodus, Standard rechts über dem Questtracker); alle Tooltips an Blizzards Standardstelle hängen dort, wachsen von der Ecke zur Bildschirmmitte. Mondhain-Look: dunkler Grund + Holzrahmen für GameTooltip, Gegenstands-Links und Vergleichs-Tooltips
- Eingehende Heilung in Spieler-, Ziel-, Fokus- und Gruppenrahmen: eigene Heilung kräftig grün, fremde blasser, Schilde als heller Schimmer dahinter, Heil-Absorbs dunkelrot im Leben, helle Kante rechts bei Überheilung. Balken hängen aneinander statt gerechnet zu werden → funktioniert auch mit geheimen Werten (dann eigene/fremde in einem Abschnitt). Schrift liegt über der Vorschau
- Neue Datei → kompletter Neustart nötig

## 0.31.9
- Zauber-Ast: Medaillon als runde Kappe ganz links in der Ecke – so groß wie der Balken hoch ist (+5 px Überstand auf Zweig- und Astkante), so weit links, wie der Kreis zwischen Zweig und Hang passt. Die schmale Gabel links davon wird mit Holz gefüllt, Zweig und Ast wachsen dort zusammen – das Symbol sitzt damit genau in der Ecke. Balken beginnt am Medaillon. Schein nur noch als schmaler Hauch um den Ring

## 0.31.8
- Zauber-Ast: Medaillon sitzt jetzt am Anfang des Balkens, eingeklemmt in die Gabel zwischen Zweig und abfallendem Ast (Größe passt sich der Lücke an); Balken und Füllung beginnen am Medaillon, links davon bleibt die Gabel offen. Schrift rechts daneben. Schein rund statt eckig

## 0.31.7
- Zauber-Ast: Symbol als Medaillon – rundes Symbol (Ränder beschnitten), Holzring aus dem Ast-Holz mit mondsilberner Innenkante, sanft pulsierender Schein in Zauberfarbe (rot bei Unterbrechung). Neue Bilder zauber_ring.tga, rund_maske.tga
- Schrift sitzt in der Lücke zwischen Zweig und Ast, gemessen an der Stelle, wo sie steht (vorher konnte sie auf dem Ast landen); Zweig 6 px höher für Platz; reicht es trotzdem nicht, steht sie über dem Zweig
- Keine Ranken-Schnörkel mehr auf dem Ast unter dem Zauber-Ast

## 0.31.6
- Aktionstasten: Drücken ohne genug Wut/Energie ließ die Taste orange-rot getönt hängen (die Taste hatte sich selbst auf „aktiv“ geschaltet, kein Ereignis nahm das zurück). Jetzt wird nach jedem Druck der echte Zustand gesetzt; Tönung erscheint nur noch, solange der Zauber wirklich läuft (z. B. Automatischer Angriff)

## 0.31.5
- Zauber-Ast: Füllung liegt jetzt unter Ast und Zweig, deren Rinde deckt die Kanten → keine Treppenstufen mehr am Ansatz; im geraden Teil ein einziges Rechteck; am Ende kein streifiges Ausblenden mehr (Erfolg: Balken sofort weg, Zweig blendet kurz aus; unterbrochen: rot halten, dann weg)
- Stärkungen/Schwächungen: verschwinden im Kampf nicht mehr (Forever liefert dort teils keine Daten – die Anzeige bleibt stehen) und werden nach dem Kampf sofort neu gelesen

## 0.31.4
- Zauber-Ast besser lesbar: dunkle Spur über die ganze Länge, satte deckende Füllung ohne Streifenmuster, Name und Restzeit größer mit Kontur (Zeit innen am rechten Ende), Zaubersymbol größer

## 0.31.3
- Händler: Mauszeiger wird über den Kacheln zum Kauf-Säckchen wie bei Blizzard (rot, wenn zu teuer)

## 0.31.2
- Fix Händler leer bei Waren mit Goldpreis: Forever kennt GetCoinTextureString nicht mehr – eigene Münzanzeige (ns.CoinString), auch für Reparaturkosten und Kontobuch
- Händler: ein fehlerhafter Gegenstand bricht die Liste nicht mehr ab, Fehler wird einmal im Chat gemeldet

## 0.31.1
- Fix Händler: Filter „Zeigen“ steht bei jedem Händler wieder auf „Alle“ (vorher blieb z. B. „Bekannt“ hängen → leere Liste); Sortierung bleibt gemerkt
- Lässt ein Filter nichts übrig: Knopf „Nichts passt – alles zeigen“
- Ansicht ganz deckend, Blizzards Kacheln darunter unsichtbar (schimmerten durch)

## 0.31.0 – Zauber-Ast
- Beim Zaubern sprießt an der Schräge rechts der Karte ein Zweig aus dem Ast und läuft bis ans Ende der Aktionsleisten; der ganze Raum zwischen Zweig und Ast ist der Zauberbalken (füllt sich, Kanalisieren leert sich), helle Vorderkante, Zaubersymbol am Ansatz, Name und Restzeit
- Farben: Zauber grün, Kanalisieren türkis, nicht unterbrechbar grau, unterbrochen rot (welkt weg)
- Ersetzt Blizzards Zauberleiste (bei geheimen Zeiten springt Blizzards Leiste ein); Schwungtimer rückt über den Zweig
- Abschaltbar unter Optionen → Ast

## 0.30.5
- Fix: weiße „Zentimetermaß“-Striche auf dem Ast weg – Glanzkante, Schatten und Rankenlicht überlappten an jedem Teilstück und leuchteten dort doppelt; Aststücke überlappen nur noch minimal

## 0.30.4
- Ast klammert Leisten mit ein, die auf einem unteren Element aufsitzen (Parkleiste über dem Chat, Vorratsleiste): er legt sich dann über sie statt hindurchzulaufen; frei schwebende Leisten bleiben draußen

## 0.30.3
- Hain-Tafel: Maus über „Haltbarkeit“ zeigt jeden Gegenstand mit Haltbarkeit (schlechteste zuerst, farbig, aktuell/max) und die geschätzten Reparaturkosten

## 0.30.2
- Händler: Suchfeld nach rechts (nicht mehr unter dem Händlerkopf); Suche findet auch Werte aus dem Tooltip (z. B. „Ausdauer“, „Rüstung“)
- Filter als Ausklappmenü: Zeigen (Alle/Lernbar/Benutzbar/Bekannt), Platz (Kopf, Brust, Hände, Füße … mit Anzahl), Set (aus den Namen erkannt, mit Fortschritt bekannt/gesamt, Haken bei vollständigen Sets), alles zurücksetzen
- Sortierung ebenfalls als Ausklappmenü

## 0.30.1
- Händler wieder als Kacheln wie bei Blizzard (zwei Spalten, Seiten, Mausrad blättert), Suche/Filter/Sortierung bleiben
- Filter: Alle / Lernbar / Benutzbar / Bekannt; Sortierung: Händler / Lernbar zuerst / Name / Preis / Seltenheit
- „Lernbar“ = Rezept, Reittier oder Haustier, das du noch nicht kennst und benutzen kannst (warm hervorgehoben); bekannt grün, nicht benutzbar rot

## 0.30.0 – Händlerliste
- Beim Händler eine durchgehende Liste statt 10er-Seiten: Suchfeld, Filter (Alle / Unbekannt / Bekannt), Sortierung (Händler, Name, Preis, Seltenheit, Unbekannt zuerst)
- Bereits bekannte Rezepte, Reittiere usw. grün mit Haken, nicht benutzbare Waren rot; Zähler „x von y · z bekannt“
- Rechtsklick kauft (mit Blizzards Rückfrage bei Sonderwährung), Umschalt+Rechtsklick Menge, Umschalt+Linksklick Chatlink, Strg+Linksklick anprobieren; Rückkauf-Reiter unverändert
- Abschaltbar unter Optionen → Anordnung

## 0.29.3
- Blizzards HUD-Bearbeitungsmodus: von Mondhain ersetzte Blizzard-Fenster (Spieler, Ziel, Fokus, Begleiter, Gruppe, Schlachtzug, Stärkungen) werden dort nicht mehr als doppelte Vorschau gezeigt

## 0.29.2
- Blizzards Abklingzeitmanager in Mondhain-Rahmen: Leisten (z. B. „Dornen“), Stärkungs-Symbole, Wichtig, Nützlich – mit /mh verschieben frei verschieb- und skalierbar; Leisten starten mittig über der Krone
- Später geladene Blizzard-Teile werden nachträglich eingefangen

## 0.29.1
- Fix: Maus-Flächen von Erfahrungs- und Ruf-Ast folgen jetzt als schmale Streifen genau dem jeweiligen Ast (vorher ein großes Rechteck, Ruf lag über beiden)
- Tooltips erscheinen am Mauszeiger und nennen „Erfahrung“ bzw. „Ruf“ im Titel

## 0.29.0 – Ruf-Ast
- Dünnerer Ast direkt über dem Erfahrungs-Ast, umschlungen von einer blau-türkisen Liane (eigenes Bild liane_blau): so weit, wie der Ruf der verfolgten Fraktion in der aktuellen Stufe reicht; ohne verfolgte Fraktion kein Ruf-Ast; Maus drüber: Fraktion, Stufe, Fortschritt
- Blizzards Rufleiste wird ausgeblendet

## 0.28.3
- Übergang an der Gabelung wie in deinem Bild: das Lianenbündel franst nach links in vier dünne Ranken auf, die sich um den Hauptast schlingen (hinten vom Ast verdeckt) und am Ende zu Schnörkeln einrollen; Bündel setzt kräftiger an

## 0.28.2
- Lianenbündel wächst an der Gabelung dünn aus dem Hauptast heraus und wird erst allmählich voll; Spitze läuft schmaler aus (statt harter Kante)

## 0.28.1
- Erfahrungs-Ast mit deinem gemalten Lianenbündel (liane_strang, nahtlos gekachelt) statt der gezeichneten Stränge; Bündel blendet an den Enden weich ein/aus, ausgeruht = blass voraus

## 0.28.0 – Lianenbündel
- Erfahrungs-Ast nach deinem Vorbild: mehrere grüne Stränge winden sich umeinander und um den Ast (vorne hell, hinten dunkel), Schnörkel-Triebe, Blätter, kleine leuchtende Knospen; ausgeruht = blasses Bündel voraus
- Neues Bild: punkt (weicher Lichtpunkt)

## 0.27.2
- Liane Windung an Windung gewickelt: deckt den Erfahrungs-Ast so weit, wie die EP reichen, vollständig ab (die runde Schattierung jeder Windung ergibt die Rillen)

## 0.27.1
- Erfahrungs-Ast: statt Efeu-Blättern eine eng gewundene grüne Liane (vordere Windungen über dem Ast, hintere schauen an den Rändern hervor), kleiner Schnörkel an der Spitze; ausgeruht = blasse Windungen voraus
- Fix: Linksklick auf eine Quest öffnet die Karte jetzt direkt bei der Quest; Buch-Knopf öffnet das Questlog direkt (der sichere Klick auf den versteckten Mikroknopf kam nicht an)

## 0.27.0 – Erfahrungs-Ast
- Über dem Questtracker zweigt ein Seitenast nach rechts ab (mit Spalt zum Hauptast); Efeu rankt sich darum, je mehr EP, desto weiter – blasse Blätter voraus zeigen „ausgeruht“; auf Höchststufe ganz bewachsen; Maus drüber: EP-Tooltip
- Ersetzt den EP-Balken im Leistengrund und Blizzards EP-Balken
- Irrlichter aus; statt leuchtender Blätter zwei kleine Efeu-Büschel auf dem Ast (neue Efeu-Blätter)
- Keine Ranke mehr unter dem Erfahrungs-Ast

## 0.26.0 – Mahagoni und Tiefe
- Ast und Stamm in Mahagoni (eigene Bilder aus den Nachtelfen-Grafiken umgefärbt); Stamm dunkler und ruhiger
- Tiefe: weicher Schatten unter dem Ast auf dem Stamm, warme Glanzkante oben
- Schnörkel: vier dünne Ranken winden sich um den Ast (nur vordere Windungen sichtbar), rollen sich am Ende ein
- Farbstimmungen: Mahagoni, Mahagoni dunkel, Nachtelf (violett), Mondsilber, Waldgrün
- Optionen: Schatten/Glanz und Ranken einzeln abschaltbar

## 0.25.1
- Fix: Ast wurde nicht gezeichnet (Farbstimmung griff auf noch nicht gesetzte Einstellungen zu)
- Fix: Schwungtimer-Breite/Ausblenden liefen in einen Fehler (Leistenbreite falsch ermittelt) → Ausblenden außerhalb des Kampfes greift jetzt
- Fehler im Ast werden einmalig im Chat gemeldet statt still zu scheitern

## 0.25.0 – weniger Fläche
- Ast schlanker (28), liegt direkt auf den Oberkanten auf, Hänge kürzer → deutlich weniger Spielfeld verdeckt
- Schwung- und Zauberleiste nicht mehr in der Krone, sondern schwebend über dem Ast (nur bei Bedarf sichtbar)
- Schwungtimer verschwindet jetzt wirklich außerhalb des Kampfes; Mondsichel tritt im Kampf zurück
- Chat-Reiter mit fester Höhe berücksichtigt; Blätter kleiner
- Farbstimmungen: Nachtelf, Dämmerholz, Mondsilber, Waldgrün, Dunkel (Optionen → Ast)
- /mh ast zeigt, woran sich der Ast ausrichtet

## 0.24.0 – Nachtelfen-Grafiken
- Ast kräftiger (Dicke 34) mit sanften Hängen statt Stufen
- Ast mit eigener Rinde (violett, silbriges Mondlicht, Moos), nahtlos gekachelt
- Stamm darunter als durchgehende Rindenfläche (Helligkeit einstellbar)
- Schmuck: Mondsichel auf der Krone, Blätter am Ast, drei schwebende Irrlichter (je abschaltbar)
- Neue Bilder: ast_strang, stamm, mond, blatt/blatt2/blatt3, irrlicht

## 0.23.0 – der Ast
- Ein durchgehender Ast (Teldrassil) läuft über den ganzen unteren Rand und legt sich über Chat, Tafeln, Karte, Mittelblock mit Schwung/Zauber und Quests; Krone über der Mitte, Senken dazwischen
- Darunter durchgehender Stamm (dunkles Violett); Spieler, Ziel, Parkleiste und Menü bleiben draußen
- Wächst neu, sobald etwas verschoben wird; dicker links, läuft rechts dünn aus
- Ersetzt Wurzel, Umrankungen und Holzrahmen am unteren Rand; Tafeln und Leistengrund nur noch leicht vertieft
- Optionsseite „Ast“ (Dicke, Höhen und Tiefen, Deckkraft – wirken sofort)
- Platzhalter-Rinde aus dem Wurzelstrang, bis die Nachtelfen-Grafiken da sind

## 0.22.0 – ruhige Mitte
- Dunkler Grund hinter den drei Leisten, von der Wurzel umrankt; rechte Tafel oben/unten bündig daneben
- Ranken in der Mitte entfernt (Bogen, Triebe, EP-Ranke); stattdessen schmaler EP-Balken im Grund
- Schwung- und Zauberleiste gestapelt direkt über dem Block, so breit wie die Leisten; Schwungtimer nur im Kampf
- Ziel steht spiegelgleich zum Spieler (folgt beim Verschieben)
- Tastenkürzel kleiner und gedämpft, abschaltbar; Gestaltleiste füllt die Tafel unten mittig
- Rechte Tafel ohne Titel und Platzhalter
- Verschiebe-Schablonen liegen unter den Optionen (Ebene HIGH), Optionen springen nach vorn
- Neue Optionsseite „Mitte“

## 0.21.3
- Optionen und Kontobuch liegen immer vor den Verschiebe-Schablonen

## 0.21.2
- Tafeln selbst verschiebbar (und per Mausrad skalierbar); „Tafeln zurück an ihren Platz“ unter Karte
- Verschiebe-Schablonen dunkler, gedecktes Blau
- Rechtsklick auf eine Schablone öffnet die Einstellungen des Bereichs; 100 % jetzt Umschalt + Rechtsklick

## 0.21.1
- Tafel-Klicks (Haltbarkeit, Gilde, Taschen) öffnen die Fenster jetzt direkt; Charakter/Gilde nicht im Kampf
- Rechte Tafel reicht bis auf den Wurzelstrang hinunter

## 0.21.0
- Tafeln wachsen aus der Wurzel (umrankt statt flacher Rahmen)
- Linke Tafel: Haltbarkeit (→ Charakter), Gilde online mit Liste (→ Gildenfenster), Gold mit Sitzungsbilanz (→ Kontobuch), Taschenplätze (→ Taschen)
- Kontobuch pro Charakter: Einnahmen/Ausgaben nach Art, Zeiträume Sitzung bis gesamt
- Mikro-Knopf unten rechts in der Karte klappt die Mikroleiste aus; Taschenleiste ausgeblendet
- Gestaltleiste in der rechten Tafel; Addon-Beutel liegt vor dem Wurzelknoten

## 0.20.1
- Linke Tafel bündig mit dem Chat, rechte Tafel neben den Aktionsleisten (Höhe der drei Reihen)
- Chat-Eingabezeile so breit wie der Chat; Parkleiste auf 80 %

## 0.20.0
- Questtracker: Linksklick öffnet die Karte, Rechtsklick-Menü mit Teilen und Abbrechen (eigene Rückfrage), Mittelklick pinnt; Umbau im Kampf wird nach dem Kampf nachgeholt
- Tafeln links und rechts neben der Karte (Platzhalter); Vorratsleiste rückt neben die rechte Tafel
- Mulde ersetzt durch Wurzelbogen über die oberste Tastenreihe; Wurzelbett links bis zur ersten Taste, rechts gespiegelt bis unter den Tracker; EP-Ranke direkt unter den Leisten

## 0.19.2
- Wurzel liegt ganz hinten; Chat-Schleier ohne harte Kanten (weicher Auslauf oben/rechts)
- Wurzelbett 240 hoch
- Wurzel umrankt den Questtracker (Strang + Eckknoten), Dicke einstellbar

## 0.19.1
- Wurzelbett links hinter Chat und Karte (Gemini-Grafik), Breite folgt den Leisten

## 0.19.0
- Wurzel: Strang, Kartenknoten, Mulde unter den Leisten, Triebe hinter Spieler/Ziel, Wurzelende rechts
- EP-Ranke in der Mulde mit Ausgeruht-Knospe und Tooltip; Blizzard-EP-Balken aus
- Leisten, Schwungtimer, Zauberbalken, Absteigen-Knopf ~20 höher
- Optionen: Kachel „Wurzel“, Startseite mit 5 Kacheln pro Reihe

## 0.18.x
- Eigene Stärkungen/Schwächungen oben rechts (größer, Restzeit, Schwächungsfarben, Rechtsklick entfernt außerhalb des Kampfes)
- Testmodus Stärkungen (je zwei Reihen)
- Kampfanzeige neu: „Kampf“ in Morpheus-Schrift, Ranken wachsen; „Kampf verlassen“, Ranken ziehen sich zurück

## 0.17.0
- Kampfanzeige mitten im Bild, gekreuzte Schwerter am Spielerfenster
- Testmodus für Gruppe und Schlachtzug

## 0.16.0
- Gruppenfenster (Gruppe + Schlachtzug), Klickzauber (Rechtsklick = Verjüngung, Editor in den Optionen)
- Mouseover-Aufkleber je Zauber und Gestalt (nur Freunde)
- Holzrahmen aus Einzelteilen (9-Slice) an Einheitenfenstern, Karte, Questtracker, Optionen
- Zahlen mit Tausenderpunkt, ab Million „M“; Absteigen-Knopf links neben Leiste 1

## 0.15.x
- Einheitenfenster: Spieler, Ziel (Stufen-Plakette, Elite-/Rare-Drache, Auren), Ziel des Ziels, Begleiter, Fokus
- Druiden-Mana in Gestalt, Kombopunkte; Aussehen einstellbar (Farbstärke, Hintergründe, Schrift)

## 0.14.0
- Wandeltasten-Kennzeichnung frei einstellbar (Rahmen/Ecke/Unterstrich/Blatt, Dicke, Aufleuchten)

## 0.13.x
- Eigener Tastenbelegungs-Modus (Strg/Alt/Shift, Maustasten, Mausrad)
- Vorratsleiste selbst bestücken (Item-ID, Name, Shift-Klick), Item-ID im Tooltip
- Addon-Beutel unten links in der Karte; Chat-Hintergrund einstellbar, Rechtsklick auf Chat-Reiter → Mondhain-Optionen

## 0.12.x
- Optionen als Bildübersicht mit Kacheln; Menüknopf (Rechtsklick Menü, Strg+Rechtsklick Reload)

## 0.11.x
- Schlanker Chat, Reiter Allgemein · Kampflog · Handel; Verfolgung/Post an der Karte

## 0.10.x
- Vorratsleiste, Parkleiste, Gestaltleiste, Tastenzahl je Leiste einstellbar
- Grundaufstellung, eckige Minikarte, Schwungtimer eingebunden

---

# Greifzeit
- 1.14.1 Historie: Start/Ziel robust erfasst, „»“ statt Pfeil, „?«-Einträge bereinigt
- 1.14.0 Erster Flug, Reiter Historie, /greif historie

## Greifzeit 1.16.0
- Flugtimer: im Flug ein kleines Fenster mit Ziel, Restzeit und Fortschrittsbalken in Fraktionsfarben; Dauer je Strecke aus früheren Flügen aller Charaktere (Ausreißer wie Ladebildschirme zählen nicht: dann gilt der schnellste Flug). Unbekannte Strecke: zählt hoch, ab dem nächsten Mal bekannt. Fenster mit der Maus verschiebbar; /greif timer an/aus, /greif timer reset

## Greifzeit 1.15.0
- Wappen-Abfrage am Flugmeister: neben den Hauptstädten „Andere …“ mit allen Fraktionen aus dem Ruf-Fenster (Menü nach Rubriken), dazu „Keins“
- Fraktions-Wappen: Hauptstadt-Fraktionen mit Stadtwappen, übrige mit passendem Spielsymbol (wird im Spiel auf Vorhandensein geprüft, sonst Ersatzsymbol)
- Flusslande/Riverglades: Vorschlag „Bruderschaft des Pferdes“; bisherige Antwort dort einmalig zurückgesetzt
- „ändern“ neben dem Wappen im Fenster und /greif hier: Wappen für das aktuelle Gebiet neu wählen


## To-Do
- Großer Patch (Ben 30.11., gesammelt): Einheitenfenster aktualisieren sich im Kampf nicht (Debuffs usw.) – Forever verschlüsselt Auren im Kampf; ElvUI kann es → dessen Weg nachbauen (ElvUI 16.02 liegt vor: oUF-Aurenanzeige mit verschlüsselten Werten)
- Multibox nächster großer Patch (Ben 30.11., gesammelt, noch nicht gebaut):
  · Fernsteuerung zeigt, welche Fähigkeit der Mitläufer gerade gewirkt hat (Mitläufer funkt seine Zauber), dazu Reihe der Folge mit Abklingzeit-Uhr im Hintergrund jedes Symbols
  · Steves Folge: Siegel des Befehls, Richturteil, Heiliger Stoß, Weihe, Richturteil, Heiliger Stoß, Weihe, Hammer der Gerechtigkeit, Richturteil, Heiliger Stoß
  · Abklingzeiten: Richturteil 8 s, Heiliger Stoß 10 s, Weihe 8 s, Hammer der Gerechtigkeit 60 s; Siegel des Befehls läuft 30 s (Siegel der Rechtschaffenheit als Dauersiegel)
  · Neustart fester Takt 30 s (ggf. 60 s zum Siegel-Wechsel) – im Kampf nur per Alt+Taste möglich, Wächter erinnert
  · Bleibt feste Folge (Warten bei Abklingzeit ist gewollt – kein Tastenspam); Richturteil verbraucht in Forever das Siegel nicht
