# Mondhain-Projekt – Anweisungen für Claude Code

Ben (Projektleiter) entwickelt mit Claude (Fachmann) WoW-Addons für **WoW Forever**
(nicht Classic, nicht Retail). Sprache: Deutsch, du-Form.

## Zusammenarbeit – feste Regeln

- **Kurze Antworten mit Ergebnissen**, keine langen Erklärungen.
- **Bauen/Hochladen nur nach dem Wort „Freigabe“.** „Bau mal“, „das können wir bauen“
  o. Ä. zählen NICHT. Am Code arbeiten ist immer okay – Pakete, Vorabversionen,
  Push auf `main` (= Release) nur mit „Freigabe“. Nicht ständig nachfragen, ob gebaut
  werden soll; Ben sagt es von selbst. Keine „Soll ich …?“-Fragen am Ende.
- Änderungen sammeln, in größeren Paketen ausliefern.
- Vorabversionen fortlaufend nummerieren: `Mondhain-Vorab-v1.54-01`, `-02` …
- Nicht dazusagen, dass etwas „nicht im Spiel getestet“ ist.
- **Multibox-Leiste, Taste 2 ist FEST:** Leader beritten → Reittier, sonst folgen;
  folgt schon → Folgen stoppen + Reittier; im Kampf immer folgen. Nur ändern, wenn
  Ben es ausdrücklich sagt.
- WowUp-Updates nur bei geschlossenem Spiel; bei neuen Dateien neu starten,
  sonst reicht `/reload`.

## Repo und Release

- GitHub: `donniexh/Mondhain`, Branch `main`.
- Ordner = Addons: `Mondhain`, `Mondhain_Multibox`, `Mondhain_<Klasse>` (Gewänder),
  `HowToQuest`, `Greifzeit`, `Greifzeit_Raetsel`, `Lagerfeuergeschichten`, `SaurierAlarm`.
- **Release-Ablauf (nur mit Freigabe):**
  1. Versionen in den `.toc` erhöhen; in `Mondhain/Mondhain.toc` `## X-Paket: v1.xx` hochzählen.
  2. CHANGELOGs: Abschnitt „## Nächster Patch“ in die Version umbenennen.
  3. `releases/Release-v1.xx.md` schreiben (kurz, Ben-Ton, neue Dateien/Addons → Hinweis „bei geschlossenem Spiel aktualisieren“).
  4. Commit + Push auf `main`. Der Workflow `.github/workflows/release.yml` baut die
     Sammel-Zip und legt das Release an, wenn es die Version noch nicht gibt.
  5. Neues Addon? In der Zip-Liste im Workflow ergänzen.
- Commits mit `Co-Authored-By`-Zeile.

## Technik

- Interface 16001 (Forever, Retail-Unterbau): `C_Container`, `C_Item`, `C_Map`,
  `C_UnitAuras`, `MenuUtil`, `AddonCompartmentFrame`. Manche Werte können
  „secret“ sein → `issecretvalue(v)` prüfen, vor Vergleichen absichern.
- Lua-Syntax prüfen: `luac -p datei.lua` (oder `texluac -p`).
- Geschützte Aktionen (Bewegen, Autolaufen, Handel bestätigen) sind für Addons
  gesperrt; Zielen/Markieren nur über sichere Knöpfe (`SecureActionButtonTemplate`)
  und nicht im Kampf umbauen.
- Mondhain-API für Begleit-Addons: `MondhainAPI.SkinPanel`, `.SkinTextButton`,
  `.SkinTitle`, `.MakeMovable`. Greifzeit-API: `GreifzeitAPI.IsFlying`,
  `.OnTakeOff(fn)`, `.OnLand(fn)`, `.MenuItems`.
- **Fehlersuche:** Gespeicherte Daten liegen in `WTF/Account/<ACCOUNT>/SavedVariables/<Addon>.lua`
  – dort nachsehen statt raten (z. B. `Mondhain.lua` → `campSit.log` für den
  Lagerfeuer-Knopf, `SaurierAlarm.lua` für Sichtungen).

## Offene Punkte

- **Tavernenzauber 2.0** – Spezifikation: `docs/Tavernenzauber-2.0.md`.
- **Tavernenzauber Signaturkarten:** Vorschlag `docs/Tavernenzauber-Signaturkarten-Vorschlag.md` – erst nach Bens Entscheidung einbauen.
- **Tavernenzauber Paket 5** (`docs/Tavernenzauber-Paket5.md`) ist drin: Händler/Booster, Deck 15, XP, Talente. Neue Werte in Duell.lua stehen in der Tabelle `C5` (Hauptteil ist am Limit von 200 lokalen Variablen – keine neuen `local` auf oberster Ebene). Talent-Ränge sind 30, nicht „ca. 45“; Hand-Ast hat nur 6 Ränge vor dem Abschluss.
- **Grabräuber / Kerkerläufer gestrichen** (Ben 08.12.: hat nicht gezündet) – nicht wieder einbauen.
- **Später (nicht bauen):** Anführer-Familie, neues Mondhain-Menü.
- Lagerfeuer-Knopf (Mondhain/Modules/CampSit.lua) beobachten: Protokoll per
  `/mh lagerfeuer` bzw. in den SavedVariables.
- Gruppen-Auren im Schlachtzug testen; Schamane/Priester-Artefakte;
  Jäger/Magier-Gewänder; Einführung und Menü ganz am Ende.
