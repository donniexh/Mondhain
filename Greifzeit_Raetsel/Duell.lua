-- Greifzeit – Rätsel: Tavernenzauber 2.0 (Ben 01.12., Umbau 03.12. nach docs/Tavernenzauber-2.0.md)
-- Kartenspiel nach Art von Triple Triad, mit WoW-Bildern. Eigene Umsetzung, eigener Name.
--
-- 3 × 3 Felder, jeder hat 5 Karten. Jede Karte hat vier Werte (oben, rechts,
-- unten, links; A = 10). Höherer Wert an der gemeinsamen Kante dreht die
-- Nachbarkarte. Am Ende zählt, wem mehr Karten gehören (Brett + Hand).
--
-- 2.0: 60 Karten in 6 Familien + 8 Legendäre, Wirte mit Themendecks je nach
-- überflogener Zone, Hausregeln (Gleich, Kette, Sturz, Verdeckt), Elementfelder,
-- Paare. Beute nur im Flug: 1 aus 3 verdeckten Karten, höchstens 3 neue am Tag,
-- Doppelte → Splitter. Neustarts pro Flug begrenzt, Aufgeben = Niederlage.

local Kit = GreifzeitRaetselKit
local WHITE8 = "Interface\\Buttons\\WHITE8x8"
local FONT = "Fonts\\FRIZQT__.TTF"
local I = "Interface\\Icons\\"
local BLUE, RED = { 0.2, 0.55, 1 }, { 1, 0.25, 0.25 }
local PINK, CYAN, YELL, GREEN = { 1, 0.18, 0.75 }, { 0.15, 0.95, 1 }, { 1, 0.92, 0.15 }, { 0.3, 1, 0.4 }
local ORANGE = { 1, 0.6, 0.15 }

local W, H = 900, 640                         -- groß: Felder 140, Handkarten 88 (Ben 04.12.)
local LAYOUT = 2                              -- bei neuer Fenstergröße hochzählen → einmal mittig
local SCALE_MIN, SCALE_MAX = 0.7, 1.5
local HAND = 7                                -- 3×3: 7 Karten je Seite
local HAND_MAX = 8                            -- 4×4 (Bosse): 8 Karten, 8. Deckplatz
local W3, H3, W4, H4 = 900, 640, 1150, 780    -- Fenster für 3×3 / 4×4
-- Feldgröße des laufenden Spiels (3×3 normal, 4×4 bei großen Bossen)
local DIM, CELLS = 3, 9
local function setDim(n) DIM, CELLS = n, n * n end
local MEDIA = "Interface\\AddOns\\Greifzeit_Raetsel\\Media\\Tavernenzauber\\"
local RAR_FILE = { "Rahmen_grau", "Rahmen_gruen", "Rahmen_blau", "Rahmen_lila", "Rahmen_orange", "Rahmen_uralt" }
local FAM_FILE = { wild = "Fam_Wildtiere", drache = "Fam_Drachkin", untot = "Fam_Untote", element = "Fam_Elementare",
    daemon = "Fam_Daemonen", mechanik = "Fam_Mechanik", qiraji = "Fam_Qiraji" }

---------------------------------------------------------------------------
-- Karten
---------------------------------------------------------------------------
-- Seltenheit: 1 grau, 2 grün, 3 blau, 4 lila, 5 legendär, 6 uralt (nur C'Thun)
-- Wertebudget (Summe der Kanten): grau 8–12, grün 12–16, blau 16–20, lila 20–24, legendär 25–28
local RAR_COL = { { 0.62, 0.62, 0.62 }, { 0.25, 0.85, 0.35 }, { 0.2, 0.55, 1 }, { 0.72, 0.38, 1 }, { 1, 0.55, 0.1 },
    { 0.8, 0.15, 0.3 } }
local RAR_NAME = { "grau", "grün", "blau", "lila", "legendär", "uralt" }
local RAR_HEX = { "9e9e9e", "40d959", "338cff", "b861ff", "ff8c1a", "cc264d" }

local FAMILIES = {
    { key = "wild", name = "Wildtiere" },
    { key = "drache", name = "Drachkin" },
    { key = "untot", name = "Untote" },
    { key = "element", name = "Elementare" },
    { key = "daemon", name = "Dämonen/Götzen" },
    { key = "mechanik", name = "Mechanik" },
    { key = "qiraji", name = "Ahn'Qiraj" },
}
local FAM_NAME = {}
for _, f in ipairs(FAMILIES) do FAM_NAME[f.key] = f.name end

local ELEM = {
    feuer = { name = "Feuer", file = "El_Feuer", field = "Feld_Feuer", col = { 1, 0.45, 0.15 } },
    frost = { name = "Frost", file = "El_Frost", field = "Feld_Frost", col = { 0.45, 0.8, 1 } },
    natur = { name = "Natur", file = "El_Natur", field = "Feld_Natur", col = { 0.4, 1, 0.35 } },
}
local ELEM_KEYS = { "feuer", "frost", "natur" }

local function C(name, icon, t, r, b, l, rar, fam, el)
    return { name, I .. icon, t, r, b, l, rarity = rar, family = fam, element = el }
end

-- id = { Name, Bild, oben, rechts, unten, links, rarity, family, element }
local CARDS = {
    -- Wildtiere (1–10)
    C("Prophet Skeram", "Spell_Shadow_MindSteal", 4, 3, 5, 2, 2, "qiraji"),          -- Paket 2: Ahn'Qiraj
    C("Eber", "Ability_Hunter_Pet_Boar", 2, 3, 4, 1, 1, "wild"),
    C("Fledermaus", "Ability_Hunter_Pet_Bat", 5, 1, 1, 4, 1, "wild"),
    C("Wolf", "Ability_Hunter_Pet_Wolf", 3, 5, 2, 4, 2, "wild"),
    C("Raptor", "Ability_Hunter_Pet_Raptor", 5, 2, 5, 2, 2, "wild", "natur"),
    C("Spinne", "Ability_Hunter_Pet_Spider", 2, 4, 5, 3, 2, "wild", "natur"),
    C("Säbelzahn", "Ability_Hunter_Pet_Cat", 6, 3, 4, 5, 3, "wild"),
    C("Gorilla", "Ability_Hunter_Pet_Gorilla", 4, 6, 5, 3, 3, "wild", "natur"),
    C("Schreckenswolf", "Ability_Mount_WhiteDireWolf", 7, 4, 6, 5, 4, "wild"),
    C("Donnerechse", "Spell_Nature_Lightning", 5, 7, 3, 7, 4, "wild", "natur"),
    -- Drachkin (11–20)
    C("Drachenwelpling", "INV_Misc_MonsterScales_03", 3, 2, 4, 1, 1, "drache", "feuer"),
    C("Drachkin-Brut", "INV_Misc_MonsterScales_08", 1, 4, 2, 4, 1, "drache"),
    C("Drachenei", "INV_Misc_MonsterScales_05", 2, 2, 5, 2, 1, "drache"),
    C("Drachkin-Krieger", "INV_Misc_Head_Dragon_Bronze", 4, 4, 3, 3, 2, "drache"),
    C("Blauer Welpling", "INV_Misc_Head_Dragon_Blue", 2, 5, 3, 4, 2, "drache", "frost"),
    C("Brutwächter", "Spell_Fire_SelfDestruct", 5, 3, 3, 3, 2, "drache", "feuer"),
    C("Roter Drache", "INV_Misc_Head_Dragon_Red", 6, 4, 3, 5, 3, "drache", "feuer"),
    C("Blauer Drache", "INV_Misc_Head_Dragon_Blue", 3, 6, 6, 3, 3, "drache", "frost"),
    C("Grüner Drache", "INV_Misc_Head_Dragon_Green", 7, 3, 7, 5, 4, "drache", "natur"),
    C("Schwarzer Drache", "INV_Misc_Head_Dragon_Black", 6, 7, 3, 6, 4, "drache", "feuer"),
    -- Untote (21–30)
    C("Skelett", "Spell_Shadow_RaiseDead", 1, 4, 3, 3, 1, "untot"),
    C("Ghul", "Spell_Shadow_AnimateDead", 4, 3, 1, 3, 1, "untot"),
    C("Schlachtwache Sartura", "Ability_Whirlwind", 5, 4, 2, 4, 2, "qiraji"),
    C("Geist", "Spell_Shadow_GhostKey", 5, 3, 2, 4, 2, "untot", "frost"),
    C("Banshee", "Spell_Shadow_PsychicScream", 2, 5, 4, 3, 2, "untot"),
    C("Todeswache", "INV_Misc_Bone_HumanSkull_01", 4, 2, 4, 4, 2, "untot"),
    C("Monstrosität", "Spell_Shadow_PlagueCloud", 6, 5, 4, 3, 3, "untot", "natur"),
    C("Todesritter", "Spell_Shadow_UnholyStrength", 3, 5, 6, 4, 3, "untot"),
    C("Lich", "Spell_Frost_FrostArmor02", 7, 5, 4, 6, 4, "untot", "frost"),
    C("Frostwyrm", "Spell_Frost_ChainsOfIce", 5, 6, 6, 5, 4, "untot", "frost"),
    -- Elementare (31–40)
    C("Fankriss der Unnachgiebige", "Ability_Hunter_Pet_Scorpid", 6, 3, 5, 4, 3, "qiraji"),
    C("Wasserblase", "Spell_Frost_FrostBolt02", 2, 3, 4, 2, 1, "element", "frost"),
    C("Staubteufel", "Spell_Nature_EarthBindTotem", 4, 1, 3, 3, 1, "element", "natur"),
    C("Feuerelementar", "Spell_Fire_Fire", 5, 4, 3, 2, 2, "element", "feuer"),
    C("Wasserelementar", "Spell_Frost_SummonWaterElemental", 3, 4, 4, 4, 2, "element", "frost"),
    C("Wirbelwind", "Spell_Nature_Cyclone", 4, 5, 2, 3, 2, "element", "natur"),
    C("Magmawüter", "Spell_Fire_Volcano", 6, 5, 2, 5, 3, "element", "feuer"),
    C("Eisgolem", "Spell_Frost_IceStorm", 4, 4, 6, 4, 3, "element", "frost"),
    C("Erdelementar", "Spell_Nature_EarthElemental_Totem", 6, 6, 6, 4, 4, "element", "natur"),
    C("Viscidus", "Spell_Nature_Acid_01", 3, 6, 4, 6, 3, "qiraji", "natur"),
    -- Dämonen/Götzen (41–50)
    C("Wichtel", "Spell_Shadow_SummonImp", 2, 4, 1, 4, 1, "daemon", "feuer"),
    C("Satyr", "Spell_Shadow_UnholyFrenzy", 3, 2, 4, 2, 1, "daemon"),
    C("Prinzessin Huhuran", "Spell_Nature_InsectSwarm", 5, 5, 3, 5, 3, "qiraji", "natur"),
    C("Leerwandler", "Spell_Shadow_SummonVoidWalker", 5, 2, 4, 3, 2, "daemon"),
    C("Teufelsjäger", "Spell_Shadow_SummonFelHunter", 3, 5, 2, 5, 2, "daemon"),
    C("Ouro", "Spell_Nature_Earthquake", 7, 4, 7, 3, 4, "qiraji"),
    C("Sukkubus", "Spell_Shadow_SummonSuccubus", 6, 3, 6, 3, 3, "daemon"),
    C("Höllenbestie", "Spell_Shadow_SummonInfernal", 4, 6, 3, 5, 3, "daemon", "feuer"),
    C("Imperator Vek'lor", "Spell_Arcane_StarFire", 6, 7, 2, 7, 4, "qiraji"),
    C("Grimmtotem-Schamane", "INV_Misc_Head_Tauren_01", 5, 6, 5, 5, 4, "daemon", "natur"),
    -- Mechanik (51–60)
    C("Aufziehhörnchen", "INV_Misc_Gear_01", 3, 1, 4, 2, 1, "mechanik"),
    C("Goblinbombe", "INV_Misc_Bomb_05", 4, 3, 1, 2, 1, "mechanik", "feuer"),
    C("Zielattrappe", "INV_Gizmo_01", 1, 3, 3, 4, 1, "mechanik"),
    C("Mechanoschreiter", "Ability_Mount_MechaStrider", 3, 5, 3, 3, 2, "mechanik"),
    C("Schredder", "INV_Gizmo_02", 5, 3, 2, 4, 2, "mechanik"),
    C("Goblin-Ingenieur", "Trade_Engineering", 3, 3, 4, 4, 2, "mechanik"),
    C("Kriegsgolem", "INV_Misc_Gear_08", 5, 5, 4, 4, 3, "mechanik"),
    C("Arkaner Golem", "INV_Misc_Gear_03", 4, 6, 4, 4, 3, "mechanik", "frost"),
    C("Dampfpanzer", "Ability_Repair", 6, 5, 5, 6, 4, "mechanik", "feuer"),
    C("Imperator Vek'nilash", "Ability_Warrior_Sunder", 7, 2, 7, 6, 4, "qiraji"),
    -- Legendäre (61–68)
    C("Onyxia", "INV_Misc_Head_Dragon_01", 9, 6, 5, 7, 5, "drache", "feuer"),
    C("Nefarian", "INV_Misc_Head_Dragon_Black", 7, 9, 6, 5, 5, "drache", "feuer"),
    C("Ragnaros", "Spell_Fire_LavaSpawn", 10, 5, 7, 4, 5, "element", "feuer"),
    C("Majordomus Exekutus", "Spell_Fire_SealOfFire", 6, 7, 5, 8, 5, "element", "feuer"),
    C("Hakkar", "Ability_Hunter_Pet_WindSerpent", 8, 8, 5, 6, 5, "daemon", "natur"),
    C("Jin'do", "Spell_Shadow_ShadowWordDominate", 6, 5, 8, 6, 5, "daemon"),
    C("König Mosh", "Ability_Druid_ChallangingRoar", 10, 6, 5, 6, 5, "wild", "natur"),
    C("Tyrannischer Teufelssaurier", "Ability_Druid_DemoralizingRoar", 7, 8, 6, 7, 5, "wild", "natur"),
    -- 69: Auge von C'Thun (früher Greifenveteran – Veteranen behalten die Nummer, als Holo)
    C("Auge von C'Thun", "Spell_Shadow_EvilEye", 6, 6, 6, 5, 4, "qiraji"),
    -- 70: C'Thun – uralt, A/A/A/A, nur durch Beschwörung (Paket 2)
    C("C'Thun", "Spell_Shadow_EvilEye", 10, 10, 10, 10, 6, "qiraji"),
}
local VET, CTHUN = 69, 70
-- Holo zeigt die Kreatur als 3D-Modell (DisplayID). Ohne Eintrag oder wenn das Modell
-- nicht lädt, bleibt das Icon. Prüfen im Spiel: /tavernenzauber modelle
local DISPLAY = {
    [41] = 4449, [44] = 1132, [45] = 850, [47] = 4162, [48] = 169,          -- Wichtel, Leerwandler, Teufelsjäger, Sukkubus, Höllenbestie
    [61] = 8570, [62] = 11380, [63] = 11121, [64] = 12029, [65] = 15295, [66] = 11311,
}
for id, d in pairs(DISPLAY) do CARDS[id].display = d end
-- NPC-ID (Zahl in der Wowhead-Adresse, wowhead.com/npc=6498) – leichter zu finden als die DisplayID.
-- Vorrang: im Spiel übernommenes Modell (/tavernenzauber modell <Karte>) > display > npc
-- Liste: docs/Tavernenzauber-Figuren.md (Ben 03.12.: wo möglich Bosse und Anführer)
local NPC = {
    [2] = 4422, [3] = 1512, [4] = 69, [5] = 3123, [6] = 10596, [7] = 7431, [8] = 6514, [9] = 10220, [10] = 4726,
    [11] = 11262, [12] = 7047, [14] = 14265, [15] = 14024, [16] = 12017, [17] = 13020, [18] = 6109, [19] = 14887, [20] = 11983,
    [21] = 11622, [22] = 10406, [24] = 10558, [25] = 10436, [26] = 7980, [27] = 10439, [28] = 10440, [29] = 10508, [30] = 15989,
    [32] = 13280, [33] = 832, [34] = 12056, [35] = 510, [36] = 14435, [37] = 12057, [38] = 13256, [39] = 12203,
    [42] = 11490, [50] = 4046,
    [51] = 2671, [53] = 2673, [54] = 6235, [55] = 642, [56] = 3391, [57] = 6229, [58] = 7228, [59] = 7800,
    [67] = 6584, [68] = 6498,             -- König Mosh, Teufelssaurier
    -- Ahn'Qiraj (Paket 2)
    [1] = 15263, [23] = 15516, [31] = 15510, [40] = 15299, [43] = 15509, [46] = 15517, [49] = 15276, [60] = 15275,
    [69] = 15589, [70] = 15727,
}
for id, n in pairs(NPC) do CARDS[id].npc = n end
local function hasFigure(c) return c.display or c.npc end
-- Modell einer Karte in ein PlayerModel laden; liefert true, wenn es eine Quelle gab
local function loadFigure(m, c)
    if c.display then m:SetDisplayInfo(c.display) return true end
    if c.npc and m.SetCreature then m:SetCreature(c.npc) return true end
    return false
end
local FAMILY_ICON = { wild = I .. "Ability_Hunter_Pet_Wolf", drache = I .. "INV_Misc_Head_Dragon_Black",
    untot = I .. "Spell_Shadow_RaiseDead", element = I .. "Spell_Fire_Fire",
    daemon = I .. "Spell_Shadow_SummonImp", mechanik = I .. "Trade_Engineering", qiraji = MEDIA .. "Fam_Qiraji" }
local QIRAJI = { 1, 23, 31, 40, 43, 46, 49, 60, 69 }
local IS_QIRAJI = {}
for _, id in ipairs(QIRAJI) do IS_QIRAJI[id] = true end
IS_QIRAJI[CTHUN] = true

-- 10 Starterkarten: nur grau/grün, gemischte Familien – nie Legendäre, nie C'Thun (Nachtrag Paket 3)
local START = {}
for _, id in ipairs({ 2, 11, 21, 32, 41, 51, 4, 24, 35, 54 }) do
    if CARDS[id].rarity <= 2 and CARDS[id].family ~= "qiraji" then START[#START + 1] = id end
end
-- Veteranengeschenk beim Neustart duell3: eine gewöhnliche Karte als Holo mit Siegel
local VET_GIFT = 11                           -- Drachenwelpling (grau)

-- Paket 5: Legendäre gibt es nicht mehr zu kaufen – alle 8 nur zufällig (Wirt im Flug 3 % + Glück-Ast,
-- Boss 6 %, kleiner Booster 0,1 % je Karte, großer Booster 99 %)
local LEGEND_BUY = {}                         -- leer: kein Direktkauf mehr (für Tests sichtbar)
local LEGEND_RANDOM = { 61, 62, 63, 64, 65, 66, 67, 68 }
local LEGEND_DUP = 2000                       -- schon besessen → Splitter

-- Tagesfortschritt (Reset 04:00 Ortszeit): Kartenwahl bei Sieg 1–3 und 10, 20 … 50, höchstens 8
local CARD_WINS = { [1] = true, [2] = true, [3] = true, [10] = true, [20] = true, [30] = true, [40] = true, [50] = true }
local DAY_CAP = 8

-- Paket 5: Wirtschaft (alles ×10)
local C5 = {}                                 -- Paket 5: alle neuen Werte/Helfer (Lua: max. 200 Locals)
local SPL = {
    win = 100, draw = 50, loss = 20, boss = 500, wild = 20,
    dup = { 50, 100, 200, 500, 2000, 0 },     -- Doppelte je Seltenheit (grau … legendär)
    look = { 50, 100, 200, 400, 1000, 0 },    -- fehlende Karte ansehen
    holo = 500, small = 1000, big = 20000, respec = 2000,
}
-- Kleiner Booster: je Karte grau 55 · grün 30 · blau 11 · lila 3,9 · legendär 0,1 (%)
C5.SMALL_ODDS = { 0.55, 0.30, 0.11, 0.039, 0.001 }
-- Deck: 15 Karten, pro Spiel 7 (4×4: 8) gezogen; höchstens 2 Legendäre, 1 uralte
C5.DECK_SIZE, C5.DECK_MIN, C5.DECK_LEG, C5.DECK_OLD = 15, 10, 2, 1
-- XP (nur im Flug mit Beute) und Stufen: Stufe n braucht 500 + 250·(n−1) XP, höchstens 30
C5.XP = { win = 100, draw = 50, loss = 30, chain = 20, sweep = 50, boss = 300 }
C5.LEVEL_MAX = 30
function C5.xpNeed(n) return 500 + 250 * (n - 1) end

-- Talentbaum: drei Äste, Abschluss erst mit genug Punkten im Ast
C5.TALENTS = {
    { key = "glueck", name = "Glück", col = { 1, 0.82, 0.3 }, nodes = {
        { key = "holo", name = "Holoschimmer", max = 5, icon = "Spell_Holy_HolyGuidance",
          desc = "+1 % Holo-Chance bei Beutekarten je Rang." },
        { key = "duft", name = "Legendärer Duft", max = 4, icon = "INV_Misc_Herb_Flamecap",
          desc = "+0,5 % Chance je Rang, dass der Wirt eine Legendäre dabeihat (höchstens 5 % gesamt)." },
        { key = "ruf", name = "Ruf eilt voraus", max = 3, icon = "Ability_Warrior_RallyingCry",
          desc = "Seltene Bosse: Einladung hält 3 Tage länger je Rang. Ab Rang 3 eine zusätzliche Einladung pro Tag." },
        { key = "gold", name = "Goldenes Händchen", max = 1, cap = true, icon = "INV_Misc_Coin_02",
          desc = "10 % Chance, dass die gewählte Beutekarte direkt Holo ist." },
    } },
    { key = "hand", name = "Hand", col = { 0.15, 0.95, 1 }, nodes = {
        { key = "mischen", name = "Neu mischen", max = 1, icon = "INV_Misc_Ticket_Tarot_Stack_01",
          desc = "1× pro Spiel: Rechtsklick auf eine Handkarte (wenn du dran bist) – zurück ins Deck, neue ziehen." },
        { key = "weitsicht", name = "Weitsicht", max = 1, icon = "Spell_Holy_MindVision",
          desc = "Eine Karte mehr ziehen, zu Beginn eine ablegen." },
        { key = "anstoss", name = "Anstoß", max = 1, icon = "INV_Misc_Coin_01",
          desc = "Du wählst, wer anfängt – kein Münzwurf." },
        { key = "spuer", name = "Spürsinn", max = 3, icon = "Ability_Hunter_Pathfinding",
          desc = "1/2/3 Karten einer verdeckten Hand zu Beginn aufgedeckt (nicht bei der Regel „Verdeckt“)." },
        { key = "liebling", name = "Lieblingskarte", max = 1, cap = true, icon = "INV_ValentinesCard02",
          desc = "Eine gewählte Deckkarte ist immer in der Starthand (Sammlung: Alt-Klick auf die Karte)." },
    } },
    { key = "haendler", name = "Händler", col = { 0.3, 1, 0.4 }, nodes = {
        { key = "feilschen", name = "Feilschen", max = 4, icon = "INV_Misc_Coin_04",
          desc = "Booster 5 % billiger je Rang." },
        { key = "zerleger", name = "Zerleger", max = 4, icon = "INV_Enchant_Disenchant",
          desc = "Doppelte geben 25 % mehr Splitter je Rang." },
        { key = "neugier", name = "Neugier", max = 1, icon = "INV_Misc_Spyglass_02",
          desc = "1 fehlende Karte pro Tag gratis ansehen." },
        { key = "stamm", name = "Stammkunde", max = 1, cap = true, icon = "INV_Misc_Bag_10_Blue",
          desc = "1× am Tag ein Gratis-Mini-Booster (1 Karte, Wahrscheinlichkeiten wie beim kleinen Booster)." },
    } },
}
C5.TALENT_CAP_NEED = 8                     -- Punkte im Ast vor dem Abschluss (höchstens: alle anderen Ränge)
C5.TALENT_OF = {}
for _, br in ipairs(C5.TALENTS) do for _, n in ipairs(br.nodes) do C5.TALENT_OF[n.key] = { node = n, branch = br } end end
local function tzDay() return date("%Y-%m-%d", time() - 4 * 3600) end
local function nextCardAt(w)
    for _, n in ipairs({ 1, 2, 3, 10, 20, 30, 40, 50 }) do if n > w then return n end end
end

-- Paare: wirken, wenn beide Karten besessen und beide für dieselbe Seite auf dem Feld liegen
local PAIRS = {
    { a = 61, b = 62, legend = true, kind = "weakest", name = "Onyxia & Nefarian",
      effect = "+1 auf alle Kanten. Die schwächste angrenzende Gegnerkarte dreht." },
    { a = 63, b = 64, legend = true, kind = "scorch", name = "Ragnaros & Majordomus",
      effect = "+1 auf alle Kanten. Beim Legen −1 auf alle Nachbarn." },
    { a = 65, b = 66, legend = true, kind = "curse", name = "Hakkar & Jin'do",
      effect = "+1 auf alle Kanten. Gedrehte Karten bekommen −1." },
    { a = 67, b = 68, legend = true, kind = "diag", name = "Mosh & Teufelssaurier",
      effect = "+1 auf alle Kanten. Drehen auch diagonal (beide Kanten zur Ecke höher)." },
    { a = 49, b = 60, kind = "twins", name = "Zwillingsimperatoren",
      effect = "+1 auf alle Kanten. Wird einer umgedreht, dreht der andere (wenn benachbart) mit." },
    { a = 50, b = 39, kind = "bond", name = "Grimmtotem & Erdelementar",
      effect = "Können nicht zurückgedreht werden, solange sie nebeneinander liegen." },
}
local PAIR_OF = {}
for _, p in ipairs(PAIRS) do PAIR_OF[p.a], PAIR_OF[p.b] = p, p end

---------------------------------------------------------------------------
-- Wirte: Themendeck (15 Karten), Hausregel, Zonen
---------------------------------------------------------------------------
local RULES_INFO = {
    offen = { "Offen", "Du siehst die Karten des Wirts." },
    verdeckt = { "Verdeckt", "Die Karten des Wirts liegen verdeckt." },
    gleich = { "Gleich", "Zwei oder mehr Kanten genau gleich groß wie die der Nachbarn → diese drehen." },
    kette = { "Kette", "Gedrehte Karten drehen ihrerseits schwächere Nachbarn." },
    sturz = { "Sturz", "Auch gleiche Werte drehen die Nachbarkarte." },
}
local WIRTE = {
    farley = { name = "Wirt Farley", icon = "INV_Misc_Head_Human_01", theme = "Wildtiere", rule = "offen",
        deck = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 33, 43, 36, 11, 54 } },
    gryshka = { name = "Wirtin Gryshka", icon = "INV_Misc_Head_Orc_01", theme = "Orcs & Kriegsbestien", rule = "sturz",
        deck = { 2, 4, 5, 9, 10, 41, 42, 44, 45, 46, 47, 48, 49, 50, 52 } },
    skindle = { name = "Wirt Skindle", icon = "INV_Misc_Head_Gnome_01", theme = "Gnomen-Mechanik", rule = "kette",
        deck = { 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 31, 32, 35, 38, 13 } },
    kultist = { name = "Kultist Norman", icon = "INV_Misc_Head_Undead_01", theme = "Untote", rule = "verdeckt",
        deck = { 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 41, 42, 44, 46, 49 } },
    belm = { name = "Wirt Belm", icon = "INV_Misc_Head_Dwarf_01", theme = "Drachkin", rule = "gleich",
        deck = { 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 31, 34, 37, 41, 48 } },
    saelienne = { name = "Wirtin Saelienne", icon = "INV_Misc_Head_Elf_02", theme = "Elementare", rule = "kette",
        deck = { 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 69, 15, 18, 24, 29 } },
}
local WIRT_KEYS = { "farley", "gryshka", "skindle", "kultist", "belm", "saelienne" }

-- überflogene Zone (uiMapID) → Wirt
local ZONE_WIRT = {}
local function zones(key, list) for _, id in ipairs(list) do ZONE_WIRT[id] = key end end
zones("farley", { 1429, 1436, 1433, 1434, 1449, 1444, 1412, 1413, 1438, 1439, 1425, 1417 })
zones("gryshka", { 1411, 1440, 1442, 1441, 1443, 1435, 1448, 1419 })
zones("skindle", { 1426, 1432, 1446, 1418, 1437 })
zones("kultist", { 1420, 1421, 1422, 1423, 1431, 1430, 1424, 1416 })
zones("belm", { 1427, 1428, 1445 })
zones("saelienne", { 1451, 1452, 1447, 1450 })

-- Regeln eines Spiels: g.rules = { gleich = true, kette = true, sturz = true }, g.open = Wirtshand offen.
-- Normale Wirte: Grundregeln, Hand offen. Bosse: Hand verdeckt, außer die Regel „Offen“ gehört zum Set.
local WILD_POOL = { "gleich", "kette", "verdeckt", "sturz" }
local function makeRules(list, openDefault)
    local rules, open = {}, openDefault
    for _, r in ipairs(list or {}) do
        if r == "offen" then open = true
        elseif r == "verdeckt" then open = false
        else rules[r] = true end
    end
    return rules, open, list or {}
end
local function rulesName(g)
    local t = {}
    for _, r in ipairs(g.ruleList or {}) do t[#t + 1] = RULES_INFO[r] and RULES_INFO[r][1] or r end
    return #t > 0 and table.concat(t, " + ") or "Grundregeln"
end
local function rulesHelp(g)
    local t = {}
    for _, r in ipairs(g.ruleList or {}) do if RULES_INFO[r] then t[#t + 1] = RULES_INFO[r][2] end end
    return table.concat(t, " ")
end

---------------------------------------------------------------------------
-- Seltene Bosse aus Instanzen (Paket 4): Einladung beim Öffnen in der Instanz,
-- Spiel im nächsten Flug über HERAUSFORDERN
---------------------------------------------------------------------------
local BOSSES = {
    { key = "vancleef", inst = "Todesminen", ids = { 36 }, names = { "todesminen", "deadmines" },
      name = "Edwin VanCleef", npc = 639, icon = "Ability_Rogue_SliceDice", rules = { "verdeckt" }, dim = 3,
      fams = { "mechanik", "wild" } },
    { key = "arugal", inst = "Burg Schattenfang", ids = { 33 }, names = { "schattenfang", "shadowfang" },
      name = "Erzmagier Arugal", npc = 4275, icon = "Spell_Shadow_ShadowBolt", rules = { "kette" }, dim = 3,
      fams = { "untot", "wild" } },
    { key = "thermaplugg", inst = "Gnomeregan", ids = { 90 }, names = { "gnomeregan" },
      name = "Robogenieur Thermaplugg", npc = 7800, icon = "Trade_Engineering", rules = { "gleich" }, dim = 3,
      fams = { "mechanik" } },
    { key = "weisstraehne", inst = "Scharlachrotes Kloster", ids = { 189, 1001, 1004 }, names = { "scharlach", "scarlet" },
      name = "Hochinquisitorin Weißsträhne", she = true, npc = 3977, icon = "Spell_Holy_Resurrection", rules = { "offen" }, dim = 3,
      fams = { "untot" } },
    { key = "archaedas", inst = "Uldaman", ids = { 70 }, names = { "uldaman" },
      name = "Archaedas", npc = 2748, icon = "Spell_Nature_EarthElemental_Totem", rules = { "sturz" }, dim = 3,
      fams = { "element", "mechanik" } },
    { key = "ukorz", inst = "Zul'Farrak", ids = { 209 }, names = { "zul'farrak", "zulfarrak" },
      name = "Häuptling Ukorz Sandskalp", npc = 7267, icon = "INV_Misc_Head_Troll_01", rules = { "kette", "offen" }, dim = 3,
      fams = { "wild", "daemon" } },
    { key = "theradras", inst = "Maraudon", ids = { 349 }, names = { "maraudon" },
      name = "Prinzessin Theradras", she = true, npc = 12201, icon = "Spell_Nature_Earthquake", rules = { "gleich", "offen" }, dim = 3,
      fams = { "element" } },
    { key = "eranikus", inst = "Versunkener Tempel", ids = { 109 }, names = { "atal'hakkar", "versunken", "sunken" },
      name = "Eranikus' Schemen", npc = 5709, icon = "INV_Misc_Head_Dragon_Green", rules = { "verdeckt", "kette" }, dim = 3,
      fams = { "drache" } },
    { key = "gordok", inst = "Düsterbruch", ids = { 429 }, names = { "düsterbruch", "dire maul" },
      name = "König Gordok", npc = 11501, icon = "Ability_Warrior_BattleShout", rules = { "sturz", "offen" }, dim = 3,
      fams = { "daemon" } },
    { key = "thaurissan", inst = "Schwarzfelstiefen", ids = { 230 }, names = { "schwarzfelstiefen", "blackrock depths" },
      name = "Imperator Dagran Thaurissan", npc = 9019, icon = "Spell_Fire_Incinerate", rules = { "sturz", "verdeckt" }, dim = 4,
      fams = { "element", "drache" } },
    { key = "baron", inst = "Stratholme", ids = { 329 }, names = { "stratholme" },
      name = "Baron Totenschwur", npc = 10440, icon = "Spell_Shadow_DeathPact", rules = { "kette", "gleich" }, dim = 4,
      fams = { "untot" } },
    { key = "gandling", inst = "Scholomance", ids = { 289 }, names = { "scholomance" },
      name = "Dunkelmeister Gandling", npc = 1853, icon = "Spell_Shadow_Possession", rules = { "verdeckt", "kette" }, dim = 4,
      fams = { "untot" } },
    { key = "drakkisath", inst = "Schwarzfelsspitze", ids = { 229 }, names = { "schwarzfelsspitze", "blackrock spire" },
      name = "General Drakkisath", npc = 10363, icon = "INV_Misc_Head_Dragon_Black", rules = { "sturz", "gleich" }, dim = 4,
      fams = { "drache" } },
    { key = "skeram", inst = "Ahn'Qiraj", ids = { 509, 531 }, names = { "ahn'qiraj", "ahnqiraj" },
      name = "Prophet Skeram", npc = 15263, icon = "Spell_Shadow_MindSteal", rules = { "kette", "verdeckt" }, dim = 4,
      fams = { "qiraji" } },
}
local BOSS = {}
for _, b in ipairs(BOSSES) do
    BOSS[b.key] = b
    -- Bossdeck: bis 15 Karten der Familien, die stärksten zuerst (mehr blau/lila), ohne Legendäre/C'Thun
    local ids = {}
    for _, fam in ipairs(b.fams) do
        for id, c in ipairs(CARDS) do
            if c.family == fam and c.rarity <= 4 then ids[#ids + 1] = id end
        end
    end
    table.sort(ids, function(x, y)
        if CARDS[x].rarity ~= CARDS[y].rarity then return CARDS[x].rarity > CARDS[y].rarity end
        return x < y
    end)
    b.deck = {}
    for i = 1, math.min(15, #ids) do b.deck[i] = ids[i] end
    b.theme = {}
    for _, fam in ipairs(b.fams) do b.theme[#b.theme + 1] = FAM_NAME[fam] end
    b.theme = table.concat(b.theme, " + ")
end
local INVITE_DAYS = 7

local db, tz, win, game

local function txt(parent, size, c, outline)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, outline or "OUTLINE")
    fs:SetTextColor(c[1], c[2], c[3])
    fs:SetShadowOffset(1, -1)
    return fs
end
local function num(v) return v == 10 and "A" or tostring(v) end
local function rnd(n) return math.random(n) end
local function power(id) local c = CARDS[id]; return c[3] + c[4] + c[5] + c[6] end

---------------------------------------------------------------------------
-- Spielstand 2.0 (einmalige Umstellung, Flag duell2)
---------------------------------------------------------------------------
local function TZ()
    db = Kit.db()
    -- Nachtrag Paket 3: einmaliger Neustart der Sammlung für alle (Flag duell3). Splitter bleiben;
    -- wer schon Karten hatte, bekommt eine gewöhnliche Karte als Holo mit Veteranensiegel.
    if not db.duell3 then
        local old = db.tz
        local veteran = (type(old) == "table" and type(old.cards) == "table" and next(old.cards) ~= nil)
            or (type(db.duellDeck) == "table" and #db.duellDeck > 0)
        local spl = type(old) == "table" and tonumber(old.splinters) or 0
        db.tz = { cards = {}, holo = {}, splinters = spl, day = "", dayNew = 0, dayWins = 0, hand = {} }
        for _, id in ipairs(START) do db.tz.cards[id] = true end
        if veteran then
            db.tz.cards[VET_GIFT] = true
            db.tz.holo[VET_GIFT] = true
            db.tz.veteranNew = true
            db.tz.veteran = true
        end
        if not db.duell2 then
            db.duellWins, db.duellLosses, db.duellSkill = 0, 0, 0.3
            db.duellRulesSeen = nil
        end
        db.duellDeck, db.duellHand, db.duellHolo = nil, nil, nil
        db.tzQiraji, db.duell2, db.duell3 = true, true, true
    end
    tz = db.tz
    db.tzModels = db.tzModels or {}
    if not db.tzQiraji then
        -- Paket 2: neun Nummern sind jetzt Ahn'Qiraj. Besitz bleibt (gleiche Nummer); im Spiel
        -- übernommene Figuren der alten Karten passen nicht mehr. Nr. 69 als Holo = Veteranengeschenk.
        for _, id in ipairs(QIRAJI) do db.tzModels[id] = nil end
        if tz.holo and tz.holo[VET] and tz.cards and tz.cards[VET] then tz.veteran = true end
        db.tzQiraji = true
    end
    for id, v in pairs(db.tzModels) do
        local c = CARDS[id]
        if c and type(v) == "table" and not c.userModel then
            c.display, c.npc, c.userModel = v.display or c.display, v.npc or c.npc, true
            c.noModel, c.rev = nil, (c.rev or 0) + 1
        end
    end
    tz.cards, tz.holo, tz.hand = tz.cards or {}, tz.holo or {}, tz.hand or {}
    tz.splinters = tz.splinters or 0
    -- Paket 5: Splitter ×10 (einmal), Deck statt fester Hand, XP/Talente
    if not tz.eco5 then
        tz.splinters = tz.splinters * 10
        tz.eco5 = true
    end
    tz.xp, tz.level = tz.xp or 0, tz.level or 1
    tz.talents = tz.talents or {}
    local today = tzDay()
    if tz.day ~= today then
        tz.day, tz.dayNew, tz.dayWins = today, 0, 0
        tz.dayLook, tz.dayMini = nil, nil
    end
    tz.dayNew, tz.dayWins = tz.dayNew or 0, tz.dayWins or 0
    -- C'Thun gehört nur dem, der alle 9 Ahn'Qiraj-Karten hat: sonst weg, sonst kommt er von selbst
    local all = true
    for _, id in ipairs(QIRAJI) do if not tz.cards[id] then all = false end end
    if tz.cards[CTHUN] and not all then
        tz.cards[CTHUN], tz.holo[CTHUN] = nil, nil
        for i = #tz.hand, 1, -1 do if tz.hand[i] == CTHUN then table.remove(tz.hand, i) end end
    elseif all and not tz.cards[CTHUN] then
        tz.cards[CTHUN] = true; tz.whisper = true
    end
    -- Einladungen der Bosse: 7 Tage gültig (+3 je Rang „Ruf eilt voraus“)
    db.rareInvites = db.rareInvites or {}
    db.rareInviteDay = db.rareInviteDay or {}
    db.tzBoss = db.tzBoss or {}
    local days = INVITE_DAYS + 3 * (tz.talents.ruf or 0)
    for key, t in pairs(db.rareInvites) do
        if not BOSS[key] or type(t) ~= "number" or time() - t > days * 86400 then db.rareInvites[key] = nil end
    end
    -- Deck: gespeicherte Liste bereinigen; fehlt es (oder ist es zu klein), automatisch auffüllen
    tz.deck = tz.deck or {}
    local seen, clean = {}, {}
    for _, id in ipairs(tz.deck) do
        if tz.cards[id] and not seen[id] and CARDS[id] then seen[id] = true; clean[#clean + 1] = id end
    end
    tz.deck = clean
    if tz.fav and not tz.cards[tz.fav] then tz.fav = nil end
    return tz
end

-- Talentrang (0 ohne Punkte)
function C5.talent(key) return (tz and tz.talents and tz.talents[key]) or 0 end
function C5.inviteDays() return INVITE_DAYS + 3 * C5.talent("ruf") end

---------------------------------------------------------------------------
-- Deck (Paket 5): 15 Karten, höchstens 2 Legendäre und 1 uralte. Wer weniger als 15 Karten
-- hat, spielt mit allen (mindestens 10). Pro Spiel 7 (4×4: 8) zufällig gezogen.
---------------------------------------------------------------------------
function C5.ownedCount()
    local n = 0
    for id in pairs(tz.cards) do if CARDS[id] then n = n + 1 end end
    return n
end
-- Prüft eine Liste: ok, Fehlertext, Zähler
function C5.deckCheck(list)
    local leg, old = 0, 0
    for _, id in ipairs(list) do
        local r = CARDS[id].rarity
        if r == 5 then leg = leg + 1 elseif r == 6 then old = old + 1 end
    end
    local need = math.min(C5.DECK_SIZE, C5.ownedCount())
    local cnt = { n = #list, need = need, leg = leg, old = old }
    if leg > C5.DECK_LEG then return false, ("Höchstens %d Legendäre im Deck."):format(C5.DECK_LEG), cnt end
    if old > C5.DECK_OLD then return false, "Höchstens 1 uralte Karte (C'Thun) im Deck.", cnt end
    if #list ~= need then
        return false, ("Das Deck braucht genau %d Karten (jetzt %d)."):format(need, #list), cnt
    end
    return true, nil, cnt
end
-- Startvorschlag: die stärksten Karten im Rahmen der Grenzen
function C5.autoDeck()
    local ids = {}
    for id in pairs(tz.cards) do if CARDS[id] then ids[#ids + 1] = id end end
    table.sort(ids, function(a, b) if power(a) ~= power(b) then return power(a) > power(b) end return a < b end)
    local out, leg, old = {}, 0, 0
    for _, id in ipairs(ids) do
        if #out >= C5.DECK_SIZE then break end
        local r = CARDS[id].rarity
        if r == 5 and leg >= C5.DECK_LEG then
        elseif r == 6 and old >= C5.DECK_OLD then
        else
            out[#out + 1] = id
            if r == 5 then leg = leg + 1 elseif r == 6 then old = old + 1 end
        end
    end
    return out
end
-- das Deck, mit dem gespielt wird: gespeichertes, wenn gültig – sonst automatisch
function C5.activeDeck()
    local ok = C5.deckCheck(tz.deck)
    if ok then return tz.deck end
    if C5.ownedCount() <= C5.DECK_SIZE then
        local all = {}
        for id in pairs(tz.cards) do if CARDS[id] then all[#all + 1] = id end end
        table.sort(all)
        -- auch kleine Sammlungen halten die Grenzen ein
        local okAll = C5.deckCheck(all)
        if okAll then return all end
    end
    return C5.autoDeck()
end

---------------------------------------------------------------------------
-- Flug: Beute nur im Flug, Neustarts pro Flug begrenzt
---------------------------------------------------------------------------
local function flying()
    local api = GreifzeitAPI and GreifzeitAPI.IsFlying and GreifzeitAPI.IsFlying()
    return (api or (UnitOnTaxi and UnitOnTaxi("player"))) and true or false
end
local function flightRec()
    if not tz then TZ() end
    if not flying() then tz.flight = nil return nil end
    if not tz.flight then tz.flight = { t = time(), r = 0 } end
    return tz.flight
end
local function restartsAllowed(fr) return (time() - fr.t >= 120) and 2 or 1 end
if GreifzeitAPI and GreifzeitAPI.OnTakeOff then
    GreifzeitAPI.OnTakeOff(function() TZ(); tz.flight = { t = time(), r = 0 } end)
    GreifzeitAPI.OnLand(function() if tz then tz.flight = nil end end)
end

---------------------------------------------------------------------------
-- Regeln
---------------------------------------------------------------------------
-- Nachbar von Feld k in Richtung d (1 oben, 2 rechts, 3 unten, 4 links)
local function neighbor(k, d)
    local r, c = math.floor((k - 1) / DIM), (k - 1) % DIM
    if d == 1 then r = r - 1 elseif d == 2 then c = c + 1 elseif d == 3 then r = r + 1 else c = c - 1 end
    if r < 0 or r >= DIM or c < 0 or c >= DIM then return nil end
    return r * DIM + c + 1
end
local OPP = { 3, 4, 1, 2 }
-- Diagonalen: Versatz und die zwei Kanten, die zur Ecke zeigen
local DIAG = { { -1, 1, 1, 2 }, { 1, 1, 3, 2 }, { 1, -1, 3, 4 }, { -1, -1, 1, 4 } }
local function diag(k, i)
    local r, c = math.floor((k - 1) / DIM) + DIAG[i][1], (k - 1) % DIM + DIAG[i][2]
    if r < 0 or r >= DIM or c < 0 or c >= DIM then return nil end
    return r * DIM + c + 1
end
local function adjacent(a, b) for d = 1, 4 do if neighbor(a, d) == b then return true end end return false end

local function owns(side, id)
    if side == "red" then return true end
    return tz and tz.cards[id] and true or false
end

-- Paar aktiv für side? Liefert true und die beiden Felder
local function pairActive(board, side, p)
    local ka, kb
    for k = 1, CELLS do
        local c = board[k]
        if c and c.owner == side then
            if c.id == p.a then ka = k elseif c.id == p.b then kb = k end
        end
    end
    if ka and kb and owns(side, p.a) and owns(side, p.b) then return true, ka, kb end
    return false
end
local function cellPair(board, k)
    local c = board[k]
    local p = c and PAIR_OF[c.id]
    if p and pairActive(board, c.owner, p) then return p end
end

-- Wert einer Kante mit allen Zuschlägen (Element, Paar, Rudel, dauerhafte −1)
local function effValue(g, board, k, d)
    local c = board[k]
    local card = CARDS[c.id]
    local v = card[2 + d] + (c.mod or 0)
    local e = g.elem and g.elem[k]
    if e then v = v + ((card.element == e) and 1 or -1) end
    local p = cellPair(board, k)
    if p and (p.legend or p.kind == "plus" or p.kind == "twins") then v = v + 1 end
    if card.rarity == 3 then                 -- Rudel/Sippe: gleiche Familie angrenzend
        local n = neighbor(k, d)
        local o = n and board[n]
        if o and CARDS[o.id].family == card.family then v = v + 1 end
    end
    return math.max(1, math.min(10, v))
end

local function bonded(board, k)
    local c = board[k]
    local p = PAIR_OF[c.id]
    if p and p.kind == "bond" then
        local on, ka, kb = pairActive(board, c.owner, p)
        return on and adjacent(ka, kb)
    end
    return false
end

local function beats(a, b, sturz) if sturz then return a >= b end return a > b end

-- Legt nichts, sondern wertet die frisch gelegte Karte auf Feld k aus (Brett wird verändert).
-- pick(n) wählt zufällig 1..n (für die KI-Vorschau fest).
local function resolve(g, board, k, side, pick)
    pick = pick or rnd
    local info = { flips = {} }
    local p = cellPair(board, k)
    -- Paar-Effekte beim Legen
    if p and p.kind == "scorch" then
        for d = 1, 4 do
            local n = neighbor(k, d)
            if n and board[n] then board[n].mod = (board[n].mod or 0) - 1; info.pair = p end
        end
    elseif p and p.kind == "zap" then
        local foes = {}
        for d = 1, 4 do
            local n = neighbor(k, d)
            if n and board[n] and board[n].owner ~= side then foes[#foes + 1] = n end
        end
        if #foes > 0 then
            local n = foes[pick(#foes)]
            board[n].mod = (board[n].mod or 0) - 1
            info.pair = p
        end
    end
    local curse = false
    for _, q in ipairs(PAIRS) do if q.kind == "curse" and pairActive(board, side, q) then curse = true end end
    local done = {}
    local function flip(n)
        if done[n] or board[n].owner == side or bonded(board, n) then return false end
        -- Zwillingsimperatoren: wird einer umgedreht, dreht der benachbarte Zwilling mit
        local twin
        local tp = PAIR_OF[board[n].id]
        if tp and tp.kind == "twins" then
            local on, ka, kb = pairActive(board, board[n].owner, tp)
            if on and adjacent(ka, kb) then twin = (ka == n) and kb or ka end
        end
        board[n].owner = side
        done[n] = true
        info.flips[#info.flips + 1] = n
        if curse then board[n].mod = (board[n].mod or 0) - 1; info.cursed = true end
        if twin and flip(twin) then info.pair = tp end
        return true
    end
    local first = {}
    for d = 1, 4 do
        local n = neighbor(k, d)
        local o = n and board[n]
        if o and o.owner ~= side and beats(effValue(g, board, k, d), effValue(g, board, n, OPP[d]), g.rules.sturz) then
            first[#first + 1] = n
        end
    end
    if p and p.kind == "diag" then
        for i = 1, 4 do
            local n = diag(k, i)
            local o = n and board[n]
            local d1, d2 = DIAG[i][3], DIAG[i][4]
            if o and o.owner ~= side and effValue(g, board, k, d1) > effValue(g, board, n, OPP[d1])
                and effValue(g, board, k, d2) > effValue(g, board, n, OPP[d2]) then
                first[#first + 1] = n
                info.pair, info.diag = p, true
            end
        end
    end
    if g.rules.gleich then
        local same = {}
        for d = 1, 4 do
            local n = neighbor(k, d)
            if n and board[n] and effValue(g, board, k, d) == effValue(g, board, n, OPP[d]) then same[#same + 1] = n end
        end
        if #same >= 2 then
            for _, n in ipairs(same) do
                if board[n].owner ~= side then first[#first + 1] = n; info.same = true end
            end
        end
    end
    if p and p.kind == "weakest" then
        local best, bestV
        for d = 1, 4 do
            local n = neighbor(k, d)
            local o = n and board[n]
            if o and o.owner ~= side then
                local v = 0
                for e = 1, 4 do v = v + effValue(g, board, n, e) end
                if not bestV or v < bestV then best, bestV = n, v end
            end
        end
        if best then first[#first + 1] = best; info.pair = p end
    end
    local queue = {}
    for _, n in ipairs(first) do if flip(n) then queue[#queue + 1] = n end end
    if g.rules.kette then
        local i, direct = 1, #queue
        while i <= #queue do
            local q = queue[i]
            i = i + 1
            for d = 1, 4 do
                local n = neighbor(q, d)
                local o = n and board[n]
                if o and o.owner ~= side and effValue(g, board, q, d) > effValue(g, board, n, OPP[d]) then
                    if flip(n) then queue[#queue + 1] = n end
                end
            end
        end
        info.combo = #queue - direct
    end
    return info
end

local function score(g)
    local b, r = 0, 0
    for k = 1, CELLS do
        local c = g.board[k]
        if c then if c.owner == "blue" then b = b + 1 else r = r + 1 end end
    end
    for _ in pairs(g.hand.blue) do b = b + 1 end
    for _ in pairs(g.hand.red) do r = r + 1 end
    return b, r
end
local function boardFull(g) for k = 1, CELLS do if not g.board[k] then return false end end return true end

local function copyBoard(board)
    local o = {}
    for k = 1, CELLS do
        local c = board[k]
        if c then o[k] = { id = c.id, owner = c.owner, holo = c.holo, mod = c.mod } end
    end
    return o
end

-- C'Thun: Felder mit eigenen Ahn'Qiraj-Karten (Beschwörung braucht 3, einmal pro Spiel)
local function summonCells(g, side)
    local list = {}
    if g.summoned and g.summoned[side] then return list end
    for k = 1, CELLS do
        local c = g.board[k]
        if c and c.owner == side and IS_QIRAJI[c.id] and c.id ~= CTHUN then list[#list + 1] = k end
    end
    return list
end
local function canSummon(g, side) return #summonCells(g, side) >= 3 end
local function hasCThun(g, side)
    for _, id in pairs(g.hand[side]) do if id == CTHUN then return true end end
    return false
end
-- kann side noch etwas tun? (normale Karte + freies Feld, oder C'Thun beschwören)
local function canMove(g, side)
    local free = not boardFull(g)
    for _, id in pairs(g.hand[side]) do
        if id == CTHUN then
            if canSummon(g, side) then return true end
        elseif free then
            return true
        end
    end
    return false
end
-- Beschwörung: k = angeklicktes Ahn'Qiraj-Feld; die zwei schwächsten anderen verschwinden
local function summonApply(board, k, side)
    local others = {}
    for q = 1, CELLS do
        local c = board[q]
        if q ~= k and c and c.owner == side and IS_QIRAJI[c.id] and c.id ~= CTHUN then others[#others + 1] = q end
    end
    table.sort(others, function(a, b)
        local pa, pb = power(board[a].id), power(board[b].id)
        if pa ~= pb then return pa < pb end
        return a < b
    end)
    local gone = { k }
    for i = 1, 2 do
        local q = others[i]
        if q then gone[#gone + 1] = q; board[q] = nil end
    end
    board[k] = { id = CTHUN, owner = side, holo = true, mod = 0 }
    return gone
end

---------------------------------------------------------------------------
-- Gegner: der Wirt rechnet jeden Zug mit allen Regeln durch
---------------------------------------------------------------------------
local function aiMove(g, side)
    side = side or "red"
    local moves = {}
    local before = 0
    for k = 1, CELLS do if g.board[k] and g.board[k].owner == side then before = before + 1 end end
    -- Beschwörung verhindern: hat der Gegner C'Thun in der Hand und schon 2+ Ahn'Qiraj liegen,
    -- sind seine Ahn'Qiraj-Karten besonders lohnende Ziele
    local foe = (side == "red") and "blue" or "red"
    local foeQ = {}
    if hasCThun(g, foe) and not (g.summoned and g.summoned[foe]) then
        local cells = summonCells(g, foe)
        if #cells >= 2 then for _, k in ipairs(cells) do foeQ[k] = true end end
    end
    -- Ben 04.12.: leichte Wirte verschätzen sich öfter (bis zu einem ganzen Stich)
    local noise = g.smart and 6 or math.floor(25 + 80 * (1 - ((db and db.duellSkill) or 0.3)))
    for slot, id in pairs(g.hand[side]) do
        for k = 1, CELLS do
            if not g.board[k] and id ~= CTHUN then
                local b2 = copyBoard(g.board)
                b2[k] = { id = id, owner = side, mod = 0 }
                resolve(g, b2, k, side, function() return 1 end)
                local mine = 0
                for q = 1, CELLS do if b2[q] and b2[q].owner == side then mine = mine + 1 end end
                local gain = mine - before - 1
                local exposed = 0
                for d = 1, 4 do
                    local n = neighbor(k, d)
                    if n and not b2[n] then exposed = exposed + (10 - effValue(g, b2, k, d)) end
                end
                -- der Wirt ist kein Großmeister: etwas Zufall im Urteil
                local sc = gain * 100 - exposed - power(id) * 0.5 + rnd(noise)
                for q in pairs(foeQ) do if b2[q] and b2[q].owner == side then sc = sc + 60 end end
                moves[#moves + 1] = { slot = slot, k = k, sc = sc }
            end
        end
    end
    if #moves == 0 then return end
    table.sort(moves, function(a, b) return a.sc > b.sc end)
    -- der Wirt spielt nur manchmal den besten Zug; wie oft, hängt von der Schwierigkeit ab
    -- Ben 04.12.: war zu hart – Wirte spielen deutlich seltener den besten Zug
    local smart = g.smart or (0.15 + 0.7 * ((db and db.duellSkill) or 0.3))     -- Bosse: immer höchste Stufe
    if math.random() < smart then return moves[1] end
    local half = math.max(1, math.ceil(#moves / 2))
    return moves[rnd(half)]
end

---------------------------------------------------------------------------
-- Karten zeichnen
---------------------------------------------------------------------------
local holoCards = {}

local function grad(tex, dir, r1, g1, b1, a1, r2, g2, b2, a2)
    tex:SetTexture(WHITE8)
    if tex.SetGradient and CreateColor then
        tex:SetGradient(dir, CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2))
    else
        tex:SetVertexColor(r2, g2, b2, (a1 + a2) / 2)
    end
end

local function setIcon(tex, path, fallback)
    local ok = tex:SetTexture(path)
    if ok == false and fallback then tex:SetTexture(fallback) end
end

-- Kartenaufbau (Ben 03.12., Grafik aus der Übergabe):
--   Bild (Icon oder bei Holo die 3D-Figur) · Rahmen je Seltenheit mit vier Werte-Medaillons
--   (14 % vom Rand) · Ecke links oben Familie, rechts oben Element · Besitzer = farbiger Außenrand
local MED = { { 0.5, 0.14 }, { 0.86, 0.5 }, { 0.5, 0.86 }, { 0.14, 0.5 } }
local function at(tex, parent, R, fx, fy, s)
    tex:SetSize(R * s, R * s)
    tex:SetPoint("CENTER", parent, "TOPLEFT", R * fx, -R * fy)
end

-- withModel: Karte bekommt ein 3D-Modell für Holo (nur Brett, Hand, Beute – nicht die Sammlung)
local function cardFrame(parent, size, withModel)
    local f = CreateFrame("Button", nil, parent, "BackdropTemplate")
    f:SetSize(size, size)
    local edge = size < 50 and 2 or 3
    f:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = edge })
    f:SetBackdropColor(0.05, 0.05, 0.05, 1)
    f:SetClipsChildren(true)
    local R = size - 2 * edge
    local inner = R * 0.07
    f.art = f:CreateTexture(nil, "ARTWORK")
    f.art:SetPoint("TOPLEFT", edge + inner, -edge - inner); f.art:SetPoint("BOTTOMRIGHT", -edge - inner, edge + inner)
    f.art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.tint = f:CreateTexture(nil, "ARTWORK", nil, 2)
    f.tint:SetAllPoints(f.art)
    f.tint:SetTexture(WHITE8)
    f.tint:SetVertexColor(0, 0, 0, 0)
    if withModel and CreateFrame then
        local m = CreateFrame("PlayerModel", nil, f)
        m:SetAllPoints(f.art)
        m:SetFrameLevel(f:GetFrameLevel() + 1)
        m:Hide()
        f.model = m
    end
    -- Holo-Schicht: Folie (läuft seitlich durch), Glanzband, Funkeln
    local h = CreateFrame("Frame", nil, f)
    h:SetAllPoints(f.art)
    h:SetFrameLevel(f:GetFrameLevel() + 2)
    h:SetClipsChildren(true)
    h.folie = h:CreateTexture(nil, "OVERLAY")
    h.folie:SetAllPoints()
    h.folie:SetTexture(MEDIA .. "Holo_Folie", "REPEAT", "REPEAT")
    h.folie:SetBlendMode("ADD")
    h.folie:SetAlpha(0.5)
    h.band = h:CreateTexture(nil, "OVERLAY", nil, 1)
    h.band:SetSize(size * 0.45, size * 2)
    h.band:SetPoint("CENTER", h, "LEFT", 0, 0)
    grad(h.band, "HORIZONTAL", 1, 1, 1, 0, 1, 1, 1, 0.5)
    h.band:SetBlendMode("ADD")
    if h.band.SetRotation then h.band:SetRotation(math.rad(25)) end
    h.ag = h.band:CreateAnimationGroup()
    h.ag:SetLooping("REPEAT")
    local mv = h.ag:CreateAnimation("Translation")
    mv:SetOffset(size * 1.6, 0)
    mv:SetDuration(2.2)
    mv:SetSmoothing("IN_OUT")
    local wait = h.ag:CreateAnimation("Alpha")
    wait:SetFromAlpha(1); wait:SetToAlpha(1); wait:SetDuration(1.2); wait:SetOrder(2)
    h.spark = h:CreateTexture(nil, "OVERLAY", nil, 2)
    h.spark:SetTexture(MEDIA .. "Holo_Funkeln")
    h.spark:SetBlendMode("ADD")
    h.spark:SetSize(size * 0.28, size * 0.28)
    h.spark:Hide()
    h:Hide()
    f.holo = h
    -- Rahmen und alles darauf
    local top = CreateFrame("Frame", nil, f)
    top:SetPoint("TOPLEFT", edge, -edge); top:SetPoint("BOTTOMRIGHT", -edge, edge)
    top:SetFrameLevel(f:GetFrameLevel() + 3)
    f.top = top
    f.frame = top:CreateTexture(nil, "ARTWORK")
    f.frame:SetAllPoints()
    f.back = top:CreateTexture(nil, "ARTWORK", nil, 1)
    f.back:SetAllPoints()
    f.back:SetTexture(MEDIA .. "Rueckseite")
    f.back:Hide()
    f.fam = top:CreateTexture(nil, "OVERLAY"); at(f.fam, top, R, 0.12, 0.12, 0.13)
    f.elem = top:CreateTexture(nil, "OVERLAY"); at(f.elem, top, R, 0.88, 0.12, 0.13)
    f.chain = top:CreateTexture(nil, "OVERLAY"); at(f.chain, top, R, 0.30, 0.87, 0.14)
    f.chain:SetTexture(MEDIA .. "Sym_Kette")
    f.seal = top:CreateTexture(nil, "OVERLAY", nil, 1); at(f.seal, top, R, 0.72, 0.70, 0.34)
    f.seal:SetTexture(MEDIA .. "Siegel_Veteran")
    f.lock = top:CreateTexture(nil, "OVERLAY", nil, 1); at(f.lock, top, R, 0.5, 0.5, 0.34)
    f.lock:SetTexture(MEDIA .. "Sym_Schloss")
    f.lock:Hide()
    f.n = {}
    -- Zahlen: auf dem Feld 20, Handkarten 16, kleine Karten (Sammlung, Anleitung) nach Größe
    local fs = size >= 120 and 20 or size >= 80 and 16 or math.max(9, math.floor(R * 0.16))
    for d = 1, 4 do
        local t = txt(top, fs, { 1, 1, 1 }, "THICKOUTLINE")
        t:SetShadowColor(0, 0, 0, 1); t:SetShadowOffset(1.5, -1.5)
        t:SetPoint("CENTER", top, "TOPLEFT", R * MED[d][1], -R * MED[d][2])
        f.n[d] = t
    end
    f.tag = txt(top, math.max(7, math.floor(size * 0.11)), { 1, 1, 1 }, "OUTLINE")
    f.tag:SetPoint("TOP", top, "TOP", 0, -R * 0.27)
    f.tag:SetText("HOLO")
    f.tag:Hide()
    f.sel = top:CreateTexture(nil, "OVERLAY", nil, 3)
    f.sel:SetPoint("TOPLEFT", -3, 3); f.sel:SetPoint("BOTTOMRIGHT", 3, -3)
    f.sel:SetColorTexture(1, 0.92, 0.15, 0.3)
    f.sel:Hide()
    return f
end

---------------------------------------------------------------------------
-- Holo = lebendes 3D-Modell (dreht sich langsam, ab und zu eine Zusatzanimation)
---------------------------------------------------------------------------
local ANIM_STAND, ANIM_ATTACK, ANIM_HIT = 0, 16, 9
local ANIM_EXTRA = { 53, 60, 64, 66, 69 }       -- Brüllen/Emotes, falls das Modell sie hat
local liveModels = {}

local function hasAnim(m, a) return not m.HasAnimation or m:HasAnimation(a) end
local function playAnim(f, a, back)
    local m = f and f.model
    if not (m and m:IsShown() and m.SetAnimation) or not hasAnim(m, a) then return end
    m:SetAnimation(a)
    m.animUntil = GetTime() + (back or 1.6)
end

local function setModel(f, id, on)
    local m = f.model
    if not m then return false end
    local c = CARDS[id]
    if not (on and hasFigure(c)) or c.noModel then
        m:Hide(); liveModels[m] = nil
        return false
    end
    local key = id .. ":" .. (c.rev or 0)
    if m.key ~= key then
        m.id, m.key = id, key
        if m.ClearModel then m:ClearModel() end
        loadFigure(m, c)
        if m.SetPortraitZoom then m:SetPortraitZoom(0) end
        if m.SetCamDistanceScale then m:SetCamDistanceScale(1.4) end
        m.facing = 0.5
        m:SetFacing(m.facing)
        m.nextExtra = GetTime() + 8 + math.random() * 4
        -- kein Modell geladen → Icon bleibt. DisplayID: nicht mehr versuchen;
        -- NPC-ID: der Spielclient kennt die Kreatur evtl. noch nicht → beim nächsten Mal wieder versuchen
        C_Timer.After(c.display and 0.5 or 1.5, function()
            if m.key == key and m.GetModelFileID and not m:GetModelFileID() then
                if c.display then c.noModel = true else m.key = nil end
                m:Hide(); liveModels[m] = nil
                f.art:SetAlpha(1)
            end
        end)
    end
    m:Show()
    liveModels[m] = true
    return true
end

local function setHolo(f, on, id)
    local hasModel = setModel(f, id, on)
    if on then
        if not f.holo:IsShown() then f.holo:Show(); f.holo.ag:Play() end
        f.tag:Show()
        f.art:SetAlpha(hasModel and 0.25 or 1)
        f.holo.folie:SetAlpha(hasModel and 0.3 or 0.5)
        holoCards[f] = true
    else
        if f.holo:IsShown() then f.holo.ag:Stop(); f.holo:Hide() end
        f.tag:Hide()
        f.art:SetAlpha(1)
        holoCards[f] = nil
    end
end

local hue, scroll = 0, 0
local holoTick = CreateFrame("Frame")
holoTick:SetScript("OnUpdate", function(_, el)
    if not next(holoCards) and not next(liveModels) then return end
    local now = GetTime()
    hue = (hue + el * 0.12) % 1
    scroll = (scroll + el * 0.06) % 1
    local function c(o) return 0.5 + 0.5 * math.sin((hue + o) * 2 * math.pi) end
    local r, g, b = c(0), c(1 / 3), c(2 / 3)
    for f in pairs(holoCards) do
        if f:IsVisible() then
            local h = f.holo
            h.folie:SetTexCoord(scroll, scroll + 1, 0, 1)
            h.folie:SetVertexColor(0.6 + 0.4 * r, 0.6 + 0.4 * g, 0.6 + 0.4 * b)
            f.tag:SetTextColor(r, g, b)
            -- Funkeln: höchstens eins alle paar Sekunden (Flipbook 4×4)
            if not h.sparkAt or now > h.sparkAt + 0.8 then
                h.spark:Hide()
                if not h.sparkNext then h.sparkNext = now + 2 + math.random() * 4 end
                if now >= h.sparkNext then
                    h.sparkAt, h.sparkNext = now, nil
                    local w, hh = h:GetWidth() or 40, h:GetHeight() or 40
                    h.spark:ClearAllPoints()
                    h.spark:SetPoint("CENTER", h, "TOPLEFT", w * (0.2 + 0.6 * math.random()), -hh * (0.2 + 0.6 * math.random()))
                    h.spark:Show()
                end
            end
            if h.spark:IsShown() then
                local fr = math.min(15, math.floor((now - h.sparkAt) / 0.8 * 16))
                local cx, cy = fr % 4, math.floor(fr / 4)
                h.spark:SetTexCoord(cx / 4, (cx + 1) / 4, cy / 4, (cy + 1) / 4)
            end
        end
    end
    for m in pairs(liveModels) do
        if m:IsVisible() then
            m.facing = (m.facing or 0) + el * 0.35
            m:SetFacing(m.facing)
            if m.id == CTHUN and m.SetModelScale then      -- C'Thun pulsiert langsam
                m:SetModelScale(1 + 0.07 * math.sin(now * 2.2))
            end
            if m.animUntil and now > m.animUntil then
                m.animUntil = nil
                if m.SetAnimation then m:SetAnimation(ANIM_STAND) end
            elseif not m.animUntil and m.nextExtra and now > m.nextExtra then
                m.nextExtra = now + 8 + math.random() * 4
                local a = ANIM_EXTRA[math.random(#ANIM_EXTRA)]
                if m.SetAnimation and hasAnim(m, a) then m:SetAnimation(a); m.animUntil = now + 2.5 end
            end
        end
    end
end)

-- eff: wirksame Werte {oben, rechts, unten, links} (Brett) – grün höher, rot niedriger
local function paint(f, id, owner, hidden, holo, eff)
    if not id then f:Hide(); setHolo(f, false, nil) return end
    f:Show()
    local card = CARDS[id]
    local col = owner == "blue" and BLUE or RED
    f:SetBackdropColor(0.05, 0.05, 0.05, 1)
    if owner then f:SetBackdropBorderColor(col[1], col[2], col[3], 1)
    else f:SetBackdropBorderColor(0.1, 0.08, 0.06, 1) end
    f.lock:Hide()
    if hidden then
        f.back:Show(); f.frame:Hide()
        for d = 1, 4 do f.n[d]:Hide() end
        f.fam:Hide(); f.elem:Hide(); f.chain:Hide(); f.seal:Hide()
        setHolo(f, false, id)
        return
    end
    f.back:Hide(); f.frame:Show()
    f.frame:SetTexture(MEDIA .. RAR_FILE[card.rarity])
    setIcon(f.art, card[2], FAMILY_ICON[card.family])
    f.art:SetDesaturated(false)
    if owner then f.tint:SetVertexColor(col[1], col[2], col[3], 0.18) else f.tint:SetVertexColor(0, 0, 0, 0) end
    for d = 1, 4 do
        local base, v = card[2 + d], eff and eff[d] or card[2 + d]
        f.n[d]:SetText(num(v))
        if v > base then f.n[d]:SetTextColor(0.5, 1, 0.5)
        elseif v < base then f.n[d]:SetTextColor(1, 0.45, 0.45)
        else f.n[d]:SetTextColor(1, 1, 1) end
        f.n[d]:Show()
    end
    f.fam:SetTexture(MEDIA .. FAM_FILE[card.family]); f.fam:Show()
    if card.element then f.elem:SetTexture(MEDIA .. ELEM[card.element].file); f.elem:Show() else f.elem:Hide() end
    f.chain:SetShown(PAIR_OF[id] ~= nil)
    f.seal:SetShown(id == VET_GIFT and holo and tz and tz.veteran and true or false)
    setHolo(f, holo and true or false, id)
end

local function cardTooltip(id, extra)
    local card = CARDS[id]
    GameTooltip:AddLine(card[1], RAR_COL[card.rarity][1], RAR_COL[card.rarity][2], RAR_COL[card.rarity][3])
    GameTooltip:AddLine(("%s · %s%s"):format(RAR_NAME[card.rarity], FAM_NAME[card.family],
        card.element and (" · " .. ELEM[card.element].name) or ""), 0.8, 0.8, 0.8)
    GameTooltip:AddLine(("Oben %s · Rechts %s · Unten %s · Links %s"):format(num(card[3]), num(card[4]), num(card[5]),
        num(card[6])), 1, 1, 1)
    if card.rarity == 3 then GameTooltip:AddLine("Rudel: +1 an der Kante zu einer Karte gleicher Familie", 0.4, 0.7, 1, true) end
    local p = PAIR_OF[id]
    if p then
        local partner = CARDS[p.a == id and p.b or p.a][1]
        GameTooltip:AddLine("Paar mit " .. partner .. ":", 1, 0.82, 0.3)
        GameTooltip:AddLine(p.effect, 1, 1, 1, true)
    end
    if extra then GameTooltip:AddLine(extra[1], extra[2] or 0.5, extra[3] or 1, extra[4] or 0.5, true) end
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local function snd(name)
    if db and db.duellSound == false then return end
    local id = SOUNDKIT and SOUNDKIT[name]
    if id then pcall(PlaySound, id, "SFX") end
end

local refresh, place, newGame, onNewButton
local mod_toggleColl, mod_toggleRules, pvpChallenge, showBossPick
local paintColl

-- großer Schriftzug über dem Feld (Effekte)
local function flash(text, col)
    if not win then return end
    col = col or YELL
    win.fx:SetText(text)
    win.fx:SetTextColor(col[1], col[2], col[3])
    win.fxAg:Stop(); win.fxAg:Play()
end

local function build()
    win = CreateFrame("Frame", "GreifzeitDuell", UIParent, "BackdropTemplate")
    win:SetSize(W, H)
    -- neue Fenstergröße: beim ersten Öffnen mittig und in Normalgröße
    if db.duellLayout ~= LAYOUT then
        db.duellPoint, db.duellScale, db.duellLayout = nil, nil, LAYOUT
    end
    win:SetScale(db.duellScale or 1)
    local p = db.duellPoint
    if p then win:SetPoint(p[1], UIParent, p[3], p[4], p[5]) else win:SetPoint("CENTER", 0, 0) end
    win:SetFrameStrata("HIGH")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    local function savePoint()
        local a, _, c, x, y = win:GetPoint(1)
        db.duellPoint = { a, "UIParent", c, x, y }
    end
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        savePoint()
    end)
    -- Größe: Strg + Mausrad (0,7–1,5), Mitte bleibt stehen; Rechtsklick auf den Titel = zurück
    local function setScale(s)
        s = math.max(SCALE_MIN, math.min(SCALE_MAX, math.floor(s * 20 + 0.5) / 20))
        local old = win:GetScale()
        local cx, cy = win:GetCenter()
        win:SetScale(s)
        if cx then
            -- GetCenter liefert Fensterkoordinaten (mit alter Skalierung) → umrechnen, damit die Mitte bleibt
            local k = old / s
            win:ClearAllPoints()
            win:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx * k, cy * k)
        end
        db.duellScale = (s ~= 1) and s or nil
        savePoint()
    end
    win:EnableMouseWheel(true)
    win:SetScript("OnMouseWheel", function(_, delta)
        if IsControlKeyDown and IsControlKeyDown() then setScale(win:GetScale() + delta * 0.05) end
    end)
    win.setScale = setScale
    win:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 3 })
    win:SetBackdropColor(0.05, 0.03, 0.02, 0.97)
    win:SetBackdropBorderColor(YELL[1], YELL[2], YELL[3], 1)
    -- Tisch (Beschlagrahmen = Spielfläche), auf das Fensterformat zugeschnitten
    local table_ = win:CreateTexture(nil, "BACKGROUND", nil, 1)
    table_:SetPoint("TOPLEFT", 3, -3); table_:SetPoint("BOTTOMRIGHT", -3, 3)
    table_:SetTexture(MEDIA .. "Tisch")
    win.table_ = table_
    local dim = win:CreateTexture(nil, "BACKGROUND", nil, 2)
    dim:SetAllPoints(table_)
    dim:SetColorTexture(0, 0, 0, 0.25)

    win.title = txt(win, 22, YELL, "THICKOUTLINE")
    win.title:SetPoint("TOP", 0, -12)
    win.title:SetText("TAVERNENZAUBER")
    -- Titel: Rechtsklick setzt die Größe zurück; Ziehen verschiebt weiter das Fenster
    local tbtn = CreateFrame("Button", nil, win)
    tbtn:SetPoint("TOPLEFT", win.title, "TOPLEFT", -10, 4)
    tbtn:SetPoint("BOTTOMRIGHT", win.title, "BOTTOMRIGHT", 10, -4)
    tbtn:RegisterForClicks("RightButtonUp")
    tbtn:RegisterForDrag("LeftButton")
    tbtn:SetScript("OnDragStart", function() win:StartMoving() end)
    tbtn:SetScript("OnDragStop", function() win:GetScript("OnDragStop")(win) end)
    tbtn:SetScript("OnClick", function() setScale(1) end)
    tbtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Tavernenzauber")
        GameTooltip:AddLine("Strg + Mausrad: Größe ändern", 1, 1, 1)
        GameTooltip:AddLine("Rechtsklick: Größe zurücksetzen", 1, 1, 1)
        GameTooltip:AddLine("Ziehen: verschieben", 1, 1, 1)
        GameTooltip:Show()
    end)
    tbtn:SetScript("OnLeave", GameTooltip_Hide)
    win.score = txt(win, 18, { 1, 1, 1 }, "THICKOUTLINE")
    win.score:SetPoint("TOP", win.title, "BOTTOM", 0, -4)
    win.rule = txt(win, 13, YELL)
    win.rule:SetPoint("BOTTOM", 0, 84)
    win.rule:SetWidth(W - 40)
    win.msg = txt(win, 14, CYAN)
    win.msg:SetPoint("BOTTOM", 0, 56)
    win.msg:SetWidth(W - 40)

    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)

    -- Porträts im Ring (Portraitrahmen: Ring oben, Namensschild unten)
    local function portrait(anchor, x, col)
        local f = CreateFrame("Frame", nil, win)
        f:SetSize(46, 46)
        f:SetPoint(anchor, x, -8)
        f:SetFrameLevel(win:GetFrameLevel() + 14)
        f.tex = f:CreateTexture(nil, "ARTWORK")
        f.tex:SetSize(46 * 0.7, 46 * 0.7)
        f.tex:SetPoint("CENTER", f, "TOP", 0, -46 * 0.41)
        -- tex = Porträt (SetPortraitTexture ist schon rund, verträgt keine Maske); icon = Symbol, rund maskiert
        f.icon = f:CreateTexture(nil, "ARTWORK")
        f.icon:SetAllPoints(f.tex)
        if f.icon.SetMask then pcall(f.icon.SetMask, f.icon, "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask") end
        f.icon:Hide()
        f.ring = f:CreateTexture(nil, "OVERLAY")
        f.ring:SetAllPoints()
        f.ring:SetTexture(MEDIA .. "Portraitrahmen")
        f.ring:SetVertexColor(0.6 + 0.4 * col[1], 0.6 + 0.4 * col[2], 0.6 + 0.4 * col[3])
        return f
    end
    win.pBlue = portrait("TOPLEFT", 14, BLUE)
    win.pRed = portrait("TOPRIGHT", -38, RED)
    win.nBlue = txt(win, 13, BLUE, "THICKOUTLINE"); win.nBlue:SetPoint("LEFT", win.pBlue, "RIGHT", 4, 4)
    win.nRed = txt(win, 13, RED, "THICKOUTLINE"); win.nRed:SetPoint("RIGHT", win.pRed, "LEFT", -4, 4)

    -- Hausregel-Schild links neben dem Titel
    win.shield = win:CreateTexture(nil, "ARTWORK")
    win.shield:SetSize(44, 44)
    win.shield:SetPoint("RIGHT", win.title, "LEFT", -10, -8)
    win.shieldLock = win:CreateTexture(nil, "OVERLAY")
    win.shieldLock:SetSize(20, 20)
    win.shieldLock:SetPoint("CENTER", win.shield, "CENTER", 0, -2)
    win.shieldLock:SetTexture(MEDIA .. "Sym_Schloss")

    -- Brett 3 × 3 oder 4 × 4 (16 Felder angelegt, win.layout zeigt die nötigen)
    local S, G, BY = 140, 8, -78          -- Feld 140, Karte darin 132
    win.boardC = CreateFrame("Frame", nil, win)      -- Mitte des Bretts (für Schriftzug, Banner, Auge)
    win.boardC:SetSize(1, 1)
    win.cells = {}
    for k = 1, 16 do
        local slot = CreateFrame("Button", nil, win, "BackdropTemplate")
        slot:SetSize(S, S)
        slot.bg = slot:CreateTexture(nil, "BACKGROUND")
        slot.bg:SetAllPoints()
        slot.bg:SetTexture(MEDIA .. "Feld_Zelle")
        slot:SetHighlightTexture(WHITE8)
        slot:GetHighlightTexture():SetVertexColor(1, 0.92, 0.15, 0.12)
        slot:SetScript("OnClick", function() place(k) end)
        -- Elementfeld: eigenes Feldbild, über der Karte das Element klein in der Ecke
        slot.elemBig = slot:CreateTexture(nil, "ARTWORK")
        slot.elemBig:SetAllPoints()
        slot.card = cardFrame(slot, S - 8, true)
        slot.card:SetPoint("CENTER")
        slot.card:EnableMouse(false)
        local top = CreateFrame("Frame", nil, slot)
        top:SetAllPoints()
        top:SetFrameLevel(slot.card:GetFrameLevel() + 6)
        slot.elemSmall = top:CreateTexture(nil, "OVERLAY")
        slot.elemSmall:SetSize(30, 30)
        slot.elemSmall:SetPoint("TOPRIGHT", 6, 6)
        slot:SetScript("OnEnter", function(self)
            local e = game and game.elem[k]
            local c = game and game.board[k]
            if not (e or c) then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if c then cardTooltip(c.id) end
            if e then
                GameTooltip:AddLine(("Elementfeld %s: passende Karte +1, andere −1"):format(ELEM[e].name),
                    ELEM[e].col[1], ELEM[e].col[2], ELEM[e].col[3], true)
            end
            GameTooltip:Show()
        end)
        slot:SetScript("OnLeave", GameTooltip_Hide)
        win.cells[k] = slot
    end

    -- Effekt-Schriftzug
    win.fx = txt(win, 32, YELL, "THICKOUTLINE")
    win.fx:SetPoint("CENTER", win.boardC, "CENTER")
    win.fx:SetAlpha(0)
    local fxHolder = CreateFrame("Frame", nil, win)
    fxHolder:SetFrameLevel(win:GetFrameLevel() + 25)
    fxHolder:SetAllPoints()
    win.fx:SetParent(fxHolder)
    win.fxAg = win.fx:CreateAnimationGroup()
    local a1 = win.fxAg:CreateAnimation("Alpha"); a1:SetFromAlpha(0); a1:SetToAlpha(1); a1:SetDuration(0.15)
    local a2 = win.fxAg:CreateAnimation("Alpha"); a2:SetFromAlpha(1); a2:SetToAlpha(1); a2:SetDuration(0.9); a2:SetOrder(2)
    local a3 = win.fxAg:CreateAnimation("Alpha"); a3:SetFromAlpha(1); a3:SetToAlpha(0); a3:SetDuration(0.6); a3:SetOrder(3)
    win.fxAg:SetScript("OnFinished", function() win.fx:SetAlpha(0) end)

    -- Banner Sieg/Niederlage über dem Feld
    win.banner = fxHolder:CreateTexture(nil, "ARTWORK")
    win.banner:SetSize(440, 220)
    win.banner:SetPoint("CENTER", win.boardC, "CENTER")
    win.banner:Hide()
    win.bannerAg = win.banner:CreateAnimationGroup()
    local b1 = win.bannerAg:CreateAnimation("Alpha"); b1:SetFromAlpha(0); b1:SetToAlpha(1); b1:SetDuration(0.25)
    local b2 = win.bannerAg:CreateAnimation("Alpha"); b2:SetFromAlpha(1); b2:SetToAlpha(1); b2:SetDuration(1.6); b2:SetOrder(2)
    local b3 = win.bannerAg:CreateAnimation("Alpha"); b3:SetFromAlpha(1); b3:SetToAlpha(0); b3:SetDuration(0.5); b3:SetOrder(3)
    win.bannerAg:SetScript("OnFinished", function() win.banner:Hide() end)

    -- C'Thun: Felder zum Beschwören leuchten rot
    for k = 1, 16 do
        local slot = win.cells[k]
        local gl = CreateFrame("Frame", nil, slot)
        gl:SetAllPoints()
        gl:SetFrameLevel(slot.card:GetFrameLevel() + 7)
        gl.t = gl:CreateTexture(nil, "OVERLAY")
        gl.t:SetPoint("TOPLEFT", -4, 4); gl.t:SetPoint("BOTTOMRIGHT", 4, -4)
        gl.t:SetColorTexture(0.9, 0.1, 0.25, 0.35)
        gl.t:SetBlendMode("ADD")
        local ag = gl:CreateAnimationGroup(); ag:SetLooping("BOUNCE")
        local a = ag:CreateAnimation("Alpha"); a:SetFromAlpha(0.35); a:SetToAlpha(1); a:SetDuration(0.6)
        gl.ag = ag
        gl:Hide()
        slot.glow = gl
    end

    -- C'Thun erscheint: Fenster kurz dunkel, rotes Auge
    local dark = CreateFrame("Frame", nil, win)
    dark:SetAllPoints()
    dark:SetFrameLevel(win:GetFrameLevel() + 70)
    dark.bg = dark:CreateTexture(nil, "BACKGROUND"); dark.bg:SetAllPoints(); dark.bg:SetColorTexture(0, 0, 0, 0.85)
    dark.eye = dark:CreateTexture(nil, "ARTWORK")
    dark.eye:SetSize(210, 210)
    dark.eye:SetPoint("CENTER", win.boardC, "CENTER")
    dark.eye:SetTexture(I .. "Spell_Shadow_EvilEye")
    dark.eye:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    dark.eye:SetVertexColor(1, 0.2, 0.2)
    if dark.eye.SetMask then dark.eye:SetMask("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask") end
    dark.glowEye = dark:CreateTexture(nil, "OVERLAY")
    dark.glowEye:SetAllPoints(dark.eye)
    dark.glowEye:SetTexture(MEDIA .. "Holo_Funkeln")
    dark.glowEye:SetTexCoord(0, 0.25, 0, 0.25)
    dark.glowEye:SetBlendMode("ADD"); dark.glowEye:SetVertexColor(1, 0.1, 0.1)
    dark.word = txt(dark, 26, { 1, 0.25, 0.3 }, "THICKOUTLINE")
    dark.word:SetPoint("TOP", dark.eye, "BOTTOM", 0, -6)
    dark.word:SetText("C'THUN ERWACHT")
    dark:SetAlpha(0)
    dark:EnableMouse(false)
    local dag = dark:CreateAnimationGroup()
    local d1 = dag:CreateAnimation("Alpha"); d1:SetFromAlpha(0); d1:SetToAlpha(1); d1:SetDuration(0.35)
    local d2 = dag:CreateAnimation("Alpha"); d2:SetFromAlpha(1); d2:SetToAlpha(1); d2:SetDuration(1.1); d2:SetOrder(2)
    local d3 = dag:CreateAnimation("Alpha"); d3:SetFromAlpha(1); d3:SetToAlpha(0); d3:SetDuration(0.7); d3:SetOrder(3)
    dag:SetScript("OnPlay", function() dark:Show() end)
    dag:SetScript("OnFinished", function() dark:SetAlpha(0); dark:Hide() end)
    dark:Hide()
    win.dark, win.darkAg = dark, dag

    -- Hände: links du, rechts der Gegner. 7 Karten à 88 px in 2 Spalten (außen 4, innen 3,
    -- versetzt), ohne Überlappung. Karte unter der Maus / gewählte rückt 6 px zum Brett.
    local HS, HG, HY, HX = 88, 6, -80, 18
    local base = win:GetFrameLevel() + 2
    local function setLevel(f, L)
        f:SetFrameLevel(L)
        if f.model then f.model:SetFrameLevel(L + 1) end
        f.holo:SetFrameLevel(L + 2)
        f.top:SetFrameLevel(L + 3)
    end
    local function lay(f)
        local up = f.hover or f.chosen
        local split = (win.handSplit or 4)
        local inner = f.i > split
        local row = inner and (f.i - split - 1) or (f.i - 1)
        local x = HX + (inner and (HS + HG) or 0) + (up and 6 or 0)
        local y = HY - row * (HS + HG) - (inner and (HS + HG) / 2 or 0)
        local s = f.side == "blue" and 1 or -1
        f:ClearAllPoints()
        f:SetPoint(f.side == "blue" and "TOPLEFT" or "TOPRIGHT", s * x, y)
        setLevel(f, base + f.i * 5 + (up and 60 or 0))
    end
    win.layHand = lay
    win.handSplit = 4
    win.shop, win.talents = false, false          -- Paket 5: werden beim ersten Öffnen gebaut
    -- Karte am Mauszeiger beim Ziehen
    local ghost = cardFrame(win, HS)
    ghost:EnableMouse(false)
    ghost:SetFrameStrata("TOOLTIP")
    ghost:SetAlpha(0.9)
    ghost:SetScript("OnUpdate", function(self)
        local x, y = GetCursorPosition()
        local s = self:GetEffectiveScale()
        self:ClearAllPoints()
        self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / s, y / s)
    end)
    ghost:Hide()
    win.ghost = ghost
    win.hand = { blue = {}, red = {} }
    for i = 1, HAND_MAX + 1 do
        local hb = cardFrame(win, HS, true)
        hb.side, hb.i = "blue", i
        lay(hb)
        hb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        hb:SetScript("OnClick", function(self, button)
            if button == "RightButton" then
                if self.slot and C5.reshuffle then C5.reshuffle(self.slot) end
                return
            end
            if self.slot and win.onHandClick then win.onHandClick(self.slot) end
        end)
        -- Ziehen & Ablegen: Karte aufs Feld ziehen (Klick – Klick geht weiter)
        hb:RegisterForDrag("LeftButton")
        hb:SetScript("OnDragStart", function(self)
            if not (self.slot and game and game.turn == "blue" and not game.over) then return end
            if game.sel ~= self.slot and win.onHandClick then win.onHandClick(self.slot) end
            if game.sel ~= self.slot then return end          -- z. B. C'Thun ohne 3 Ahn'Qiraj
            local id = game.hand.blue[self.slot]
            if not id then return end
            GameTooltip:Hide()
            win.dragFrom = self
            self:SetAlpha(0.35)
            paint(win.ghost, id, "blue")
            win.ghost:Show()
        end)
        hb:SetScript("OnDragStop", function(self)
            if win.dragFrom ~= self then return end
            win.dragFrom = nil
            win.ghost:Hide()
            self:SetAlpha(1)
            for k = 1, CELLS do
                local cell = win.cells[k]
                if cell:IsVisible() and cell:IsMouseOver() then place(k) return end
            end
        end)
        hb:SetScript("OnEnter", function(self)
            local id = self.slot and game and game.hand.blue[self.slot]
            if not id then return end
            self.hover = true; lay(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            cardTooltip(id, id == CTHUN and { "Beschwörung: 3 eigene Ahn'Qiraj-Karten auf dem Feld, C'Thun wählen, "
                .. "dann eine davon anklicken. Einmal pro Spiel.", 1, 0.3, 0.35 } or nil)
            GameTooltip:Show()
        end)
        hb:SetScript("OnLeave", function(self) self.hover = nil; lay(self); GameTooltip:Hide() end)
        win.hand.blue[i] = hb
        local hr = cardFrame(win, HS, true)
        hr.side, hr.i = "red", i
        lay(hr)
        hr:SetScript("OnEnter", function(self)
            local id = self.slot and game and game.hand.red[self.slot]
            if not id or not (game.open or id == game.legend or (game.reveal and game.reveal[self.slot])) then return end
            self.hover = true; lay(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            cardTooltip(id)
            GameTooltip:Show()
        end)
        hr:SetScript("OnLeave", function(self) self.hover = nil; lay(self); GameTooltip:Hide() end)
        win.hand.red[i] = hr
    end

    local function btn(text, x, w, col, fn)
        local bt = CreateFrame("Button", nil, win, "BackdropTemplate")
        bt:SetSize(w, 30)
        bt:SetPoint("BOTTOM", x, 12)
        bt:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
        bt:SetBackdropColor(col[1] * 0.15, col[2] * 0.15, col[3] * 0.15, 0.95)
        bt:SetBackdropBorderColor(col[1], col[2], col[3], 1)
        local t = txt(bt, 14, col); t:SetPoint("CENTER"); t:SetText(text); bt.label = t
        bt:SetHighlightTexture(WHITE8)
        bt:GetHighlightTexture():SetVertexColor(col[1], col[2], col[3], 0.25)
        bt:SetScript("OnClick", fn)
        return bt
    end
    win.newBtn = btn("NEUES DUELL", -370, 132, GREEN, function() onNewButton() end)
    win.newBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if game and not game.over and game.ranked then
            local fr = flightRec()
            GameTooltip:AddLine("Aufgeben")
            GameTooltip:AddLine("Zählt als Niederlage. Neustarts in diesem Flug: "
                .. (fr and (restartsAllowed(fr) - fr.r) or 0) .. " übrig.", 1, 1, 1, true)
            GameTooltip:AddLine("1 Neustart pro Flug, ab 2 Minuten Flugzeit 2.", 0.7, 0.7, 0.7, true)
        elseif game and game.over then
            GameTooltip:AddLine("Nächster Gegner")
        else
            GameTooltip:AddLine("Neues Duell (Übung am Boden: beliebig oft)")
        end
        GameTooltip:Show()
    end)
    win.newBtn:SetScript("OnLeave", GameTooltip_Hide)
    win.rulesBtn = btn("REGELN", -222, 132, YELL, function() mod_toggleRules() end)
    win.collBtn = btn("SAMMLUNG", -74, 132, PINK, function() mod_toggleColl() end)
    win.talBtn = btn("TALENTE", 74, 132, GREEN, function() C5.toggleTalents() end)
    win.talBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Talente")
        GameTooltip:AddLine(("Stufe %d · freie Punkte: %d"):format(tz.level or 1, C5.pointsFree()), 1, 1, 1)
        GameTooltip:Show()
    end)
    win.talBtn:SetScript("OnLeave", GameTooltip_Hide)
    win.tutBtn = btn("ANLEITUNG", 222, 132, CYAN, function()
        if GreifzeitRaetsel.duellTutorial then GreifzeitRaetsel.duellTutorial()
        else
            -- neue Datei (DuellTutorial.lua) lädt WoW erst nach einem Neustart des Spiels
            print("|cffffd100Tavernenzauber:|r Die Anleitung ist noch nicht geladen – WoW einmal ganz beenden und neu starten (/reload reicht für neue Dateien nicht).")
        end
    end)
    win.pvpBtn = btn("HERAUSFORDERN", 370, 132, ORANGE, function()
        if showBossPick and showBossPick() then return end     -- eingeladene Bosse zuerst zur Auswahl
        if pvpChallenge then pvpChallenge() end
    end)
    win.pvpBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        local n = 0
        for _ in pairs(db.rareInvites or {}) do n = n + 1 end
        if n > 0 then
            GameTooltip:AddLine((n == 1 and "Einladung: 1 Boss wartet" or ("Einladungen: %d Bosse warten"):format(n))
                .. " – im Flug herausfordern", 1, 0.82, 0.3)
        end
        GameTooltip:AddLine("Duell gegen einen Spieler")
        GameTooltip:AddLine("Spieler ins Ziel nehmen und klicken (oder /tavernenzauber duell <Name>). "
            .. "Beide brauchen Greifzeit – Rätsel. Ihr spielt mit euren eigenen Sammlungen, ohne Beute.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    win.pvpBtn:SetScript("OnLeave", GameTooltip_Hide)

    -- Paket 5, Anstoß: wer fängt an?
    local st = CreateFrame("Frame", nil, win, "BackdropTemplate")
    st:SetSize(360, 120)
    st:SetPoint("CENTER", win.boardC, "CENTER")
    st:SetFrameLevel(win:GetFrameLevel() + 40)
    st:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
    st:SetBackdropColor(0.04, 0.03, 0.02, 0.96); st:SetBackdropBorderColor(GREEN[1], GREEN[2], GREEN[3], 1)
    st:EnableMouse(true)
    local sth = txt(st, 16, GREEN, "THICKOUTLINE"); sth:SetPoint("TOP", 0, -14); sth:SetText("ANSTOSS: WER FÄNGT AN?")
    local function stBtn(text, x, who)
        local b = CreateFrame("Button", nil, st, "BackdropTemplate")
        b:SetSize(150, 34); b:SetPoint("BOTTOM", x, 18)
        b:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
        local c = who == "blue" and BLUE or RED
        b:SetBackdropColor(c[1] * 0.15, c[2] * 0.15, c[3] * 0.15, 0.95); b:SetBackdropBorderColor(c[1], c[2], c[3], 1)
        local t = txt(b, 14, c); t:SetPoint("CENTER"); t:SetText(text)
        b:SetHighlightTexture(WHITE8); b:GetHighlightTexture():SetVertexColor(c[1], c[2], c[3], 0.25)
        b:SetScript("OnClick", function()
            st:Hide()
            local g = game
            if not g or g.over then return end
            g.chooseStart = nil
            g.first = who
            g.say = who == "blue" and "Du fängst an." or "Der Gegner fängt an."
            C5.beginPlay(g, 0.6)
        end)
    end
    stBtn("ICH", -82, "blue")
    stBtn("GEGNER", 82, "red")
    st:Hide()
    win.starter = st

    -- Beute: 1 aus 3 verdeckten Karten
    local rw = CreateFrame("Frame", nil, win, "BackdropTemplate")
    rw:SetPoint("TOPLEFT", win.cells[1], "TOPLEFT", -14, 14)
    rw:SetPoint("BOTTOMRIGHT", win.cells[9], "BOTTOMRIGHT", 14, -14)
    rw:SetFrameLevel(win:GetFrameLevel() + 20)
    rw:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
    rw:SetBackdropColor(0.04, 0.03, 0.02, 0.96)
    rw:SetBackdropBorderColor(YELL[1], YELL[2], YELL[3], 1)
    rw:EnableMouse(true)
    rw.head = txt(rw, 16, YELL, "THICKOUTLINE"); rw.head:SetPoint("TOP", 0, -14)
    rw.head:SetText("SIEG! WÄHLE EINE KARTE")
    rw.sub = txt(rw, 11, CYAN); rw.sub:SetPoint("TOP", rw.head, "BOTTOM", 0, -4)
    rw.cards = {}
    for i = 1, 3 do
        local f = cardFrame(rw, 120, true)
        f:SetPoint("CENTER", rw, "CENTER", (i - 2) * 136, 0)
        f:SetScript("OnClick", function() if rw.pick then rw.pick(i) end end)
        rw.cards[i] = f
    end
    rw.res = txt(rw, 12, { 1, 1, 1 }); rw.res:SetPoint("BOTTOM", 0, 18); rw.res:SetWidth(420)
    rw:Hide()
    win.reward = rw

    -- Auftritt eines Bosses / Einladungssiegel: Porträt fährt groß ein, goldener Schimmer
    local GOLD = { 1, 0.82, 0.3 }
    local ap = CreateFrame("Frame", nil, win)
    ap:SetAllPoints()
    ap:SetFrameLevel(win:GetFrameLevel() + 80)
    ap.bg = ap:CreateTexture(nil, "BACKGROUND"); ap.bg:SetAllPoints(); ap.bg:SetColorTexture(0, 0, 0, 0.7)
    local hd = CreateFrame("Frame", nil, ap)
    hd:SetSize(220, 220)
    ap.holder = hd
    ap.model = CreateFrame("PlayerModel", nil, hd)
    ap.model:SetPoint("CENTER", 0, 10); ap.model:SetSize(170, 170)
    ap.icon = hd:CreateTexture(nil, "ARTWORK")
    ap.icon:SetPoint("CENTER", hd, "TOP", 0, -220 * 0.41); ap.icon:SetSize(220 * 0.7, 220 * 0.7)
    if ap.icon.SetMask then pcall(ap.icon.SetMask, ap.icon, "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask") end
    ap.ring = hd:CreateTexture(nil, "OVERLAY"); ap.ring:SetAllPoints()
    ap.ring:SetTexture(MEDIA .. "Portraitrahmen"); ap.ring:SetVertexColor(GOLD[1], GOLD[2], GOLD[3])
    ap.seal = hd:CreateTexture(nil, "OVERLAY", nil, 2); ap.seal:SetSize(150, 150); ap.seal:SetPoint("CENTER", 0, 14)
    ap.seal:SetTexture(MEDIA .. "Siegel_Veteran")
    ap.shine = hd:CreateTexture(nil, "OVERLAY", nil, 3); ap.shine:SetSize(260, 260); ap.shine:SetPoint("CENTER", 0, 14)
    ap.shine:SetTexture(MEDIA .. "Holo_Funkeln"); ap.shine:SetBlendMode("ADD"); ap.shine:SetVertexColor(GOLD[1], GOLD[2], GOLD[3])
    ap.word = txt(ap, 26, GOLD, "THICKOUTLINE"); ap.word:SetPoint("TOP", hd, "BOTTOM", 0, -8)
    ap.sub = txt(ap, 15, { 1, 1, 1 }); ap.sub:SetPoint("TOP", ap.word, "BOTTOM", 0, -6); ap.sub:SetWidth(620)
    ap:EnableMouse(true)
    ap:SetScript("OnMouseDown", function() ap.t = math.max(ap.t or 0, 2.3) end)    -- Klick = schneller weg
    ap:SetScript("OnUpdate", function(self, el)
        self.t = (self.t or 0) + el
        local t = self.t
        local inn = math.min(1, t / 0.6)
        local ease = 1 - (1 - inn) ^ 3
        hd:SetScale(0.35 + 0.65 * ease)
        hd:ClearAllPoints()
        hd:SetPoint("CENTER", win.boardC, "CENTER", (1 - ease) * 420 / hd:GetScale(), 40 / hd:GetScale())
        local fr = math.floor(t * 18) % 16                        -- goldenes Funkeln (Flipbook 4×4)
        ap.shine:SetTexCoord((fr % 4) / 4, (fr % 4 + 1) / 4, math.floor(fr / 4) / 4, (math.floor(fr / 4) + 1) / 4)
        local a = t < 2.6 and 1 or math.max(0, 1 - (t - 2.6) / 0.5)
        self:SetAlpha(a)
        if t > 3.1 then self:Hide() end
    end)
    ap:Hide()
    win.appear = function(o)
        ap.t = 0
        ap:SetAlpha(1)
        local hasModel = false
        if o.npc and ap.model.SetCreature then
            ap.model:ClearModel(); ap.model:SetCreature(o.npc)
            if ap.model.SetPortraitZoom then ap.model:SetPortraitZoom(0.6) end
            hasModel = true
        end
        ap.model:SetShown(hasModel and not o.seal)
        ap.icon:SetTexture(I .. (o.icon or "INV_Misc_QuestionMark"))
        ap.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        ap.icon:SetShown(o.seal or not hasModel)
        ap.icon:SetDesaturated(o.seal and true or false)
        ap.seal:SetShown(o.seal and true or false)
        ap.word:SetText(o.title or "")
        ap.sub:SetText(o.sub or "")
        ap:Show()
        snd(o.seal and "UI_GARRISON_MISSION_COMPLETE_ENCOUNTER_CHANCE" or "UI_LEGENDARY_LOOT_TOAST")
        snd("RAID_WARNING")
    end

    -- Auswahl unter HERAUSFORDERN: eingeladene Bosse (Goldrahmen) + Spieler-Duell
    local bp = CreateFrame("Frame", nil, win, "BackdropTemplate")
    bp:SetSize(560, 420)
    bp:SetPoint("CENTER", win.boardC, "CENTER")
    bp:SetFrameLevel(win:GetFrameLevel() + 60)
    bp:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
    bp:SetBackdropColor(0.04, 0.03, 0.02, 0.97)
    bp:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1)
    bp:EnableMouse(true)
    bp.head = txt(bp, 18, GOLD, "THICKOUTLINE"); bp.head:SetPoint("TOP", 0, -12); bp.head:SetText("HERAUSFORDERN")
    bp.sub = txt(bp, 12, CYAN); bp.sub:SetPoint("TOP", bp.head, "BOTTOM", 0, -4)
    bp.rows = {}
    for i = 1, 4 do
        local r = CreateFrame("Button", nil, bp)
        r:SetSize(520, 64)
        r:SetPoint("TOP", 0, -52 - (i - 1) * 70)
        r.hl = r:CreateTexture(nil, "BACKGROUND"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 0.82, 0.3, 0.08)
        r:SetHighlightTexture(WHITE8); r:GetHighlightTexture():SetVertexColor(1, 0.82, 0.3, 0.15)
        r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(64 * 0.7, 64 * 0.7)
        r.icon:SetPoint("CENTER", r, "TOPLEFT", 36, -64 * 0.41)
        if r.icon.SetMask then pcall(r.icon.SetMask, r.icon, "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask") end
        r.ring = r:CreateTexture(nil, "OVERLAY"); r.ring:SetSize(64, 64); r.ring:SetPoint("LEFT", 4, 0)
        r.ring:SetTexture(MEDIA .. "Portraitrahmen"); r.ring:SetVertexColor(GOLD[1], GOLD[2], GOLD[3])
        r.name = txt(r, 15, GOLD, "THICKOUTLINE"); r.name:SetPoint("TOPLEFT", 80, -10)
        r.info = txt(r, 12, { 0.9, 0.86, 0.78 }); r.info:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -4)
        r.info:SetJustifyH("LEFT")
        bp.rows[i] = r
    end
    local function bpBtn(text, x, col, fn)
        local bt = CreateFrame("Button", nil, bp, "BackdropTemplate")
        bt:SetSize(220, 30); bt:SetPoint("BOTTOM", x, 14)
        bt:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
        bt:SetBackdropColor(col[1] * 0.15, col[2] * 0.15, col[3] * 0.15, 0.95)
        bt:SetBackdropBorderColor(col[1], col[2], col[3], 1)
        local t = txt(bt, 14, col); t:SetPoint("CENTER"); t:SetText(text)
        bt:SetHighlightTexture(WHITE8); bt:GetHighlightTexture():SetVertexColor(col[1], col[2], col[3], 0.25)
        bt:SetScript("OnClick", fn)
        return bt
    end
    bpBtn("SPIELER HERAUSFORDERN", -120, ORANGE, function() bp:Hide(); if pvpChallenge then pvpChallenge() end end)
    bpBtn("ZURÜCK", 120, YELL, function() bp:Hide() end)
    bp:Hide()
    win.bossPick = bp

    -- Größe je Feld: 3×3 900×640, 4×4 1150×780 (Felder bleiben 140). Mitte bleibt stehen.
    win.dim = 0                                   -- 0 = noch nicht gesetzt (erstes layout zentriert nicht neu)
    win.layout = function(n)
        local w, h = (n == 4) and W4 or W3, (n == 4) and H4 or H3
        if win.dim ~= n then
            local cx, cy = win:GetCenter()
            win:SetSize(w, h)
            if cx and win.dim ~= 0 then
                win:ClearAllPoints()
                win:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)
            end
            win.dim = n
        end
        local cut = (1 - (h - 6) / (w - 6)) / 2
        win.table_:SetTexCoord(0, 1, cut, 1 - cut)
        win.rule:SetWidth(w - 40); win.msg:SetWidth(w - 40)
        local span = n * S + (n - 1) * G
        local bx = (w - span) / 2
        win.boardC:ClearAllPoints()
        win.boardC:SetPoint("CENTER", win, "TOP", 0, BY - span / 2)
        for k = 1, 16 do
            local slot = win.cells[k]
            if k <= n * n then
                local r, c = math.floor((k - 1) / n), (k - 1) % n
                slot:ClearAllPoints()
                slot:SetPoint("TOPLEFT", bx + c * (S + G), BY - r * (S + G))
                slot:Show()
            else
                slot:Hide()
            end
        end
        rw:ClearAllPoints()
        rw:SetPoint("TOPLEFT", win.cells[1], "TOPLEFT", -14, 14)
        rw:SetPoint("BOTTOMRIGHT", win.cells[n * n], "BOTTOMRIGHT", 14, -14)
    end
    win.layout(3)
end

---------------------------------------------------------------------------
-- Sammlung: 6 Familien × 10, darunter die Legendären und die Sonderkarte
---------------------------------------------------------------------------
-- „Heute: 17 Siege · nächste Karte bei 20 · 5/8 Karten“
local function dayText()
    local w, n = tz.dayWins or 0, tz.dayNew or 0
    local nx = nextCardAt(w)
    if n >= DAY_CAP or not nx then
        return ("Heute: %d Siege · %d/%d Karten · ab jetzt nur Splitter"):format(w, n, DAY_CAP)
    end
    return ("Heute: %d Siege · nächste Karte bei %d · %d/%d Karten"):format(w, nx, n, DAY_CAP)
end

-- Paket 5: Deckbau in der Sammlung (Entwurf, gespeichert wird nur ein gültiges Deck)
local function inHand(id)
    local d = win and win.coll and win.coll.draft or tz.deck
    for i, v in ipairs(d) do if v == id then return i end end
end
function C5.draftReset()
    local d = {}
    for _, id in ipairs(C5.activeDeck()) do d[#d + 1] = id end
    win.coll.draft = d
    win.coll.dirty = nil
end

paintColl = function()
    local c = win.coll
    local normal, legend, nNormal = 0, 0, 0
    for id, card in ipairs(CARDS) do
        if card.rarity <= 4 then nNormal = nNormal + 1 end
        if tz.cards[id] then
            if card.rarity <= 4 then normal = normal + 1 elseif card.rarity == 5 then legend = legend + 1 end
        end
    end
    c.head:SetText(("SAMMLUNG  %d / %d  ·  LEGENDÄR %d / 8%s"):format(normal, nNormal, legend,
        tz.cards[CTHUN] and "  ·  |cffcc264dC'THUN|r" or ""))
    local wins = tz.wins or 0   -- Ben 04.12.: Siege seit Neustart der Sammlung
    local cap = math.min(4, 2 + math.floor(wins / 5))
    c.info:SetText(("|T" .. MEDIA .. "Sym_Splitter:14|t |cffffd100%d|r Splitter · Stufe %d · %s · Wirt spielt bis |cff%s%s|r")
        :format(tz.splinters, tz.level or 1, dayText(), RAR_HEX[cap], RAR_NAME[cap]))
    c.wild:SetText(db.tzWild and "WILDE REGELN: |cff7fff7fAN|r" or "WILDE REGELN: |cffaaaaaaAUS|r")
    for id, f in ipairs(c.cards) do
        local card = CARDS[id]
        local have = tz.cards[id]
        paint(f, id, nil, false, have and tz.holo[id])
        f.back:SetDesaturated(false); f.back:SetAlpha(1)
        if have then
            f.art:SetDesaturated(false)
            f.tint:SetVertexColor(0, 0, 0, 0)
            local h = inHand(id)
            if h then f:SetBackdropBorderColor(BLUE[1], BLUE[2], BLUE[3], 1) end
            if h and tz.fav == id and C5.talent("liebling") > 0 then f:SetBackdropBorderColor(1, 0.82, 0.3, 1) end
            f.sel:SetShown(h ~= nil)
            f.sel:SetColorTexture(BLUE[1], BLUE[2], BLUE[3], 0.25)
        elseif tz.seen and tz.seen[id] and card.rarity < 5 then
            -- angesehen: Karte sichtbar, aber blass (noch nicht deine)
            f.art:SetDesaturated(true)
            f.tint:SetVertexColor(0, 0, 0, 0.45)
            f.sel:Hide()
        else
            -- fehlt: Normale als Rückseite, Legendäre sichtbar, aber verschlossen
            if card.rarity < 5 then
                f.back:Show(); f.frame:Hide()
                for d = 1, 4 do f.n[d]:Hide() end
                f.fam:Hide(); f.elem:Hide(); f.chain:Hide()
                f.back:SetDesaturated(true); f.back:SetAlpha(0.55)
            else
                f.art:SetDesaturated(true)
                f.tint:SetVertexColor(0, 0, 0, 0.4)
                f.lock:Show()
            end
            f.sel:Hide()
        end
    end
    local ok, err, cnt = C5.deckCheck(c.draft)
    local line = ("DECK  %d/%d  ·  Legendär %d/%d  ·  Uralt %d/%d"):format(cnt.n, cnt.need, cnt.leg, C5.DECK_LEG, cnt.old, C5.DECK_OLD)
    if c.dirty then
        line = line .. (ok and "   |cff7fff7f– SPEICHERN nicht vergessen|r" or ("   |cffff6060– " .. err .. "|r"))
    elseif c.note then
        line = line .. "   " .. c.note
    end
    c.hand:SetText(line)
    c.save.label:SetTextColor(ok and 0.3 or 0.6, ok and 1 or 0.6, ok and 0.4 or 0.6)
end

-- Gästebuch: alle Bosse als Porträts. Unbekannt = Schatten · eingeladen = Siegel · besiegt = farbig
local function paintGuest()
    local gb = win.coll.guest
    local won = 0
    for i, b in ipairs(BOSSES) do
        local p = gb.cells[i]
        local st = db.tzBoss[b.key] or {}
        local invited = db.rareInvites[b.key] ~= nil
        p.icon:SetTexture(I .. b.icon); p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        if st.won then
            won = won + 1
            p.icon:SetDesaturated(false); p.icon:SetVertexColor(1, 1, 1)
            p.ring:SetVertexColor(1, 0.82, 0.3)
            p.name:SetText(b.name); p.name:SetTextColor(1, 0.82, 0.3)
            p.state:SetText(("besiegt ×%d"):format(st.won))
        elseif st.seen or invited then
            p.icon:SetDesaturated(true); p.icon:SetVertexColor(0.6, 0.6, 0.6)
            p.ring:SetVertexColor(0.7, 0.6, 0.4)
            p.name:SetText(b.name); p.name:SetTextColor(0.85, 0.8, 0.7)
            p.state:SetText(invited and "eingeladen" or "Einladung abgelaufen")
        else
            p.icon:SetDesaturated(true); p.icon:SetVertexColor(0.08, 0.08, 0.08)
            p.ring:SetVertexColor(0.35, 0.35, 0.35)
            p.name:SetText("???"); p.name:SetTextColor(0.5, 0.5, 0.5)
            p.state:SetText(b.inst)
        end
        p.seal:SetShown(invited and not st.won)
    end
    gb.head:SetText(("GÄSTEBUCH  %d / %d besiegt"):format(won, #BOSSES))
end

local function buildColl()
    local c = CreateFrame("Frame", nil, win, "BackdropTemplate")
    c:SetPoint("TOPLEFT", 3, -3); c:SetPoint("BOTTOMRIGHT", -3, 44)
    c:SetFrameLevel(win:GetFrameLevel() + 110)
    c:SetBackdrop({ bgFile = WHITE8 })
    c:SetBackdropColor(0.05, 0.03, 0.02, 0.98)
    c:EnableMouse(true)
    c.head = txt(c, 18, PINK, "THICKOUTLINE"); c.head:SetPoint("TOP", 0, -10)
    c.info = txt(c, 13, CYAN); c.info:SetPoint("TOP", c.head, "BOTTOM", 0, -4)
    -- je Familie eine Reihe (nach Seltenheit), unten die Legendären und C'Thun
    local S, G = 54, 6
    local x0 = 200
    local y0 = -56
    local pos = {}
    for r, fam in ipairs(FAMILIES) do
        local lab = txt(c, 13, { 0.9, 0.85, 0.7 }, "OUTLINE")
        lab:SetPoint("RIGHT", c, "TOPLEFT", x0 - 8, y0 - (r - 1) * (S + G) - S / 2)
        lab:SetText(fam.name)
        local ids = {}
        for id, card in ipairs(CARDS) do
            if card.family == fam.key and card.rarity <= 4 then ids[#ids + 1] = id end
        end
        table.sort(ids, function(a, b)
            local ra, rb = CARDS[a].rarity, CARDS[b].rarity
            if ra ~= rb then return ra < rb end
            return a < b
        end)
        for col, id in ipairs(ids) do pos[id] = { r - 1, col - 1 } end
    end
    local LR = #FAMILIES
    local lab = txt(c, 13, RAR_COL[5], "OUTLINE")
    lab:SetPoint("RIGHT", c, "TOPLEFT", x0 - 8, y0 - LR * (S + G) - S / 2)
    lab:SetText("Legendär")
    local col = 0
    for id, card in ipairs(CARDS) do
        if card.rarity == 5 then pos[id] = { LR, col }; col = col + 1 end
    end
    pos[CTHUN] = { LR, col + 1 }
    c.cards = {}
    for id = 1, #CARDS do
        local r, cx = pos[id][1], pos[id][2]
        local f = cardFrame(c, S)
        f:SetPoint("TOPLEFT", x0 + cx * (S + G), y0 - r * (S + G))
        f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        f:SetScript("OnClick", function(_, b)
            c.note = nil
            if b == "RightButton" then
                -- Rechtsklick: Entwurf zurück auf das gespeicherte Deck
                C5.draftReset()
            elseif not tz.cards[id] then
                C5.lookAt(id)
            elseif IsShiftKeyDown() then
                if tz.holo[id] then
                    c.note = "|cffaaaaaaschon Holo|r"
                elseif tz.splinters >= SPL.holo then
                    tz.splinters = tz.splinters - SPL.holo
                    tz.holo[id] = true
                    snd("IG_QUEST_LIST_COMPLETE")
                else
                    c.note = ("|cffff6060Holo kostet %d Splitter.|r"):format(SPL.holo)
                end
            elseif IsAltKeyDown() then
                if C5.talent("liebling") == 0 then
                    c.note = "|cffaaaaaaLieblingskarte: Talent im Hand-Ast nötig.|r"
                elseif not inHand(id) then
                    c.note = "|cffff6060Lieblingskarte muss im Deck sein.|r"
                else
                    tz.fav = (tz.fav ~= id) and id or nil
                    snd("IG_MAINMENU_OPTION_CHECKBOX_ON")
                end
            else
                local h = inHand(id)
                if h then table.remove(c.draft, h)
                else c.draft[#c.draft + 1] = id end
                c.dirty = true
                snd("IG_MAINMENU_OPTION_CHECKBOX_ON")
            end
            paintColl()
        end)
        f:SetScript("OnEnter", function(self)
            local card = CARDS[id]
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if tz.cards[id] then
                cardTooltip(id)
                GameTooltip:AddLine("Klick: ins Deck / heraus · Rechtsklick: Änderungen verwerfen", 0.5, 1, 0.5, true)
                if not tz.holo[id] then
                    GameTooltip:AddLine(("Umschalt-Klick: zur Holo-Karte aufwerten (%d Splitter, du hast %d)")
                        :format(SPL.holo, tz.splinters), 1, 0.82, 0.3, true)
                end
                if C5.talent("liebling") > 0 then
                    GameTooltip:AddLine(tz.fav == id and "Lieblingskarte (immer in der Starthand) – Alt-Klick: aufheben"
                        or "Alt-Klick: Lieblingskarte (immer in der Starthand)", 1, 0.82, 0.3, true)
                end
            elseif id == CTHUN then
                cardTooltip(id)
                local have = 0
                for _, q in ipairs(QIRAJI) do if tz.cards[q] then have = have + 1 end end
                GameTooltip:AddLine(("Besitze alle 9 Ahn'Qiraj-Karten (%d / 9) – dann beginnt das Flüstern …"):format(have),
                    1, 0.3, 0.35, true)
            elseif card.rarity == 5 then
                cardTooltip(id)
                GameTooltip:AddLine("Nicht käuflich. Nur mit Glück: Wirt im Flug (3 %), seltener Boss (6 %), "
                    .. "kleiner Booster (0,1 % je Karte), großer Booster (99 %).", 1, 0.82, 0.3, true)
            elseif tz.seen and tz.seen[id] then
                cardTooltip(id)
                GameTooltip:AddLine("Angesehen – noch nicht deine. Schlag im Flug einen Wirt dieser Familie oder öffne Booster.", 1, 1, 1, true)
            else
                GameTooltip:AddLine(("Noch nicht gesammelt (%s, %s)"):format(RAR_NAME[card.rarity], FAM_NAME[card.family]))
                local free = C5.talent("neugier") > 0 and not tz.dayLook
                GameTooltip:AddLine(free and "Klick: ansehen (heute gratis – Neugier)"
                    or ("Klick: ansehen für %d Splitter (du hast %d)"):format(SPL.look[card.rarity], tz.splinters), 1, 0.82, 0.3, true)
            end
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", GameTooltip_Hide)
        c.cards[id] = f
    end
    c.hand = txt(c, 13, YELL); c.hand:SetPoint("BOTTOM", 0, 28)
    c.how = txt(c, 12, { 0.85, 0.8, 0.7 }, "")
    c.how:SetPoint("BOTTOM", 0, 8)
    c.how:SetText("Neue Karten: im Flug gewinnen (Kartenwahl bei Sieg 1, 2, 3, 10 … 50, höchstens 8 am Tag) oder beim HÄNDLER. "
        .. "Pro Spiel werden 7 Karten aus dem Deck gezogen.")
    -- Deck speichern (ungültig: Hinweis statt grauem Knopf)
    local save = CreateFrame("Button", nil, c, "BackdropTemplate")
    save:SetSize(110, 22); save:SetPoint("BOTTOMRIGHT", -12, 24)
    save:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
    save:SetBackdropColor(0.05, 0.15, 0.06, 0.95); save:SetBackdropBorderColor(0.3, 1, 0.4, 1)
    save.label = txt(save, 12, GREEN); save.label:SetPoint("CENTER"); save.label:SetText("SPEICHERN")
    save:SetHighlightTexture(WHITE8); save:GetHighlightTexture():SetVertexColor(0.3, 1, 0.4, 0.25)
    save:SetScript("OnClick", function()
        local ok, err = C5.deckCheck(c.draft)
        if ok then
            tz.deck = {}
            for i, id in ipairs(c.draft) do tz.deck[i] = id end
            c.dirty = nil
            c.note = "|cff7fff7fDeck gespeichert.|r"
            snd("IG_QUEST_LIST_COMPLETE")
        else
            c.note = "|cffff6060" .. err .. "|r"
            snd("IG_QUEST_FAILED")
        end
        paintColl()
    end)
    c.save = save
    c.how:SetWidth(W3 - 40)

    -- oben rechts: Wilde Regeln (Einstellung) und Gästebuch
    local function topBtn(pt, x, w, col, fn)
        local bt = CreateFrame("Button", nil, c, "BackdropTemplate")
        bt:SetSize(w, 22); bt:SetPoint(pt, x, -6)
        bt:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
        bt:SetBackdropColor(col[1] * 0.15, col[2] * 0.15, col[3] * 0.15, 0.95)
        bt:SetBackdropBorderColor(col[1], col[2], col[3], 1)
        bt.label = txt(bt, 12, col); bt.label:SetPoint("CENTER")
        bt:SetHighlightTexture(WHITE8); bt:GetHighlightTexture():SetVertexColor(col[1], col[2], col[3], 0.25)
        bt:SetScript("OnClick", fn)
        return bt
    end
    local wb = topBtn("TOPRIGHT", -10, 170, YELL, function()
        db.tzWild = not db.tzWild or nil
        snd("IG_MAINMENU_OPTION_CHECKBOX_ON")
        paintColl()
    end)
    c.wild = wb.label
    local hb = topBtn("TOPRIGHT", -190, 120, GREEN, function() C5.toggleShop() end)
    hb.label:SetText("HÄNDLER")
    wb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Wilde Regeln")
        GameTooltip:AddLine("Normale Wirte spielen mit den Grundregeln. Mit Wilden Regeln würfelt jedes Spiel 1–2 Regeln "
            .. "(Gleich, Kette, Verdeckt, Sturz) – Ansage beim Start. Bonus: +20 Splitter pro Sieg.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    wb:SetScript("OnLeave", GameTooltip_Hide)

    -- Gästebuch (eigener Reiter über der Sammlung)
    local gb = CreateFrame("Frame", nil, c)
    gb:SetAllPoints()
    gb:SetFrameLevel(c:GetFrameLevel() + 20)
    gb.bg = gb:CreateTexture(nil, "BACKGROUND"); gb.bg:SetAllPoints(); gb.bg:SetColorTexture(0.05, 0.03, 0.02, 1)
    gb:EnableMouse(true)
    gb.head = txt(gb, 18, { 1, 0.82, 0.3 }, "THICKOUTLINE"); gb.head:SetPoint("TOP", 0, -10)
    local how = txt(gb, 12, CYAN); how:SetPoint("TOP", gb.head, "BOTTOM", 0, -4)
    how:SetText("Spiel in einer Instanz öffnen = Einladung des Bosses. Im nächsten Flug über HERAUSFORDERN.")
    gb.cells = {}
    local PS, COLS = 84, 7
    for i, b in ipairs(BOSSES) do
        local r, col2 = math.floor((i - 1) / COLS), (i - 1) % COLS
        local p = CreateFrame("Frame", nil, gb)
        p:SetSize(PS, PS)
        p:SetPoint("TOP", gb, "TOP", (col2 - (COLS - 1) / 2) * 120, -78 - r * 190)
        p.icon = p:CreateTexture(nil, "ARTWORK"); p.icon:SetSize(PS * 0.7, PS * 0.7)
        p.icon:SetPoint("CENTER", p, "TOP", 0, -PS * 0.41)
        if p.icon.SetMask then pcall(p.icon.SetMask, p.icon, "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask") end
        p.ring = p:CreateTexture(nil, "OVERLAY"); p.ring:SetAllPoints(); p.ring:SetTexture(MEDIA .. "Portraitrahmen")
        p.seal = p:CreateTexture(nil, "OVERLAY", nil, 2); p.seal:SetSize(40, 40); p.seal:SetPoint("BOTTOMRIGHT", 8, -4)
        p.seal:SetTexture(MEDIA .. "Siegel_Veteran")
        p.name = txt(p, 11, { 1, 1, 1 }); p.name:SetPoint("TOP", p, "BOTTOM", 0, -4); p.name:SetWidth(116)
        p.state = txt(p, 10, { 0.75, 0.75, 0.75 }, ""); p.state:SetPoint("TOP", p.name, "BOTTOM", 0, -2); p.state:SetWidth(116)
        p:EnableMouse(true)
        p:SetScript("OnEnter", function(self)
            local st = db.tzBoss[b.key] or {}
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if st.won or st.seen or db.rareInvites[b.key] then
                GameTooltip:AddLine(b.name, 1, 0.82, 0.3)
                local g0 = {}
                g0.ruleList = b.rules
                GameTooltip:AddLine(("%s · %s · Feld %d×%d · %s"):format(b.inst, rulesName(g0), b.dim, b.dim, b.theme), 1, 1, 1, true)
                if st.won or st.lost then
                    GameTooltip:AddLine(("Siege %d · Niederlagen %d"):format(st.won or 0, st.lost or 0), 0.7, 0.9, 0.7)
                end
                if db.rareInvites[b.key] then
                    local left = math.max(0, C5.inviteDays() * 86400 - (time() - db.rareInvites[b.key]))
                    GameTooltip:AddLine(("Einladung gilt noch %d Tag(e)."):format(math.ceil(left / 86400)), 0.5, 1, 0.5)
                end
            else
                GameTooltip:AddLine("Unbekannter Gast", 0.7, 0.7, 0.7)
                GameTooltip:AddLine(("Öffne Tavernenzauber in: %s"):format(b.inst), 1, 1, 1, true)
            end
            GameTooltip:Show()
        end)
        p:SetScript("OnLeave", GameTooltip_Hide)
        gb.cells[i] = p
    end
    gb:Hide()
    c.guest = gb
    local gbtn = topBtn("TOPLEFT", 10, 130, { 1, 0.82, 0.3 }, function()
        gb:SetShown(not gb:IsShown())
        if gb:IsShown() then paintGuest() end
        c.guestLabel:SetText(gb:IsShown() and "KARTEN" or "GÄSTEBUCH")
    end)
    gbtn:SetFrameLevel(gb:GetFrameLevel() + 5)
    wb:SetFrameLevel(gb:GetFrameLevel() + 5)
    hb:SetFrameLevel(gb:GetFrameLevel() + 5)
    c.guestLabel = gbtn.label
    c.guestLabel:SetText("GÄSTEBUCH")
    c:Hide()
    win.coll = c
end

---------------------------------------------------------------------------
-- Paket 5: Händler (Booster, Karte ansehen) – alles als C5.* (Lua: Grenze für lokale Namen)
---------------------------------------------------------------------------
-- Preis nach „Feilschen“ (−5 % je Rang)
function C5.price(base) return math.floor(base * (1 - 0.05 * C5.talent("feilschen")) + 0.5) end

-- zufällige Karte einer Seltenheit (nie C'Thun)
function C5.randomOf(rar)
    local list = {}
    for id, c in ipairs(CARDS) do if c.rarity == rar and id ~= CTHUN then list[#list + 1] = id end end
    return list[rnd(#list)]
end
function C5.rollSmall()
    local x, acc = math.random(), 0
    for r, p in ipairs(C5.SMALL_ODDS) do
        acc = acc + p
        if x < acc then return r end
    end
    return 5
end
-- Inhalt eines Boosters: Liste { id, holo }
function C5.boosterContent(kind)
    local out = {}
    if kind == "big" then
        if math.random() < 0.99 then out[1] = { id = LEGEND_RANDOM[rnd(#LEGEND_RANDOM)] }
        else out[1] = { id = C5.randomOf(4), holo = true } end
        for i = 2, 5 do
            local x = math.random()
            out[i] = { id = C5.randomOf(x < 0.75 and 3 or 4) }
        end
    else
        for i = 1, (kind == "mini") and 1 or 3 do out[i] = { id = C5.randomOf(C5.rollSmall()) } end
    end
    return out
end

-- fehlende Karte ansehen (Neugier: 1 am Tag gratis)
function C5.lookAt(id)
    local c = win.coll
    local card = CARDS[id]
    tz.seen = tz.seen or {}
    if card.rarity >= 5 or tz.seen[id] then return end
    local free = C5.talent("neugier") > 0 and not tz.dayLook
    local cost = free and 0 or SPL.look[card.rarity]
    if tz.splinters < cost then
        c.note = ("|cffff6060Ansehen kostet %d Splitter.|r"):format(cost)
        snd("IG_QUEST_FAILED")
        return
    end
    tz.splinters = tz.splinters - cost
    if free then tz.dayLook = true end
    tz.seen[id] = true
    c.note = free and "|cff7fff7fNeugier: heute gratis angesehen.|r" or ("|cffffd100−%d Splitter|r"):format(cost)
    snd("IG_SPELLBOOK_OPEN")
end

-- Booster kaufen und öffnen (Karten drehen sich nacheinander um)
function C5.openBooster(kind)
    local sh = win.shop
    local cost = (kind == "small" and C5.price(SPL.small)) or (kind == "big" and C5.price(SPL.big)) or 0
    if kind == "mini" then
        if C5.talent("stamm") == 0 or tz.dayMini then return end
        tz.dayMini = true
    elseif tz.splinters < cost then
        sh.msg:SetText(("|cffff6060Dafür fehlen dir %d Splitter.|r"):format(cost - tz.splinters))
        snd("IG_QUEST_FAILED")
        return
    else
        tz.splinters = tz.splinters - cost
    end
    local content = C5.boosterContent(kind)
    local op = sh.open
    for i, f in ipairs(op.cards) do
        local e = content[i]
        f:ClearAllPoints()
        f:SetPoint("CENTER", op, "CENTER", (i - (#content + 1) / 2) * 134, 10)
        if e then paint(f, e.id, "red", true); f:Show() else f:Hide() end
        op.lab[i]:SetText("")
    end
    op.head:SetText(kind == "big" and "GROSSER BOOSTER" or (kind == "mini" and "STAMMKUNDEN-BOOSTER" or "KLEINER BOOSTER"))
    op.sum:SetText("")
    op:Show()
    snd("UI_LEGENDARY_LOOT_TOAST")
    local total, news = 0, 0
    for i, e in ipairs(content) do
        C_Timer.After(0.6 + i * 0.55, function()
            if not op:IsShown() then return end
            local res, v = C5.grant(e.id, e.holo)
            local f = op.cards[i]
            paint(f, e.id, nil, false, tz.holo[e.id] or e.holo)
            local r = CARDS[e.id].rarity
            if res == "new" then
                news = news + 1
                op.lab[i]:SetText(("|cff%sNEU!|r"):format(RAR_HEX[r]))
                snd(r >= 5 and "UI_LEGENDARY_LOOT_TOAST" or "IG_QUEST_LIST_COMPLETE")
                if r >= 5 then flash("LEGENDÄR!", ORANGE) end
            elseif res == "holo" then
                op.lab[i]:SetText("|cffffd100jetzt HOLO!|r")
                snd("IG_QUEST_LIST_COMPLETE")
            else
                total = total + v
                op.lab[i]:SetText(("|cffffd100+%d Splitter|r"):format(v))
                snd("LOOT_WINDOW_COIN_SOUND")
                f.dupAg:Stop(); f.dupAg:Play()
            end
            if i == #content then
                TZ()                  -- C'Thun-Prüfung
                op.sum:SetText(("%d neu · Doppelte: +%d Splitter · du hast jetzt %d"):format(news, total, tz.splinters))
                C5.paintShop()
            end
        end)
    end
    C5.paintShop()
end

function C5.paintShop()
    local sh = win.shop
    if not sh then return end
    sh.info:SetText(("|T" .. MEDIA .. "Sym_Splitter:14|t |cffffd100%d|r Splitter"):format(tz.splinters))
    local f = C5.talent("feilschen")
    sh.small.price:SetText(("%d Splitter%s"):format(C5.price(SPL.small), f > 0 and (" (−%d %%)"):format(5 * f) or ""))
    sh.big.price:SetText(("%d Splitter%s"):format(C5.price(SPL.big), f > 0 and (" (−%d %%)"):format(5 * f) or ""))
    local st = C5.talent("stamm") > 0
    sh.mini:SetShown(st)
    sh.mini.price:SetText(tz.dayMini and "heute schon geholt" or "gratis (1× am Tag)")
end

function C5.buildShop()
    local sh = CreateFrame("Frame", nil, win, "BackdropTemplate")
    sh:SetPoint("TOPLEFT", 3, -3); sh:SetPoint("BOTTOMRIGHT", -3, 44)
    sh:SetFrameLevel(win:GetFrameLevel() + 140)
    sh:SetBackdrop({ bgFile = WHITE8 })
    sh:SetBackdropColor(0.05, 0.03, 0.02, 0.98)
    sh:EnableMouse(true)
    local head = txt(sh, 20, GREEN, "THICKOUTLINE"); head:SetPoint("TOP", 0, -10); head:SetText("HÄNDLER")
    sh.info = txt(sh, 14, CYAN); sh.info:SetPoint("TOP", head, "BOTTOM", 0, -4)
    sh.msg = txt(sh, 13, { 1, 1, 1 }); sh.msg:SetPoint("BOTTOM", 0, 14)
    local function offer(x, title, lines, col, kind)
        local o = CreateFrame("Button", nil, sh, "BackdropTemplate")
        o:SetSize(250, 300); o:SetPoint("TOP", x, -70)
        o:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
        o:SetBackdropColor(col[1] * 0.12, col[2] * 0.12, col[3] * 0.12, 0.95)
        o:SetBackdropBorderColor(col[1], col[2], col[3], 1)
        o:SetHighlightTexture(WHITE8); o:GetHighlightTexture():SetVertexColor(col[1], col[2], col[3], 0.15)
        local pack = o:CreateTexture(nil, "ARTWORK"); pack:SetSize(110, 110); pack:SetPoint("TOP", 0, -16)
        pack:SetTexture(MEDIA .. "Rueckseite")
        if kind == "big" then pack:SetVertexColor(1, 0.75, 0.35) elseif kind == "mini" then pack:SetVertexColor(0.6, 0.9, 1) end
        local t = txt(o, 17, col, "THICKOUTLINE"); t:SetPoint("TOP", pack, "BOTTOM", 0, -10); t:SetText(title)
        local d = txt(o, 12, { 0.9, 0.86, 0.78 }, ""); d:SetPoint("TOP", t, "BOTTOM", 0, -8); d:SetWidth(226)
        d:SetText(lines)
        o.price = txt(o, 15, YELL, "THICKOUTLINE"); o.price:SetPoint("BOTTOM", 0, 14)
        o:SetScript("OnClick", function() sh.msg:SetText(""); C5.openBooster(kind) end)
        return o
    end
    sh.small = offer(-280, "KLEINER BOOSTER", "3 Karten. Je Karte: grau 55 % · grün 30 % · blau 11 % · lila 3,9 % · legendär 0,1 %.\nDoppelte werden sofort zu Splittern.", CYAN, "small")
    sh.big = offer(0, "GROSSER BOOSTER", "1 Legendäre (99 %, sonst lila Holo) + 4 Karten ab blau.\nDoppelte werden sofort zu Splittern.", ORANGE, "big")
    sh.mini = offer(280, "STAMMKUNDE", "1 Karte, Wahrscheinlichkeiten wie beim kleinen Booster. Einmal am Tag gratis.", GREEN, "mini")
    local how = txt(sh, 12, { 0.85, 0.8, 0.7 }, ""); how:SetPoint("BOTTOM", 0, 40); how:SetWidth(820)
    how:SetText(("Fehlende Karten ansehen: in der Sammlung anklicken (grau %d · grün %d · blau %d · lila %d). "
        .. "Holo-Aufwertung: Umschalt-Klick (%d). Umskillen bei den Talenten (%d)."):format(SPL.look[1], SPL.look[2],
        SPL.look[3], SPL.look[4], SPL.holo, SPL.respec))
    -- Öffnen: Karten drehen sich um
    local op = CreateFrame("Frame", nil, sh, "BackdropTemplate")
    op:SetAllPoints()
    op:SetFrameLevel(sh:GetFrameLevel() + 20)
    op:SetBackdrop({ bgFile = WHITE8 }); op:SetBackdropColor(0.02, 0.01, 0.01, 0.97)
    op:EnableMouse(true)
    op.head = txt(op, 22, ORANGE, "THICKOUTLINE"); op.head:SetPoint("TOP", 0, -40)
    op.sum = txt(op, 14, YELL); op.sum:SetPoint("BOTTOM", 0, 70)
    op.cards, op.lab = {}, {}
    for i = 1, 5 do
        local f = cardFrame(op, 124, true)
        f:EnableMouse(false)
        -- Doppelte: kurzer Hüpfer
        f.dupAg = f:CreateAnimationGroup()
        local up = f.dupAg:CreateAnimation("Translation"); up:SetOffset(0, 16); up:SetDuration(0.15)
        local dn = f.dupAg:CreateAnimation("Translation"); dn:SetOffset(0, -16); dn:SetDuration(0.2); dn:SetOrder(2)
        op.cards[i] = f
        local l = txt(op, 14, { 1, 1, 1 }, "THICKOUTLINE"); l:SetPoint("TOP", f, "BOTTOM", 0, -6)
        op.lab[i] = l
    end
    local ok = CreateFrame("Button", nil, op, "BackdropTemplate")
    ok:SetSize(160, 30); ok:SetPoint("BOTTOM", 0, 24)
    ok:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
    ok:SetBackdropColor(0.05, 0.15, 0.06, 0.95); ok:SetBackdropBorderColor(0.3, 1, 0.4, 1)
    local okt = txt(ok, 14, GREEN); okt:SetPoint("CENTER"); okt:SetText("WEITER")
    ok:SetScript("OnClick", function() op:Hide(); C5.paintShop() end)
    op:Hide()
    sh.open = op
    sh:Hide()
    win.shop = sh
end

function C5.toggleShop()
    if not win.shop then C5.buildShop() end
    local show = not win.shop:IsShown()
    if show then C5.closeOverlays("shop") end
    win.shop:SetShown(show)
    if show then win.shop.msg:SetText(""); win.shop.open:Hide(); C5.paintShop() end
end

---------------------------------------------------------------------------
-- Paket 5: Talente (drei Äste, Linien, gesperrte Knoten grau, Tooltip je Rang)
---------------------------------------------------------------------------
function C5.branchPoints(br)
    local n = 0
    for _, nd in ipairs(br.nodes) do n = n + (tz.talents[nd.key] or 0) end
    return n
end
-- Abschluss braucht TALENT_CAP_NEED Punkte im Ast (bzw. alle anderen Ränge, wenn der Ast weniger hat)
function C5.capNeed(br)
    local others = 0
    for _, nd in ipairs(br.nodes) do if not nd.cap then others = others + nd.max end end
    return math.min(C5.TALENT_CAP_NEED, others)
end
function C5.canLearn(nd, br)
    local r = tz.talents[nd.key] or 0
    if r >= nd.max then return false, "voll" end
    if C5.pointsFree() <= 0 then return false, "Kein freier Punkt – nächste Stufe abwarten." end
    if nd.cap and C5.branchPoints(br) < C5.capNeed(br) then
        return false, ("Erst %d Punkte in %s."):format(C5.capNeed(br), br.name)
    end
    return true
end

function C5.paintTalents()
    local tw = win.talents
    if not tw then return end
    local need = (tz.level or 1) < C5.LEVEL_MAX and C5.xpNeed(tz.level) or nil
    tw.info:SetText(("Stufe |cffffffff%d|r%s  ·  freie Punkte |cff7fff7f%d|r  ·  vergeben %d"):format(tz.level or 1,
        need and (" (%d / %d XP)"):format(tz.xp or 0, need) or " (höchste Stufe)", C5.pointsFree(), C5.pointsSpent()))
    tw.bar:SetWidth(math.max(1, 600 * (need and math.min(1, (tz.xp or 0) / need) or 1)))
    for _, br in ipairs(C5.TALENTS) do
        local col = tw.cols[br.key]
        col.head:SetText(("%s  (%d)"):format(br.name:upper(), C5.branchPoints(br)))
        for _, nd in ipairs(br.nodes) do
            local b = col.nodes[nd.key]
            local r = tz.talents[nd.key] or 0
            local ok = C5.canLearn(nd, br)
            local locked = nd.cap and C5.branchPoints(br) < C5.capNeed(br)
            b.icon:SetDesaturated(r == 0 and not ok)
            b.icon:SetVertexColor(locked and 0.45 or 1, locked and 0.45 or 1, locked and 0.45 or 1)
            b.rank:SetText(("%d/%d"):format(r, nd.max))
            b.rank:SetTextColor(r >= nd.max and 1 or (r > 0 and 0.5 or 0.7), r >= nd.max and 0.82 or (r > 0 and 1 or 0.7), r >= nd.max and 0.3 or (r > 0 and 0.5 or 0.7))
            local c = (r > 0) and br.col or { 0.35, 0.35, 0.35 }
            b:SetBackdropBorderColor(c[1], c[2], c[3], 1)
            if b.line then b.line:SetColorTexture(c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, r > 0 and 0.9 or 0.35) end
        end
    end
    tw.respec.label:SetText(("UMSKILLEN (%d)"):format(SPL.respec))
end

function C5.buildTalents()
    local tw = CreateFrame("Frame", nil, win, "BackdropTemplate")
    tw:SetPoint("TOPLEFT", 3, -3); tw:SetPoint("BOTTOMRIGHT", -3, 44)
    tw:SetFrameLevel(win:GetFrameLevel() + 130)
    tw:SetBackdrop({ bgFile = WHITE8 })
    tw:SetBackdropColor(0.05, 0.03, 0.02, 0.98)
    tw:EnableMouse(true)
    local head = txt(tw, 20, GREEN, "THICKOUTLINE"); head:SetPoint("TOP", 0, -10); head:SetText("TALENTE")
    tw.info = txt(tw, 14, CYAN); tw.info:SetPoint("TOP", head, "BOTTOM", 0, -4)
    local barBg = tw:CreateTexture(nil, "ARTWORK"); barBg:SetSize(600, 8); barBg:SetPoint("TOP", tw.info, "BOTTOM", 0, -6)
    barBg:SetColorTexture(0.15, 0.12, 0.1, 1)
    tw.bar = tw:CreateTexture(nil, "ARTWORK", nil, 1); tw.bar:SetHeight(8); tw.bar:SetPoint("LEFT", barBg, "LEFT")
    tw.bar:SetColorTexture(0.3, 1, 0.4, 0.9)
    tw.cols = {}
    for ci, br in ipairs(C5.TALENTS) do
        local col = { nodes = {} }
        local x = (ci - 2) * 270
        col.head = txt(tw, 16, br.col, "THICKOUTLINE"); col.head:SetPoint("TOP", x, -84)
        local prev
        for ni, nd in ipairs(br.nodes) do
            local y = -116 - (ni - 1) * 96
            local b = CreateFrame("Button", nil, tw, "BackdropTemplate")
            b:SetSize(54, 54); b:SetPoint("TOP", x, y)
            b:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 3 })
            b:SetBackdropColor(0, 0, 0, 1)
            b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 3, -3); b.icon:SetPoint("BOTTOMRIGHT", -3, 3)
            b.icon:SetTexture(I .. nd.icon); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            b.rank = txt(b, 12, { 1, 1, 1 }, "THICKOUTLINE"); b.rank:SetPoint("BOTTOMRIGHT", 6, -6)
            b.name = txt(tw, 12, { 0.9, 0.86, 0.78 }); b.name:SetPoint("TOP", b, "BOTTOM", 0, -4); b.name:SetText(nd.name)
            if nd.cap then b.name:SetText("|cffffd100" .. nd.name .. "|r") end
            if prev then
                b.line = tw:CreateTexture(nil, "BACKGROUND", nil, 2)
                b.line:SetWidth(4)
                b.line:SetPoint("TOP", prev, "BOTTOM", 0, -18)
                b.line:SetPoint("BOTTOM", b, "TOP", 0, 2)
            end
            -- Punkt setzen: kurz aufleuchten
            b.glow = b:CreateTexture(nil, "OVERLAY"); b.glow:SetAllPoints(); b.glow:SetColorTexture(1, 1, 1, 0.6)
            b.glow:SetBlendMode("ADD"); b.glow:SetAlpha(0)
            b.ag = b.glow:CreateAnimationGroup()
            local g1 = b.ag:CreateAnimation("Alpha"); g1:SetFromAlpha(0.9); g1:SetToAlpha(0); g1:SetDuration(0.5)
            b:SetScript("OnClick", function(self)
                local ok, why = C5.canLearn(nd, br)
                if not ok then
                    tw.msg:SetText("|cffff6060" .. (why == "voll" and "Schon voll." or why) .. "|r")
                    snd("IG_QUEST_FAILED")
                    return
                end
                tz.talents[nd.key] = (tz.talents[nd.key] or 0) + 1
                tw.msg:SetText(("|cff7fff7f%s Rang %d|r"):format(nd.name, tz.talents[nd.key]))
                snd("UI_QUEST_ROLLING_FORWARD_01")
                self.ag:Stop(); self.ag:Play()
                C5.paintTalents()
                self:GetScript("OnEnter")(self)
            end)
            b:SetScript("OnEnter", function(self)
                local r = tz.talents[nd.key] or 0
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(nd.name, br.col[1], br.col[2], br.col[3])
                GameTooltip:AddLine(("Rang %d / %d"):format(r, nd.max), 1, 1, 1)
                GameTooltip:AddLine(nd.desc, 1, 0.82, 0.3, true)
                if nd.cap then
                    GameTooltip:AddLine(("Abschluss: braucht %d Punkte in %s (jetzt %d)."):format(C5.capNeed(br), br.name,
                        C5.branchPoints(br)), 0.7, 0.7, 0.7, true)
                end
                local ok, why = C5.canLearn(nd, br)
                if ok then GameTooltip:AddLine("Klick: Punkt setzen", 0.5, 1, 0.5)
                elseif why ~= "voll" then GameTooltip:AddLine(why, 1, 0.4, 0.4, true) end
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", GameTooltip_Hide)
            col.nodes[nd.key] = b
            prev = b
        end
        tw.cols[br.key] = col
    end
    tw.msg = txt(tw, 13, { 1, 1, 1 }); tw.msg:SetPoint("BOTTOM", 0, 44)
    local how = txt(tw, 11, { 0.75, 0.72, 0.65 }, ""); how:SetPoint("BOTTOM", 0, 14); how:SetWidth(820)
    how:SetText("XP nur im Flug mit Beute: Sieg 100 · Unentschieden 50 · Niederlage 30 · Kette ab 3 Karten +20 · "
        .. "alle Feldkarten deine +50 · seltener Boss +300. Jede Stufe = 1 Talentpunkt (höchstens Stufe 30).")
    local rs = CreateFrame("Button", nil, tw, "BackdropTemplate")
    rs:SetSize(170, 24); rs:SetPoint("TOPRIGHT", -10, -8)
    rs:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
    rs:SetBackdropColor(0.15, 0.05, 0.05, 0.95); rs:SetBackdropBorderColor(1, 0.35, 0.3, 1)
    rs.label = txt(rs, 12, { 1, 0.45, 0.4 }); rs.label:SetPoint("CENTER")
    rs:SetHighlightTexture(WHITE8); rs:GetHighlightTexture():SetVertexColor(1, 0.35, 0.3, 0.25)
    rs:SetScript("OnClick", function()
        if C5.pointsSpent() == 0 then tw.msg:SetText("Noch keine Punkte vergeben.") return end
        if tz.splinters < SPL.respec then
            tw.msg:SetText(("|cffff6060Umskillen kostet %d Splitter.|r"):format(SPL.respec)); return
        end
        if not rs.confirm then
            rs.confirm = true
            tw.msg:SetText(("|cffffd100Nochmal klicken: alle Punkte zurück für %d Splitter.|r"):format(SPL.respec))
            C_Timer.After(4, function() rs.confirm = nil end)
            return
        end
        rs.confirm = nil
        tz.splinters = tz.splinters - SPL.respec
        wipe(tz.talents)
        tw.msg:SetText("|cff7fff7fAlle Punkte sind wieder frei.|r")
        snd("IG_QUEST_LIST_COMPLETE")
        C5.paintTalents()
    end)
    tw.respec = rs
    tw:Hide()
    win.talents = tw
end

function C5.toggleTalents()
    if not win.talents then C5.buildTalents() end
    local show = not win.talents:IsShown()
    if show then C5.closeOverlays("talents") end
    win.talents:SetShown(show)
    win.talBtn.label:SetText(show and "ZURÜCK" or "TALENTE")
    if show then win.talents.msg:SetText(""); C5.paintTalents() end
end

-- nur ein Überblick zur Zeit: Sammlung, Regeln, Händler, Talente
function C5.closeOverlays(except)
    if except ~= "coll" and win.coll and win.coll:IsShown() then mod_toggleColl() end
    if except ~= "rules" and win.rules and win.rules:IsShown() then mod_toggleRules() end
    if except ~= "shop" and win.shop and win.shop:IsShown() then win.shop:Hide() end
    if except ~= "talents" and win.talents and win.talents:IsShown() then
        win.talents:Hide(); win.talBtn.label:SetText("TALENTE")
    end
end

---------------------------------------------------------------------------
-- Regelwerk
---------------------------------------------------------------------------
local RULES = {
    "|cffffd100So geht's|r",
    "Jeder hat 7 Karten. Abwechselnd eine aufs 3×3-Feld. Ist deine Zahl an der gemeinsamen Kante",
    "|cff7fff7fhöher|r, wird die Nachbarkarte deine. Feld voll: Karten auf dem Feld + in der Hand zählen.",
    "|cffcc264dC'Thun|r (alle 9 Ahn'Qiraj-Karten gesammelt): liegen 3 deiner Ahn'Qiraj-Karten, C'Thun wählen",
    "und eine davon anklicken – sie opfern sich, C'Thun (A/A/A/A) erscheint. Einmal pro Spiel.",
    " ",
    "|cffffd100Regeln|r – normale Wirte spielen mit den Grundregeln (Hand offen). Zusatzregeln haben die Bosse,",
    "oder du schaltest in der Sammlung |cffffffffWilde Regeln|r an (1–2 zufällige Regeln je Spiel, +20 Splitter pro Sieg):",
    "•  |cffffffffGleich|r: Zwei oder mehr Kanten genau gleich wie die Nachbarn → diese drehen.   •  |cffffffffKette|r: Gedrehte drehen schwächere Nachbarn.",
    "•  |cffffffffSturz|r: Auch gleiche Werte drehen.   •  |cffffffffVerdeckt|r / |cffffffffOffen|r: Hand des Gegners verdeckt / offen.",
    "|cffffd100Elementfelder|r: Feuer/Frost/Natur – passende Karte +1 auf alle Kanten, andere −1.",
    "|cffffd100Paare|r (Kettensymbol): beide besessen und beide auf dem Feld → Bonus.   |cff338cffBlaue Karten|r: +1 zur gleichen Familie.",
    " ",
    "|cffffd100Beute – nur im Flug|r (am Boden ist es Übung). Tag = ab 4 Uhr morgens.",
    "•  Kartenwahl (1 aus 3 verdeckten) bei Sieg 1, 2, 3 und 10, 20, 30, 40, 50 des Tages – höchstens 8 Karten.",
    "•  Splitter: Sieg 100 · Unentschieden 50 · Niederlage 20 · Doppelte 50/100/200/500/2000 · Holo-Aufwertung 500.",
    "•  HÄNDLER (Sammlung): kleiner Booster 1000, großer Booster 20 000. Legendäre nur mit Glück – Wirt, Boss oder Booster.",
    "•  Deck: 15 Karten in der Sammlung zusammenstellen, pro Spiel werden 7 gezogen. XP und TALENTE nur im Flug.",
    "•  Neustarts pro Flug: 1, ab 2 Minuten Flugzeit 2. Aufgeben zählt als Niederlage. Danach kommt der nächste Gegner.",
    " ",
    "|cffffd100Bosse|r: Öffne das Spiel in einer Instanz → der Boss lädt dich ein (7 Tage). Im nächsten Flug unter",
    "HERAUSFORDERN: feste Regeln, starke Decks, große Bosse auf 4×4 mit 8 Karten. Sieg: Kartenwahl + 500 Splitter. Gästebuch in der Sammlung.",
    " ",
    "|cffffd100Stufen|r  |cff9e9e9egrau|r · |cff40d959grün|r · |cff338cffblau|r · |cffb861fflila|r · |cffff8c1alegendär|r · |cffcc264duralt|r   –  alle 5 Siege spielt der Wirt eine Stufe höher.",
}


local function buildRules()
    local r = CreateFrame("Frame", nil, win, "BackdropTemplate")
    r:SetPoint("TOPLEFT", 3, -3); r:SetPoint("BOTTOMRIGHT", -3, 44)
    r:SetFrameLevel(win:GetFrameLevel() + 115)
    r:SetBackdrop({ bgFile = WHITE8 })
    r:SetBackdropColor(0.05, 0.03, 0.02, 0.98)
    r:EnableMouse(true)
    local head = txt(r, 20, YELL, "THICKOUTLINE"); head:SetPoint("TOP", 0, -10); head:SetText("REGELN")
    local y = -42
    for _, line in ipairs(RULES) do
        local t = txt(r, 13, { 0.9, 0.86, 0.78 }, "")
        t:SetPoint("TOPLEFT", 20, y)
        t:SetWidth(W - 46); t:SetJustifyH("LEFT")
        t:SetText(line)
        y = y - (line == " " and 8 or math.max(18, math.ceil((t:GetStringHeight() or 15) + 4)))
    end
    r:Hide()
    win.rules = r
end

mod_toggleRules = function()
    if not win.rules then buildRules() end
    local show = not win.rules:IsShown()
    if show then C5.closeOverlays("rules") end
    win.rules:SetShown(show)
    win.rulesBtn.label:SetText(show and "ZURÜCK" or "REGELN")
end

mod_toggleColl = function()
    if not win.coll then buildColl() end
    local show = not win.coll:IsShown()
    if show then C5.closeOverlays("coll"); C5.draftReset(); win.coll.note = nil end
    win.coll:SetShown(show)
    win.collBtn.label:SetText(show and "ZURÜCK" or "SAMMLUNG")
    if show then paintColl() end
end

---------------------------------------------------------------------------
-- Gegner wählen
---------------------------------------------------------------------------
local function zoneWirt()
    local id = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    for _ = 1, 4 do
        if not id then break end
        if ZONE_WIRT[id] then return ZONE_WIRT[id] end
        local info = C_Map.GetMapInfo and C_Map.GetMapInfo(id)
        id = info and info.parentMapID
    end
    return WIRT_KEYS[rnd(#WIRT_KEYS)]
end

-- Gesicht im Ring: Einheit (Porträt) oder Symbol
local function setFace(pf, unit, icon)
    if unit then
        pf.icon:Hide(); pf.tex:Show()
        pf.tex:SetTexCoord(0, 1, 0, 1)
        pcall(SetPortraitTexture, pf.tex, unit)
    else
        pf.tex:Hide(); pf.icon:Show()
        pf.icon:SetTexture(I .. icon)
        pf.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
end

local function setFaces(g)
    setFace(win.pBlue, "player")
    win.nBlue:SetText("DU")
    local w = WIRTE[g.wirtKey]
    local inn
    if UnitExists("target") and not UnitIsPlayer("target") and not UnitCanAttack("player", "target") then
        local n = UnitName("target")
        if n and not (issecretvalue and issecretvalue(n)) then inn = n end
    end
    if inn then
        setFace(win.pRed, "target")
        g.wirt = inn
    else
        setFace(win.pRed, nil, w.icon)
        g.wirt = w.name
    end
    win.nRed:SetText(g.wirt:upper())
end

---------------------------------------------------------------------------
-- Anzeige
---------------------------------------------------------------------------
local function effOf(g, k)
    local e = {}
    for d = 1, 4 do e[d] = effValue(g, g.board, k, d) end
    return e
end

refresh = function()
    if not win or not game then return end
    local b, r = score(game)
    win.score:SetText(("|cff3399ff%d|r  :  |cffff4040%d|r"):format(b, r))
    for k = 1, CELLS do
        local slot = win.cells[k]
        local c = game.board[k]
        local e = game.elem[k]
        if c then paint(slot.card, c.id, c.owner, nil, c.holo, effOf(game, k)) else paint(slot.card, nil) end
        if e then
            slot.elemBig:SetTexture(MEDIA .. ELEM[e].field); slot.elemBig:Show()
            slot.elemSmall:SetTexture(MEDIA .. ELEM[e].file); slot.elemSmall:SetShown(c and true or false)
        else
            slot.elemBig:Hide(); slot.elemSmall:Hide()
        end
    end
    -- Hand zusammengeschoben anzeigen (gelegte Karten hinterlassen keine Lücke)
    local function slots(h)
        local s = {}
        for i = 1, HAND_MAX + 1 do if h[i] then s[#s + 1] = i end end
        return s
    end
    local sb, sr = slots(game.hand.blue), slots(game.hand.red)
    local blueHolo = game.blueHolo or tz.holo
    win.handSplit = (#sb > 8) and 5 or 4
    for i = 1, HAND_MAX + 1 do
        local hb = win.hand.blue[i]
        local slot = sb[i]
        local id = slot and game.hand.blue[slot]
        hb.slot = slot
        paint(hb, id, "blue", nil, id and blueHolo[id])
        hb.chosen = slot ~= nil and game.sel == slot
        hb.sel:SetShown(hb.chosen)
        if not id then hb.hover = nil end
        win.layHand(hb)
        local hr = win.hand.red[i]
        local rslot = sr[i]
        local rid = rslot and game.hand.red[rslot]
        hr.slot = rslot
        paint(hr, rid, "red", not (game.open or (rid and rid == game.legend) or (game.reveal and game.reveal[rslot])), rid and game.redHolo[rid])
        if not rid then hr.hover = nil end
        win.layHand(hr)
    end
    -- Beschwörungsfelder
    local glow = {}
    if game.sel and game.hand.blue[game.sel] == CTHUN and game.turn == "blue" and not game.over then
        for _, k in ipairs(summonCells(game, "blue")) do glow[k] = true end
    end
    for k = 1, CELLS do
        local gl = win.cells[k].glow
        if glow[k] then if not gl:IsShown() then gl:Show(); gl.ag:Play() end
        elseif gl:IsShown() then gl.ag:Stop(); gl:Hide() end
    end
    local mode = game.ranked and "|cff7fff7fIM FLUG – mit Beute|r" or "|cffff9933ÜBUNG (am Boden) – keine Beute|r"
    local theme = game.boss and BOSS[game.boss].theme or WIRTE[game.wirtKey].theme
    if game.pvp then
        mode = "|cffffd100SPIELER-DUELL – ohne Beute|r"
        theme = (game.turn == "blue" and not game.over) and "|cff7fff7fdu bist dran|r"
            or (not game.over and ("|cffff6060" .. game.wirt .. " ist dran|r") or "vorbei")
    elseif game.boss then
        mode = "|cffffd100BOSS – " .. BOSS[game.boss].inst .. "|r"
    end
    win.rule:SetText(("%s: |cffffffff%s|r · %s · %s"):format(game.boss and "Bossregeln" or (game.wild and "Wilde Regeln" or "Regeln"),
        rulesName(game), theme, mode))
    -- Schild der ersten Regel (Verdeckt = Schild „Offen“ abgedunkelt mit Schloss); Grundregeln: kein Schild
    local sh = game.ruleList and game.ruleList[1]
    if sh then
        local closed = sh == "verdeckt"
        if closed then sh = "offen" end
        win.shield:SetTexture(MEDIA .. "Schild_" .. sh:sub(1, 1):upper() .. sh:sub(2))
        win.shield:SetVertexColor(closed and 0.45 or 1, closed and 0.45 or 1, closed and 0.45 or 1)
        win.shield:Show()
        win.shieldLock:SetShown(closed)
    else
        win.shield:Hide(); win.shieldLock:Hide()
    end
    win.msg:SetText(game.say or "")
    if game.over then
        win.newBtn.label:SetText(game.pvp and "ZUM WIRT" or "WEITER")
    elseif game.pvp then
        win.newBtn.label:SetText("AUFGEBEN")
    elseif game.ranked then
        local fr = flightRec()
        local left = fr and (restartsAllowed(fr) - fr.r) or 0
        win.newBtn.label:SetText(("AUFGEBEN (%d)"):format(math.max(0, left)))
    else
        win.newBtn.label:SetText("NEUES DUELL")
    end
end

local function eventText(info, who)
    local parts = {}
    if info.pair then parts[#parts + 1] = info.pair.name:upper() .. "!" end
    if info.same then parts[#parts + 1] = "GLEICH!" end
    if info.combo and info.combo > 0 then parts[#parts + 1] = ("KETTE ×%d!"):format(info.combo) end
    if #parts == 0 then return end
    flash(table.concat(parts, "  "), who == "blue" and CYAN or { 1, 0.4, 0.4 })
    snd("UI_QUEST_ROLLING_FORWARD_01")
end

---------------------------------------------------------------------------
-- Ende, Beute
---------------------------------------------------------------------------
local function scheduleNext(g, sec)
    C_Timer.After(sec, function()
        if game == g and g.over and not g.picking and win and win:IsShown()
            and not (win.coll and win.coll:IsShown()) and not (win.rules and win.rules:IsShown())
            and not (win.bossPick and win.bossPick:IsShown()) then
            newGame()
        end
    end)
end

-- Paket 5: Wert einer Doppelten (je Seltenheit, +25 % je Rang „Zerleger“)
function C5.dupValue(id)
    local base = SPL.dup[CARDS[id].rarity] or 0
    return math.floor(base * (1 + 0.25 * C5.talent("zerleger")) + 0.5)
end

-- Belohnung für Karte id (Beute, Booster): neu, Holo-Aufwertung oder Splitter (Doppelte).
-- Der Tagesdeckel (8 Wahlen) wird beim Sieg geprüft, nicht hier. Zweiter Wert: Splitter.
local function grant(id, holo)
    if not tz.cards[id] then
        tz.cards[id] = true
        if holo then tz.holo[id] = true end
        return "new", 0
    end
    if holo and not tz.holo[id] then
        tz.holo[id] = true
        return "holo", 0
    end
    local v = C5.dupValue(id)
    tz.splinters = tz.splinters + v
    return "dup", v
end

C5.grant = grant

-- Legendäre aus der Hand des Gegners: zusätzlich, auch über dem Tagesdeckel; schon da → 2000 Splitter
local function grantLegend(id)
    if tz.cards[id] then
        local v = C5.dupValue(id)
        tz.splinters = tz.splinters + v
        return ("Legendär: „%s“ hast du schon » |cffffd100+%d Splitter|r"):format(CARDS[id][1], v)
    end
    tz.cards[id] = true
    return ("|cffff8c1aLEGENDÄR: „%s“ gehört jetzt dir!|r"):format(CARDS[id][1])
end

-- XP (nur im Flug mit Beute). Stufenaufstieg: Banner, Ton, Talentpunkt. Liefert Text.
function C5.xpGain(n, why)
    if not n or n <= 0 then return nil end
    tz.xp = (tz.xp or 0) + n
    local up = 0
    while (tz.level or 1) < C5.LEVEL_MAX and tz.xp >= C5.xpNeed(tz.level) do
        tz.xp = tz.xp - C5.xpNeed(tz.level)
        tz.level = tz.level + 1
        up = up + 1
    end
    if tz.level >= C5.LEVEL_MAX then tz.xp = math.min(tz.xp, C5.xpNeed(C5.LEVEL_MAX)) end
    if up > 0 then
        C_Timer.After(2.2, function()
            if not win then return end
            flash(("STUFE %d!"):format(tz.level), { 0.3, 1, 0.4 })
            snd("LEVELUP")
            if game then
                game.say = (game.say or "") .. ("  |cff7fff7fNeuer Talentpunkt! (Stufe %d – TALENTE)|r"):format(tz.level)
                refresh()
            end
        end)
    end
    return ("|cff7fff7f+%d XP|r%s"):format(n, why and (" (" .. why .. ")") or "")
end
-- freie Talentpunkte = Stufe − 1 − vergebene
function C5.pointsSpent()
    local n = 0
    for _, v in pairs(tz.talents) do n = n + v end
    return n
end
function C5.pointsFree() return math.max(0, (tz.level or 1) - 1 - C5.pointsSpent()) end

-- opts.free = Bosswahl (zählt nicht zum Tagesdeckel), opts.pool = Kartenliste, opts.extra = Zusatzzeile
local function showReward(g, opts)
    opts = opts or {}
    local rw = win.reward
    g.picking = true
    local pool, seen = {}, {}
    for _, id in ipairs(opts.pool or g.redStart) do
        if not seen[id] and id ~= g.legend and CARDS[id].rarity <= 4 then pool[#pool + 1] = id; seen[id] = true end
    end
    local three = {}
    for i = 1, 3 do three[i] = (#pool > 0) and table.remove(pool, rnd(#pool)) or three[1] end
    if not opts.free then tz.dayNew = (tz.dayNew or 0) + 1 end
    rw.head:SetText(opts.free and "BOSS BESIEGT! WÄHLE EINE KARTE" or "SIEG! WÄHLE EINE KARTE")
    rw.sub:SetText(opts.free and ("Bossbeute (zählt nicht zum Tagesdeckel) · Splitter: %d"):format(tz.splinters)
        or (dayText() .. (" · Splitter: %d"):format(tz.splinters)))
    rw.res:SetText(opts.extra or "")
    for i = 1, 3 do paint(rw.cards[i], three[i], "red", true) end
    rw.pick = function(i)
        rw.pick = nil
        local id = three[i]
        local holo = g.redHolo[id]
        -- Glück-Ast: Holoschimmer (+1 % je Rang) und Goldenes Händchen (10 %)
        local lucky = false
        if not holo then
            if math.random() < 0.01 * C5.talent("holo") or (C5.talent("gold") > 0 and math.random() < 0.10) then
                holo, lucky = true, true
            end
        end
        local res, gotSpl = grant(id, holo)
        TZ()                                  -- C'Thun-Prüfung (alle 9 Ahn'Qiraj?)
        for j = 1, 3 do
            paint(rw.cards[j], three[j], nil, false, g.redHolo[three[j]])
            rw.cards[j]:SetAlpha(j == i and 1 or 0.4)
        end
        local name = CARDS[id][1]
        local line
        if res == "new" then
            line = ("Neu: %s„%s“!%s"):format(holo and "HOLO-Karte " or "", name, lucky and " |cffffd100(Glück!)|r" or "")
            snd("IG_QUEST_LIST_COMPLETE")
        elseif res == "holo" then
            line = ("„%s“ ist bei dir jetzt HOLO!"):format(name)
            snd("IG_QUEST_LIST_COMPLETE")
        else
            line = ("„%s“ hast du schon » |cffffd100+%d Splitter|r (%d)"):format(name, gotSpl, tz.splinters)
            snd("LOOT_WINDOW_COIN_SOUND")
        end
        rw.res:SetText(opts.extra and (opts.extra .. "\n" .. line) or line)
        g.say = "WEITER – oder gleich geht's von selbst los."
        g.picking = false
        refresh()
        scheduleNext(g, 6)
    end
    rw:Show()
end


local function banner(file)
    if not (win and win.banner) then return end
    win.banner:SetTexture(MEDIA .. file)
    win.banner:Show()
    win.bannerAg:Stop(); win.bannerAg:Play()
end

local XPbase = C5.XP
local function XPsum(g, base)
    local n = base + (g.chains or 0) * XPbase.chain
    local all = true
    for k = 1, CELLS do if not (g.board[k] and g.board[k].owner == "blue") then all = false end end
    if all then n = n + XPbase.sweep end
    return n
end

local function finish(g)
    g.over = true
    local b, r = score(g)
    if g.pvp then
        -- Spieler-Duell: eigene Bilanz, keine Beute, kein automatischer nächster Gegner
        db.tzPvp = db.tzPvp or { w = 0, l = 0, d = 0 }
        local res = g.pvp.result or (b > r and "w" or (b < r and "l" or "d"))
        db.tzPvp[res] = (db.tzPvp[res] or 0) + 1
        if res == "w" then
            snd("UI_QUEST_ROLLING_FORWARD_01"); banner("Banner_Sieg")
            g.say = g.pvp.result and (g.wirt .. " gibt auf. Sieg!")
                or ("Sieg gegen %s, %d : %d!"):format(g.wirt, b, r)
        elseif res == "l" then
            snd("IG_QUEST_FAILED"); banner("Banner_Niederlage")
            g.say = g.pvp.result and "Du gibst auf." or ("%s gewinnt %d : %d. Revanche?"):format(g.wirt, r, b)
        else
            snd("IG_QUEST_LOG_ABANDON_QUEST")
            g.say = ("Unentschieden gegen %s."):format(g.wirt)
        end
        g.say = g.say .. (" |cffaaaaaa(Spieler-Duelle: %d Siege, %d Niederlagen)|r"):format(db.tzPvp.w, db.tzPvp.l)
        refresh()
        return
    end
    -- Boss: Einladung ist verbraucht (Sieg oder Niederlage), eigene Bilanz fürs Gästebuch
    if g.boss then
        local bs = BOSS[g.boss]
        db.rareInvites[g.boss] = nil
        local st = db.tzBoss[g.boss] or {}
        db.tzBoss[g.boss] = st
        st.seen = true
        if b > r then
            st.won = (st.won or 0) + 1
            snd("UI_QUEST_ROLLING_FORWARD_01")
            banner("Banner_Sieg")
            tz.splinters = tz.splinters + SPL.boss
            local extra = ("|cffffd100+%d Splitter|r"):format(SPL.boss)
            local xt = C5.xpGain(XPsum(g, XPbase.win + XPbase.boss), "Bosssieg")
            if xt then extra = extra .. " · " .. xt end
            if g.legend then extra = extra .. " · " .. grantLegend(g.legend) end
            g.say = ("%s ist besiegt! Wähle eine Karte aus seinem Deck."):format(bs.name)
            g.picking = true
            refresh()
            C_Timer.After(1.8, function() if game == g then showReward(g, { free = true, pool = bs.deck, extra = extra }) end end)
            return
        end
        st.lost = (st.lost or 0) + 1
        if b < r then
            snd("IG_QUEST_FAILED"); banner("Banner_Niederlage")
            tz.splinters = tz.splinters + SPL.loss
            g.say = ("%s gewinnt %d : %d. Die Einladung ist verbraucht – hol dir eine neue in %s. |cffffd100+%d Splitter|r %s"):format(
                bs.name, r, b, bs.inst, SPL.loss, C5.xpGain(XPsum(g, XPbase.loss)) or "")
        else
            snd("IG_QUEST_LOG_ABANDON_QUEST")
            tz.splinters = tz.splinters + SPL.draw
            g.say = ("Unentschieden gegen %s. Die Einladung ist verbraucht. |cffffd100+%d Splitter|r %s"):format(
                bs.name, SPL.draw, C5.xpGain(XPsum(g, XPbase.draw)) or "")
        end
        refresh()
        scheduleNext(g, 8)
        return
    end
    if b > r then
        snd("UI_QUEST_ROLLING_FORWARD_01")
        if g.ranked then
            db.duellWins = (db.duellWins or 0) + 1
            tz.wins = (tz.wins or 0) + 1
            db.duellSkill = math.min(1, (db.duellSkill or 0.3) + 0.05)   -- Ben 04.12.: vorher +0.08
            TZ()                                  -- Tageswechsel um 4 Uhr
            tz.dayWins = (tz.dayWins or 0) + 1
            local extra = {}
            tz.splinters = tz.splinters + SPL.win
            extra[#extra + 1] = ("|cffffd100+%d Splitter|r"):format(SPL.win)
            if g.wild then
                tz.splinters = tz.splinters + SPL.wild
                extra[#extra + 1] = ("Wilde Regeln: |cffffd100+%d|r"):format(SPL.wild)
            end
            extra[#extra + 1] = C5.xpGain(XPsum(g, XPbase.win))
            if g.legend then extra[#extra + 1] = grantLegend(g.legend) end
            banner("Banner_Sieg")
            if CARD_WINS[tz.dayWins] and (tz.dayNew or 0) < DAY_CAP then
                g.say = "SIEG! Wähle eine der drei verdeckten Karten."
                g.picking = true
                refresh()
                local ex = #extra > 0 and table.concat(extra, " · ") or nil
                C_Timer.After(1.8, function() if game == g then showReward(g, { extra = ex }) end end)
                return
            end
            g.say = "SIEG! " .. table.concat(extra, " · ") .. " · " .. dayText()
        else
            g.say = "Sieg! (Übung – Beute gibt es nur im Flug.)"
            banner("Banner_Sieg")
        end
    elseif b < r then
        snd("IG_QUEST_FAILED")
        banner("Banner_Niederlage")
        g.say = "Der Wirt gewinnt. „Noch eine Runde? Geht aufs Haus.“"
        if g.ranked then
            db.duellLosses = (db.duellLosses or 0) + 1
            db.duellSkill = math.max(0, (db.duellSkill or 0.3) - 0.1)
            tz.splinters = tz.splinters + SPL.loss
            g.say = g.say .. (" |cffffd100+%d Splitter|r %s"):format(SPL.loss, C5.xpGain(XPsum(g, XPbase.loss)) or "")
        end
    else
        g.say = "Unentschieden. Der Wirt poliert verlegen ein Glas."
        snd("IG_QUEST_LOG_ABANDON_QUEST")
        if g.ranked then
            tz.splinters = tz.splinters + SPL.draw
            g.say = g.say .. (" |cffffd100+%d Splitter|r %s"):format(SPL.draw, C5.xpGain(XPsum(g, XPbase.draw)) or "")
        end
    end
    refresh()
    scheduleNext(g, 4)
end

local doMove
local nextTurn

-- Fehler beim Spielen: an BugSack und kurz in den Chat (damit Ben sie sieht), Spiel läuft weiter
local shownErr = {}
local function report(err)
    err = tostring(err)
    if geterrorhandler then pcall(geterrorhandler(), err) end
    if not shownErr[err] then
        shownErr[err] = true
        print("|cffff4040Tavernenzauber-Fehler:|r " .. err)
    end
end
local function safe(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if not ok then report(err) end
    end
end

-- Zug des Wirts. Geht dabei etwas schief, darf das Spiel nicht auf „Wirt ist dran“ hängen bleiben:
-- Fehler an BugSack, Zug geht an dich zurück.
local function aiTurn(g, delay)
    C_Timer.After(delay, function()
        if game ~= g or g.over or g.turn ~= "red" then return end
        local ok, err = pcall(function()
            local m = aiMove(g)
            if m then doMove("red", m.slot, m.k) else finish(g) end
        end)
        if not ok then
            report(err)
            if game == g and not g.over and g.turn == "red" then
                g.turn = "blue"
                refresh()
            end
        end
    end)
end

-- Wer ist dran? Normal abwechselnd; kann eine Seite nichts tun, zieht die andere weiter.
-- Feld voll oder keiner kann mehr → Ende.
nextTurn = function(g, who)
    if boardFull(g) then finish(g) return end
    local other = (who == "blue") and "red" or "blue"
    if canMove(g, other) then g.turn = other
    elseif canMove(g, who) then g.turn = who
    else finish(g) return end
    refresh()
    if g.turn == "red" and not g.pvp then aiTurn(g, 0.8) end
end

local function summonFx()
    if not win then return end
    win.darkAg:Stop(); win.darkAg:Play()
    snd("RAID_BOSS_EMOTE_WARNING")
    snd("UI_RAID_BOSS_WHISPER_WARNING")
end

doMove = function(who, slot, k)
    local g = game
    local id = g.hand[who][slot]
    if not id then return end
    g.hand[who][slot] = nil
    if g.pvp and who == "blue" and g.pvp.send then g.pvp.send(slot, k) end
    local foeName = g.pvp and g.wirt or "Der Wirt"
    local info
    if id == CTHUN then
        g.summoned = g.summoned or {}
        g.summoned[who] = true
        summonApply(g.board, k, who)
        info = resolve(g, g.board, k, who)
        summonFx()
        local n = #info.flips
        g.say = ("%s C'THUN! Drei Ahn'Qiraj-Karten opfern sich%s"):format(
            who == "blue" and "Du beschwörst" or (foeName .. " beschwört"),
            n > 0 and (" – " .. n .. " " .. (n == 1 and "Karte" or "Karten") .. " fallen ihm zu.") or ".")
    else
        local isHolo = (who == "blue" and (g.blueHolo or tz.holo)[id]) or (who == "red" and g.redHolo[id]) or nil
        g.board[k] = { id = id, owner = who, holo = isHolo, mod = 0 }
        info = resolve(g, g.board, k, who)
        local n = #info.flips
        local name = CARDS[id][1]
        snd("IG_ABILITY_ICON_DROP")
        if n > 0 then
            C_Timer.After(0.15, function() snd(who == "blue" and "LOOT_WINDOW_COIN_SOUND" or "IG_PLAYER_INVITE_DECLINE") end)
            g.say = (who == "blue" and "Dein %s schnappt sich %d %s!" or (foeName .. ": %s holt %d %s."))
                :format(name, n, n == 1 and "Karte" or "Karten")
        else
            g.say = (who == "blue" and "Du legst %s." or (foeName .. " legt %s.")):format(name)
        end
    end
    eventText(info, who)
    if who == "blue" and info and info.flips and #info.flips >= 3 then g.chains = (g.chains or 0) + 1 end
    -- Holo-Figuren: Angriff beim Legen, Treffer bei den Umgedrehten
    C_Timer.After(0.05, function()
        if game ~= g or not win then return end
        playAnim(win.cells[k].card, ANIM_ATTACK, 1.4)
        for _, q in ipairs(info.flips) do playAnim(win.cells[q].card, ANIM_HIT, 1.0) end
    end)
    nextTurn(g, who)
end

-- Paket 5, Neu mischen: 1× pro Spiel eine Handkarte zurück ins Deck, eine neue ziehen
function C5.reshuffle(slot)
    local g = game
    if not g or g.over or g.pvp or g.turn ~= "blue" then return end
    if C5.talent("mischen") == 0 then return end
    if g.reshuffled then
        g.say = "Neu mischen geht nur einmal pro Spiel."
        refresh()
        return
    end
    local id = g.hand.blue[slot]
    if not id or not g.pile or #g.pile == 0 then return end
    local new = table.remove(g.pile, rnd(#g.pile))
    g.pile[#g.pile + 1] = id
    g.hand.blue[slot] = new
    g.reshuffled = true
    if g.sel == slot then g.sel = nil end
    g.say = ("Neu gemischt: „%s“ raus, „%s“ rein."):format(CARDS[id][1], CARDS[new][1])
    snd("IG_ABILITY_ICON_DROP")
    refresh()
end

-- Klick auf eine eigene Handkarte
local function handClick(slot)
    local g = game
    if not g or g.over then return end
    -- Weitsicht: zu Beginn eine Karte ablegen (zurück ins Deck)
    if g.discard and g.hand.blue[slot] then
        local id = g.hand.blue[slot]
        g.hand.blue[slot] = nil
        g.pile = g.pile or {}
        g.pile[#g.pile + 1] = id
        g.discard = nil
        local n = 0
        for _ in pairs(g.hand.blue) do n = n + 1 end
        g.handN = n
        g.say = ("„%s“ abgelegt."):format(CARDS[id][1])
        snd("IG_ABILITY_ICON_DROP")
        C5.beginPlay(g, 0.6)
        return
    end
    if g.turn ~= "blue" then return end
    local id = g.hand.blue[slot]
    if not id then return end
    if id == CTHUN and g.sel ~= slot then
        local have = #summonCells(g, "blue")
        if have < 3 then
            g.say = ("C'Thun braucht 3 eigene Ahn'Qiraj-Karten auf dem Feld (du hast %d)."):format(have)
            refresh()
            return
        end
        g.say = "C'Thun: Klick auf eine deiner leuchtenden Ahn'Qiraj-Karten."
    end
    g.sel = (g.sel == slot) and nil or slot
    snd("IG_MAINMENU_OPTION_CHECKBOX_ON")
    refresh()
end

place = function(k)
    if not game or game.over or game.turn ~= "blue" then return end
    local s = game.sel
    if s and game.hand.blue[s] == CTHUN then
        local ok = false
        for _, q in ipairs(summonCells(game, "blue")) do if q == k then ok = true end end
        if not ok or not canSummon(game, "blue") then
            game.say = "C'Thun: Klick auf eine deiner leuchtenden Ahn'Qiraj-Karten."
            refresh()
            return
        end
        game.sel = nil
        doMove("blue", s, k)
        return
    end
    if game.board[k] then return end
    if not s or not game.hand.blue[s] then
        game.say = "Erst links eine Karte wählen, dann ein Feld."
        refresh()
        return
    end
    game.sel = nil
    doMove("blue", s, k)
end
place = safe(place)

---------------------------------------------------------------------------
-- Neues Spiel
---------------------------------------------------------------------------
-- Hand des Wirts: n Karten aus seinem Themendeck, etwa so stark wie deine Hand,
-- begrenzt auf die Stufe (alle 5 Siege eine höher). Ein Köder, den du noch nicht hast.
local function wirtHand(w, blue, n)
    n = n or HAND
    -- Ben 04.12.: Stufe zählt die Siege seit dem Neustart der Sammlung (vorher alle Siege
    -- seit jeher – alte Spieler bekamen gleich lila Karten gegen ihre grauen/grünen)
    local wins = tz.wins or 0
    local cap = math.min(4, 2 + math.floor(wins / 5))
    local mySum = 0
    for _, id in ipairs(blue) do mySum = mySum + (id == CTHUN and 20 or power(id)) end
    local skill = db.duellSkill or 0.3
    local target = mySum * (0.72 + 0.26 * skill)   -- Ben 04.12.: vorher 0.86 + 0.18
    local pool = {}
    for _, id in ipairs(w.deck) do if CARDS[id].rarity <= cap then pool[#pool + 1] = id end end
    if #pool < n then pool = {} for _, id in ipairs(w.deck) do pool[#pool + 1] = id end end
    local used, red = {}, {}
    local bait
    local miss = {}
    for _, id in ipairs(pool) do if not tz.cards[id] then miss[#miss + 1] = id end end
    if #miss > 0 then
        table.sort(miss, function(a, b) return CARDS[a].rarity > CARDS[b].rarity end)
        local top = CARDS[miss[1]].rarity
        local c = {}
        for _, id in ipairs(miss) do if CARDS[id].rarity == top then c[#c + 1] = id end end
        bait = c[rnd(#c)]
    else
        bait = pool[rnd(#pool)]
    end
    red[1], used[bait] = bait, true
    local sum = power(bait)
    for i = 2, n do
        local want = (target - sum) / (n + 1 - i)
        local bestId, bestD
        for _, id in ipairs(pool) do
            if not used[id] then
                local d = math.abs(power(id) - want) + math.random() * 3
                if not bestD or d < bestD then bestId, bestD = id, d end
            end
        end
        if not bestId then break end
        red[i], used[bestId] = bestId, true
        sum = sum + power(bestId)
    end
    return red
end

-- Hand des Bosses: die stärksten Karten seines Decks (zwei zufällig weggelassen), keine Anpassung an dich
local function bossHand(b, n)
    local ids = {}
    for _, id in ipairs(b.deck) do ids[#ids + 1] = id end
    table.sort(ids, function(x, y) if power(x) ~= power(y) then return power(x) > power(y) end return x < y end)
    local take = {}
    for i = 1, math.min(#ids, n + 2) do take[i] = ids[i] end
    while #take > n do table.remove(take, rnd(#take)) end
    return take
end

-- Paket 5: n Karten zufällig aus dem Deck ziehen (Lieblingskarte immer dabei).
-- Liefert die Hand und den Rest des Decks (Nachziehstapel für „Neu mischen“).
local function playerHand(n)
    n = n or HAND
    local pool = {}
    for _, id in ipairs(C5.activeDeck()) do pool[#pool + 1] = id end
    local blue = {}
    if tz.fav and C5.talent("liebling") > 0 then
        for i, id in ipairs(pool) do
            if id == tz.fav then blue[1] = table.remove(pool, i) break end
        end
    end
    while #blue < n and #pool > 0 do blue[#blue + 1] = table.remove(pool, rnd(#pool)) end
    return blue, pool
end

-- Wirt im Flug: 3 % + 0,5 % je Rang „Legendärer Duft“, höchstens 5 %
function C5.wirtLegendChance() return math.min(0.05, 0.03 + 0.005 * C5.talent("duft")) end

-- Legendäre in der Gegnerhand (ersetzt seine schwächste Karte), immer sichtbar
local function addLegend(red, chance)
    if math.random() >= chance then return nil end
    local id = LEGEND_RANDOM[rnd(#LEGEND_RANDOM)]
    local weakest = 1
    for i, v in ipairs(red) do if power(v) < power(red[weakest]) then weakest = i end end
    red[weakest] = id
    return id
end

local function rollElements(n)
    local elem, free = {}, {}
    for k = 1, n * n do free[k] = k end
    for _ = 1, (n == 4) and (1 + rnd(2)) or rnd(2) do          -- 3×3: 1–2, 4×4: 2–3
        elem[table.remove(free, rnd(#free))] = ELEM_KEYS[rnd(#ELEM_KEYS)]
    end
    return elem
end

-- Paket 5: Talente vor dem ersten Zug (Weitsicht: ablegen, Anstoß: Startspieler wählen,
-- Spürsinn: Karten einer verdeckten Hand aufdecken). Bis dahin ist niemand dran (turn = "setup").
function C5.prepTalents(g)
    g.first = g.turn
    if g.pvp then return end
    if C5.talent("weitsicht") > 0 and g.pile and #g.pile > 0 then
        g.hand.blue[#g.hand.blue + 1] = table.remove(g.pile, rnd(#g.pile))
        g.discard = true
    end
    if C5.talent("anstoss") > 0 then g.chooseStart = true end
    local sp = C5.talent("spuer")
    local hasVerdeckt = false
    for _, r in ipairs(g.ruleList or {}) do if r == "verdeckt" then hasVerdeckt = true end end
    if sp > 0 and not g.open and not hasVerdeckt then
        g.reveal = {}
        local slots = {}
        for i in pairs(g.hand.red) do slots[#slots + 1] = i end
        for _ = 1, math.min(sp, #slots) do g.reveal[table.remove(slots, rnd(#slots))] = true end
    end
    if g.discard or g.chooseStart then g.turn = "setup" end
end

-- nach den Talent-Schritten: Spiel freigeben
function C5.beginPlay(g, delay)
    if game ~= g or g.over then return end
    if g.discard then
        g.turn = "setup"
        g.say = "|cff7fff7fWeitsicht:|r Klick auf eine Handkarte, die du ablegst."
        refresh()
        return
    end
    if g.chooseStart then
        g.turn = "setup"
        g.say = "|cff7fff7fAnstoß:|r Wer fängt an?"
        refresh()
        if win.starter then win.starter:Show() end
        return
    end
    if g.turn == "setup" then g.turn = g.first or "blue" end
    refresh()
    if g.turn == "red" then aiTurn(g, delay or 0.9) end
end

-- gemeinsamer Start: Fenster, Feldgröße, Gesichter, Ansage, erster Zug
local function launch(g, faces)
    setDim(g.dim)
    game = g
    local nb = 0
    for _ in pairs(g.hand.blue) do nb = nb + 1 end
    g.handN = nb
    if not win then build() end
    win.layout(g.dim)
    win.onHandClick = safe(handClick)
    win:Show()
    win.reward:Hide()
    win.bossPick:Hide()
    for j = 1, 3 do win.reward.cards[j]:SetAlpha(1) end
    C5.closeOverlays()
    if win.starter then win.starter:Hide() end
    -- Gesichter dürfen das Spiel nie aufhalten (Fehler landet trotzdem in BugSack)
    local ok, err = pcall(faces, g)
    if not ok then
        g.wirt = g.wirt or "Der Wirt"
        report(err)
    end
    local ring = g.boss and { 1, 0.82, 0.3 } or { 0.6 + 0.4 * RED[1], 0.6 + 0.4 * RED[2], 0.6 + 0.4 * RED[3] }
    win.pRed.ring:SetVertexColor(ring[1], ring[2], ring[3])
    local who = g.boss and BOSS[g.boss].name or "Der Wirt"
    local first = (g.turn == "setup") and g.first or g.turn
    if g.chooseStart then g.say = "Anstoß: Du wählst, wer anfängt."
    else g.say = (first == "blue" and "Münzwurf: Du fängst an." or ("Münzwurf: " .. who .. " fängt an.")) end
    if g.ruleList[1] then
        g.say = g.say .. (" %s |cffffffff%s|r: %s"):format(g.boss and "Bossregeln" or "Wilde Regeln", rulesName(g), rulesHelp(g))
    else
        g.say = g.say .. " Grundregeln."
    end
    if next(g.redHolo) and g.open then g.say = g.say .. " |cffffd100Holo-Karte dabei!|r" end
    if g.legend then g.say = g.say .. (" |cffff8c1a%s hat eine legendäre Karte dabei!|r"):format(g.wirt) end
    refresh()
    flash(g.legend and "LEGENDÄR!" or (g.ruleList[1] and rulesName(g):upper() or "DUELL!"), g.legend and ORANGE or YELL)
end


newGame = function()
    TZ()
    local blue, pile = playerHand(HAND)
    local wirtKey = zoneWirt()
    local w = WIRTE[wirtKey]
    local red = wirtHand(w, blue, HAND)
    local redStart = {}
    for i, v in ipairs(red) do redStart[i] = v end
    local redHolo = {}
    for i, id in ipairs(redStart) do
        if math.random() < (i == 1 and 0.12 or 0.04) then redHolo[id] = true end
    end
    local ranked = flightRec() ~= nil
    -- Legendäre nur im Flug (3 % + Glück-Ast)
    local legend = ranked and addLegend(red, C5.wirtLegendChance()) or nil
    -- Grundregeln; mit „Wilde Regeln“ 1–2 zufällige
    local list = {}
    if db.tzWild then
        local p = {}
        for i, r in ipairs(WILD_POOL) do p[i] = r end
        for _ = 1, rnd(2) do list[#list + 1] = table.remove(p, rnd(#p)) end
    end
    local rules, open = makeRules(list, true)
    local g = { board = {}, hand = { blue = blue, red = red }, redStart = redStart, redHolo = redHolo,
        wirtKey = wirtKey, rules = rules, open = open, ruleList = list, wild = db.tzWild and true or nil,
        elem = rollElements(3), dim = 3, legend = legend, pile = pile,
        ranked = ranked, turn = (rnd(2) == 1) and "blue" or "red" }
    C5.prepTalents(g)
    launch(g, setFaces)
    -- einmal die Comic-Anleitung (statt der Regeln), sonst nach dem Umbau einmal die Regeln
    if not db.tzTutorialSeen and GreifzeitRaetsel.duellTutorial then
        db.duellRulesSeen = true
        GreifzeitRaetsel.duellTutorial()
    elseif not db.duellRulesSeen then
        db.duellRulesSeen = true
        mod_toggleRules()
    end
    if tz.veteranNew then
        tz.veteranNew = nil
        g.say = "Tavernenzauber: Neustart für alle – neues Starterdeck, deine Splitter bleiben. Für deine alte Sammlung: "
            .. "der „" .. CARDS[VET_GIFT][1] .. "“ als HOLO mit Veteranensiegel!"
        refresh()
    end
    if tz.whisper then
        tz.whisper = nil
        g.say = "|cffcc264dDas Flüstern beginnt …|r Alle 9 Ahn'Qiraj-Karten sind dein – C'Thun ist in deiner Sammlung."
        summonFx()
        refresh()
    end
    C5.beginPlay(g, 0.9)
end

-- Bossspiel (nur im Flug, mit Einladung)
local function startBoss(key)
    TZ()
    local b = BOSS[key]
    if not b then return end
    local n = (b.dim == 4) and HAND_MAX or HAND
    local blue, pile = playerHand(n)
    local red = bossHand(b, n)
    local redStart = {}
    for i, v in ipairs(red) do redStart[i] = v end
    local redHolo = {}
    for _, id in ipairs(redStart) do if math.random() < 0.15 then redHolo[id] = true end end
    local legend = addLegend(red, 0.06)
    local rules, open = makeRules(b.rules, false)
    local g = { board = {}, hand = { blue = blue, red = red }, redStart = redStart, redHolo = redHolo,
        wirtKey = "farley", boss = key, rules = rules, open = open, ruleList = b.rules,
        elem = rollElements(b.dim), dim = b.dim, legend = legend, smart = 1, pile = pile,
        ranked = true, turn = (rnd(2) == 1) and "blue" or "red" }
    C5.prepTalents(g)
    launch(g, function(gg)
        setFace(win.pBlue, "player")
        win.nBlue:SetText("DU")
        setFace(win.pRed, nil, b.icon)
        gg.wirt = b.name
        win.nRed:SetText(b.name:upper())
    end)
    -- Auftritt: Porträt fährt groß ein, goldener Schimmer, eigener Ton
    win.appear({ npc = b.npc, icon = b.icon, title = b.name:upper(),
        sub = ("%s · %s · Feld %d×%d"):format(b.inst, rulesName(g), b.dim, b.dim) })
    C5.beginPlay(g, 3.2)
end

-- Einladung: Spiel in einer Instanz öffnen. Erkennung über die Instanz-ID, sonst über den Namen.
local function instanceBoss()
    if not (IsInInstance and IsInInstance()) or not GetInstanceInfo then return nil end
    local name, _, _, _, _, _, _, id = GetInstanceInfo()
    if issecretvalue and (issecretvalue(name) or issecretvalue(id)) then return nil end
    for _, b in ipairs(BOSSES) do
        for _, i in ipairs(b.ids) do if i == id then return b, name, id end end
    end
    local low = type(name) == "string" and name:lower() or ""
    for _, b in ipairs(BOSSES) do
        for _, n in ipairs(b.names) do if low:find(n, 1, true) then return b, name, id end end
    end
    return nil, name, id
end

local function checkInvite()
    local b = instanceBoss()
    if not b then return end
    TZ()
    local st = db.tzBoss[b.key] or {}
    db.tzBoss[b.key] = st
    if db.rareInvites[b.key] then
        if game and win then game.say = ("%s erwartet dich schon – im nächsten Flug unter HERAUSFORDERN."):format(b.name); refresh() end
        return
    end
    -- höchstens eine neue Einladung pro Boss und Tag („Ruf eilt voraus“ Rang 3: zwei)
    db.rareInviteN = db.rareInviteN or {}
    local perDay = (C5.talent("ruf") >= 3) and 2 or 1
    if db.rareInviteDay[b.key] == tzDay() and (db.rareInviteN[b.key] or 1) >= perDay then return end
    db.rareInviteN[b.key] = (db.rareInviteDay[b.key] == tzDay()) and ((db.rareInviteN[b.key] or 1) + 1) or 1
    db.rareInvites[b.key] = time()
    db.rareInviteDay[b.key] = tzDay()
    st.seen = true
    local text = ("%s hat von dir gehört. %s erwartet dich im nächsten Flug."):format(b.name, b.she and "Sie" or "Er")
    print("|cffffd100Tavernenzauber:|r " .. text)
    if win and win:IsShown() then
        win.appear({ seal = true, icon = b.icon, title = "EINLADUNG", sub = text })
        if game then game.say = text .. " (HERAUSFORDERN, 7 Tage gültig)"; refresh() end
    end
end

showBossPick = function()
    TZ()
    local list = {}
    for key, t in pairs(db.rareInvites) do list[#list + 1] = { key = key, t = t } end
    if #list == 0 then return false end
    table.sort(list, function(a, b) return a.t > b.t end)
    local bp = win.bossPick
    local fly = flying()
    bp.sub:SetText(fly and "Wen forderst du heraus?" or "|cffff9933Bosse nur im Flug – am Boden geht nur das Spieler-Duell.|r")
    for i, row in ipairs(bp.rows) do
        local e = list[i]
        if e then
            local b = BOSS[e.key]
            row.icon:SetTexture(I .. b.icon); row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            row.icon:SetDesaturated(not fly)
            row.name:SetText(b.name)
            local left = math.max(1, math.ceil((C5.inviteDays() * 86400 - (time() - e.t)) / 86400))
            row.info:SetText(("%s · %s · Feld %d×%d · %s · noch %d Tag(e)"):format(b.inst,
                rulesName({ ruleList = b.rules }), b.dim, b.dim, b.theme, left))
            row:SetScript("OnClick", function()
                if not flying() then
                    bp.sub:SetText("|cffff9933Erst im Flug – dann wartet " .. b.name .. " auf dich.|r")
                    return
                end
                local g0 = game
                if g0 and not g0.over then
                    local mine = 0
                    for _ in pairs(g0.hand.blue) do mine = mine + 1 end
                    if g0.pvp or mine < (g0.handN or HAND) then
                        bp.sub:SetText("|cffff9933Erst das laufende Duell beenden (oder aufgeben).|r")
                        return
                    end
                end
                bp:Hide()
                startBoss(e.key)
            end)
            row:Show()
        else
            row:Hide()
        end
    end
    bp:Show()
    return true
end

-- Knopf links unten: Aufgeben (im Flug begrenzt, zählt als Niederlage) / Weiter / Neues Duell
onNewButton = function()
    local g = game
    if not g or g.over then
        if g and g.picking then return end
        newGame()
        return
    end
    if g.pvp then
        -- Spieler-Duell aufgeben
        g.pvp.result = "l"
        if g.pvp.resign then g.pvp.resign() end
        finish(g)
        return
    end
    if g.ranked then
        local fr = flightRec()
        if fr then
            if fr.r >= restartsAllowed(fr) then
                g.say = "Keine Neustarts mehr in diesem Flug – spiel die Runde zu Ende."
                refresh()
                return
            end
            fr.r = fr.r + 1
        end
        if g.boss then
            -- Boss aufgeben: Niederlage, Einladung verbraucht
            db.rareInvites[g.boss] = nil
            local st = db.tzBoss[g.boss] or {}
            db.tzBoss[g.boss] = st
            st.lost, st.seen = (st.lost or 0) + 1, true
        else
            db.duellLosses = (db.duellLosses or 0) + 1
            db.duellSkill = math.max(0, (db.duellSkill or 0.3) - 0.1)
        end
        snd("IG_QUEST_FAILED")
    end
    newGame()
end

local function open()
    TZ()
    db.last = "duell"
    if win and game and game.pvp then
        win:Show(); refresh()          -- Spieler-Duell (auch beendet) stehen lassen
    elseif not win or not game or game.over then
        newGame()
    elseif not game.ranked and flying() then
        newGame()                     -- Übungsrunde vom Boden: im Flug frisch mit Beute
    else
        win:Show(); refresh()
    end
    -- in einer Instanz: Einladung des Bosses (Fehler dürfen das Öffnen nicht stören)
    local ok, err = pcall(checkInvite)
    if not ok then report(err) end
end

-- /tavernenzauber ort: Instanzname + ID, damit falsche IDs gemeldet werden können
local function showPlace()
    local inInst, kind = false, nil
    if IsInInstance then inInst, kind = IsInInstance() end
    if not inInst then
        print("|cffffd100Tavernenzauber:|r Du bist in keiner Instanz.")
        return
    end
    local b, name, id = instanceBoss()
    print(("|cffffd100Tavernenzauber:|r Instanz „%s“ · ID %s · Typ %s · Boss: %s"):format(tostring(name), tostring(id),
        tostring(kind), b and b.name or "|cffff6060keiner zugeordnet|r"))
end

---------------------------------------------------------------------------
-- Spieler-Duell: zwei Spieler mit dem Addon, Nachrichten per Addon-Flüstern
--   INV;ver;nonce  →  ACC;nonce;hand  (oder DEC;nonce;grund)
--   GO;nonce;handHerausforderer;handGast;regel;elemente;wer   →  beide spielen
--   MV;nonce;nr;platz;feld · RES;nonce (aufgegeben)
-- Jede Seite sieht sich selbst blau. Platz = Nummer in der Hand des Absenders.
---------------------------------------------------------------------------
local function say(m) print("|cffffd100Tavernenzauber:|r " .. m) end
local PREFIX, PVER = "TZDuell", 1
local pv = {}                                 -- pv.out = offene Herausforderung, pv.inc = erhaltene
local PVP_RULES = { "offen", "gleich", "kette", "sturz", "verdeckt" }

local function plain(name)
    if not name or (issecretvalue and issecretvalue(name)) then return nil end
    return Ambiguate and Ambiguate(name, "none") or name
end
local function sendTo(to, ...)
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
    C_ChatInfo.SendAddonMessage(PREFIX, table.concat({ ... }, ";"), "WHISPER", to)
end
local function encHand(ids, holo)
    local t = {}
    for i = 1, HAND do
        local id = ids[i]
        if id then t[#t + 1] = id .. ((holo and holo[id]) and "h" or "") end
    end
    return table.concat(t, ",")
end
local function decHand(s)
    local ids, holo = {}, {}
    for part in (s or ""):gmatch("[^,]+") do
        local id, h = part:match("^(%d+)(h?)$")
        id = tonumber(id)
        if not id or not CARDS[id] or #ids >= HAND then return nil end
        ids[#ids + 1] = id
        if h == "h" then holo[id] = true end
    end
    if #ids == 0 then return nil end
    return ids, holo
end
local function encElem(elem)
    local t = {}
    for k = 1, CELLS do if elem[k] then t[#t + 1] = k .. elem[k]:sub(1, 2) end end
    return table.concat(t, ",")
end
local function decElem(s)
    local e, map = {}, { fe = "feuer", fr = "frost", na = "natur" }
    for k, el in (s or ""):gmatch("(%d)(%a%a)") do
        k = tonumber(k)
        if k and k >= 1 and k <= 9 and map[el] then e[k] = map[el] end
    end
    return e
end
local function pvpSay(text)
    if game and win and win:IsShown() then game.say = text; refresh() end
    say(text)
end

-- Spiel aufbauen (beide Seiten gleich, nur blau/rot getauscht)
local function startPvp(o)
    TZ()
    local g = { board = {}, hand = { blue = o.mine, red = o.theirs }, redStart = {}, redHolo = o.theirHolo,
        blueHolo = o.myHolo, wirtKey = "farley", ruleList = { o.rule }, elem = o.elem, dim = 3,
        ranked = false, turn = o.iStart and "blue" or "red", wirt = o.foeShort }
    g.rules, g.open = makeRules(g.ruleList, true)
    setDim(3)
    local nr = 0
    g.pvp = {
        foe = o.foe, nonce = o.nonce,
        send = function(slot, k) nr = nr + 1; sendTo(o.foe, "MV", o.nonce, nr, slot, k) end,
        resign = function() sendTo(o.foe, "RES", o.nonce) end,
    }
    game = g
    if not win then build() end
    win.onHandClick = safe(handClick)
    win:Show()
    win.reward:Hide()
    win.layout(3)
    win.bossPick:Hide()
    win.pRed.ring:SetVertexColor(0.6 + 0.4 * RED[1], 0.6 + 0.4 * RED[2], 0.6 + 0.4 * RED[3])
    if win.coll and win.coll:IsShown() then mod_toggleColl() end
    if win.rules and win.rules:IsShown() then mod_toggleRules() end
    -- Gesichter
    setFace(win.pBlue, "player")
    win.nBlue:SetText("DU")
    local tn = UnitExists("target") and UnitIsPlayer("target") and plain(GetUnitName and GetUnitName("target", true) or UnitName("target"))
    if tn and tn == o.foeShort then setFace(win.pRed, "target")
    else setFace(win.pRed, nil, "Achievement_PVP_A_01") end
    win.nRed:SetText(o.foeShort:upper())
    g.say = (g.turn == "blue" and "Spieler-Duell gegen %s – du fängst an." or "Spieler-Duell gegen %s – %s fängt an.")
        :format(o.foeShort, o.foeShort) .. (" Regel |cffffffff%s|r: %s"):format(rulesName(g), rulesHelp(g))
    refresh()
    flash("DUELL!", ORANGE)
    snd("READY_CHECK")
end

pvpChallenge = function(name)
    TZ()
    if game and game.pvp and not game.over then pvpSay("Erst das laufende Spieler-Duell beenden.") return end
    if not name or name == "" then
        if UnitExists("target") and UnitIsPlayer("target") and not UnitIsUnit("target", "player") then
            name = GetUnitName and GetUnitName("target", true) or UnitName("target")
        end
    end
    name = plain(name)
    if not name or name == "" then
        pvpSay("Nimm einen Spieler ins Ziel (oder /tavernenzauber duell <Name>).")
        return
    end
    local nonce = tostring(math.random(100000, 999999))
    pv.out = { to = name, nonce = nonce }
    sendTo(name, "INV", PVER, nonce)
    pvpSay(("Herausforderung an %s geschickt … (beide brauchen Greifzeit – Rätsel)"):format(name))
    C_Timer.After(45, function()
        if pv.out and pv.out.nonce == nonce then
            pv.out = nil
            pvpSay(("%s antwortet nicht – vielleicht fehlt das Addon oder es ist zu alt."):format(name))
        end
    end)
end

local function acceptInvite()
    local inc = pv.inc
    if not inc then return end
    TZ()
    local mine = playerHand()
    inc.hand = mine
    sendTo(inc.from, "ACC", inc.nonce, encHand(mine, tz.holo))
    C_Timer.After(30, function() if pv.inc == inc then pv.inc = nil end end)
    say("Angenommen – warte auf " .. inc.short .. " …")
end
local function declineInvite(why)
    local inc = pv.inc
    if not inc then return end
    pv.inc = nil
    sendTo(inc.from, "DEC", inc.nonce, why or "nein")
end
if StaticPopupDialogs then
    StaticPopupDialogs.TAVERNENZAUBER_DUELL = {
        text = "|cffffd100Tavernenzauber|r\n\n%s fordert dich zum Kartenduell heraus!",
        button1 = "Annehmen", button2 = "Ablehnen",
        OnAccept = function() acceptInvite() end,
        OnCancel = function(_, _, reason) declineInvite(reason == "timeout" and "zeit" or "nein") end,
        timeout = 40, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }
end

local function onAddonMsg(text, from)
    local short = plain(from)
    if not short then return end
    local f = {}
    for part in (text .. ";"):gmatch("([^;]*);") do f[#f + 1] = part end
    local cmd, nonce = f[1], f[3]
    if cmd == "INV" then
        nonce = f[3]
        if tonumber(f[2]) ~= PVER then sendTo(from, "DEC", nonce, "version") return end
        if (game and game.pvp and not game.over) or pv.inc then sendTo(from, "DEC", nonce, "besetzt") return end
        pv.inc = { from = from, short = short, nonce = nonce }
        if StaticPopup_Show then StaticPopup_Show("TAVERNENZAUBER_DUELL", short)
        else acceptInvite() end
        snd("READY_CHECK")
        return
    end
    nonce = f[2]
    if cmd == "ACC" and pv.out and pv.out.nonce == nonce and pv.out.to == short then
        pv.out = nil
        local theirs, theirHolo = decHand(f[3])
        if not theirs then return end
        TZ()
        local mine = playerHand()
        local rule = PVP_RULES[rnd(#PVP_RULES)]
        local elem, free = {}, { 1, 2, 3, 4, 5, 6, 7, 8, 9 }
        for _ = 1, rnd(2) do elem[table.remove(free, rnd(#free))] = ELEM_KEYS[rnd(#ELEM_KEYS)] end
        local iStart = rnd(2) == 1
        sendTo(from, "GO", nonce, encHand(mine, tz.holo), f[3], rule, encElem(elem), iStart and "h" or "g")
        local myHolo = {}
        for _, id in ipairs(mine) do if tz.holo[id] then myHolo[id] = true end end
        startPvp({ foe = from, foeShort = short, nonce = nonce, mine = mine, myHolo = myHolo,
            theirs = theirs, theirHolo = theirHolo, rule = rule, elem = elem, iStart = iStart })
    elseif cmd == "DEC" and pv.out and pv.out.nonce == nonce then
        pv.out = nil
        local why = ({ version = "hat eine andere Addon-Version", besetzt = "spielt gerade schon",
            zeit = "hat nicht reagiert" })[f[3]] or "lehnt ab"
        pvpSay(("%s %s."):format(short, why))
    elseif cmd == "GO" and pv.inc and pv.inc.nonce == nonce and pv.inc.short == short then
        local inc = pv.inc
        pv.inc = nil
        local theirs, theirHolo = decHand(f[3])
        local mine, myHolo = decHand(f[4])
        if not (theirs and mine) or not RULES_INFO[f[5]] then return end
        startPvp({ foe = from, foeShort = short, nonce = nonce, mine = mine, myHolo = myHolo,
            theirs = theirs, theirHolo = theirHolo, rule = f[5], elem = decElem(f[6]), iStart = f[7] == "g" })
    elseif (cmd == "MV" or cmd == "RES") and game and game.pvp and not game.over
        and game.pvp.nonce == nonce and plain(game.pvp.foe) == short then
        local g = game
        if cmd == "RES" then
            g.pvp.result = "w"
            finish(g)
            return
        end
        local slot, k = tonumber(f[4]), tonumber(f[5])
        local id = slot and g.hand.red[slot]
        local ok = g.turn == "red" and id and k and k >= 1 and k <= 9
        if ok and id == CTHUN then
            ok = false
            for _, q in ipairs(summonCells(g, "red")) do if q == k then ok = true end end
            ok = ok and canSummon(g, "red")
        elseif ok then
            ok = not g.board[k]
        end
        if not ok then
            g.pvp.result = "d"
            g.over = true
            pvpSay("Die Züge passen nicht mehr zusammen – Duell abgebrochen (zählt nicht).")
            return
        end
        doMove("red", slot, k)
    end
end

do
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("CHAT_MSG_ADDON")
    ev:SetScript("OnEvent", function(_, _, prefix, text, _, from)
        if prefix == PREFIX and type(text) == "string" then onAddonMsg(text, from) end
    end)
end

-- Prüfansicht für die 3D-Figuren der Holo-Karten: /tavernenzauber modelle
local modelWin
local function showModels()
    if modelWin and modelWin:IsShown() then modelWin:Hide() return end
    local ids = {}
    for id, c in ipairs(CARDS) do if hasFigure(c) then ids[#ids + 1] = id end end
    local COLS, S = 6, 100
    local rows = math.ceil(#ids / COLS)
    local f = CreateFrame("Frame", "GreifzeitDuellModelle", UIParent, "BackdropTemplate")
    f:SetSize(COLS * (S + 8) + 16, rows * (S + 22) + 44)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
    f:SetBackdropColor(0.05, 0.03, 0.02, 0.97)
    f:SetBackdropBorderColor(YELL[1], YELL[2], YELL[3], 1)
    f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
    local head = txt(f, 14, YELL, "THICKOUTLINE"); head:SetPoint("TOP", 0, -10)
    head:SetText("Holo-Figuren prüfen – passt jede zur Karte?")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", -2, -2)
    for i, id in ipairs(ids) do
        local r, c = math.floor((i - 1) / COLS), (i - 1) % COLS
        local m = CreateFrame("PlayerModel", nil, f)
        m:SetSize(S, S)
        m:SetPoint("TOPLEFT", 12 + c * (S + 8), -36 - r * (S + 22))
        loadFigure(m, CARDS[id])
        m:SetFacing(0.5)
        local t = txt(f, 10, { 1, 1, 1 })
        t:SetPoint("TOP", m, "BOTTOM", 0, -2)
        t:SetText(("%s (%s)"):format(CARDS[id][1], CARDS[id].display and ("Modell " .. CARDS[id].display) or ("NPC " .. CARDS[id].npc)))
    end
    f:Show()
    modelWin = f
end

GreifzeitRaetsel = GreifzeitRaetsel or { open = {} }
GreifzeitRaetsel.open.duell = open
SLASH_TAVERNENZAUBER1 = "/tavernenzauber"
SlashCmdList = SlashCmdList or {}

-- Karte zu einem Namen (genau, sonst eindeutiger Teil des Namens)
local function findCard(name)
    local q = name:lower():match("^%s*(.-)%s*$")
    local hits = {}
    for id, c in ipairs(CARDS) do
        local n = c[1]:lower()
        if n == q then return id end
        if n:find(q, 1, true) then hits[#hits + 1] = id end
    end
    if #hits == 1 then return hits[1] end
    return nil, hits
end

-- /tavernenzauber modell <Karte>: Modell vom aktuellen Ziel übernehmen und speichern
local probe
local function capture(arg)
    TZ()
    local name = arg:match("^(.-)%s+%-%s*$")
    local remove = name ~= nil
    name = name or arg
    local id, hits = findCard(name)
    if not id then
        if hits and #hits > 1 then
            local t = {}
            for _, h in ipairs(hits) do t[#t + 1] = CARDS[h][1] end
            say("Mehrere Karten passen: " .. table.concat(t, ", "))
        else
            say("Keine Karte „" .. name .. "“. Liste: /tavernenzauber ohne")
        end
        return
    end
    local c = CARDS[id]
    if remove then
        db.tzModels[id] = nil
        say("Gespeichertes Modell für „" .. c[1] .. "“ entfernt (gilt nach /reload).")
        return
    end
    if not UnitExists("target") or UnitIsPlayer("target") then
        say("Erst die passende Kreatur ins Ziel nehmen, dann: /tavernenzauber modell " .. c[1])
        return
    end
    if not probe then
        probe = CreateFrame("PlayerModel", nil, UIParent)
        probe:SetSize(2, 2)
        probe:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", -20, -20)
        probe:SetAlpha(0)
    end
    probe:Show()
    probe:SetUnit("target")
    local disp = probe.GetDisplayInfo and probe:GetDisplayInfo()
    if issecretvalue and issecretvalue(disp) then disp = nil end
    if type(disp) ~= "number" or disp <= 0 then disp = nil end
    local npc
    local guid = UnitGUID("target")
    if guid and not (issecretvalue and issecretvalue(guid)) then
        npc = tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
    end
    probe:Hide()
    if not (disp or npc) then
        say("Konnte vom Ziel kein Modell lesen.")
        return
    end
    db.tzModels[id] = { display = disp, npc = npc }
    c.display, c.npc, c.userModel = disp, npc or c.npc, true
    c.noModel, c.rev = nil, (c.rev or 0) + 1
    say(("Figur für „%s“ gespeichert (%s%s). Zeigt sich bei Holo-Karten; prüfen: /tavernenzauber modelle")
        :format(c[1], disp and ("Modell " .. disp) or "", npc and ((disp and ", " or "") .. "NPC " .. npc) or ""))
    if refresh then refresh() end
end

-- /tavernenzauber ohne: alle Karten ohne Figur (Name – Familie)
local function listMissing()
    TZ()
    local n = 0
    for id, c in ipairs(CARDS) do
        if not hasFigure(c) then
            n = n + 1
            print(("  %d. %s – %s (%s)"):format(id, c[1], FAM_NAME[c.family], RAR_NAME[c.rarity]))
        end
    end
    say(n .. " Karten ohne Figur. Nachtragen: Kreatur ins Ziel, dann /tavernenzauber modell <Karte>")
end

-- Paket 5: Testbefehle (ändern nichts am Spielstand)
function C5.testCmd(arg)
    TZ()
    local what, n = (arg or ""):match("^(%S*)%s*(%d*)")
    n = math.min(100000, tonumber(n) or 10000)
    if what == "booster" or what == "klein" or what == "gross" or what == "groß" then
        local kind = (what == "gross" or what == "groß") and "big" or "small"
        local cnt, total = { 0, 0, 0, 0, 0, 0 }, 0
        for _ = 1, n do
            for _, e in ipairs(C5.boosterContent(kind)) do cnt[CARDS[e.id].rarity] = cnt[CARDS[e.id].rarity] + 1; total = total + 1 end
        end
        local t = {}
        for r = 1, 5 do t[#t + 1] = ("%s %.2f %%"):format(RAR_NAME[r], 100 * cnt[r] / total) end
        say(("%d %s Booster (%d Karten): %s · Preis jetzt %d"):format(n, kind == "big" and "große" or "kleine", total,
            table.concat(t, " · "), C5.price(kind == "big" and SPL.big or SPL.small)))
    elseif what == "legendär" or what == "legendaer" or what == "legende" then
        local c, hit = C5.wirtLegendChance(), 0
        for _ = 1, n do if addLegend({ 1, 2, 3 }, c) then hit = hit + 1 end end
        say(("Wirt im Flug: Chance %.1f %% (Legendärer Duft Rang %d) – Probe: %d von %d Spielen"):format(100 * c,
            C5.talent("duft"), hit, n))
    elseif what == "xp" then
        say(("Stufe %d · %d / %d XP · freie Punkte %d · Splitter %d"):format(tz.level, tz.xp,
            C5.xpNeed(tz.level), C5.pointsFree(), tz.splinters))
    else
        say("/tavernenzauber test booster [anzahl] · test groß [anzahl] · test legendär [anzahl] · test xp")
    end
end

SlashCmdList.TAVERNENZAUBER = function(msg)
    msg = msg or ""
    local low = msg:lower()
    if low:find("^%s*test") then C5.testCmd(msg:match("^%s*%S+%s*(.*)$"))
    elseif low:find("^%s*modelle") then showModels()
    elseif low:find("^%s*modell%s+") then capture(msg:match("^%s*%S+%s+(.+)$"))
    elseif low:find("^%s*ohne") then listMissing()
    elseif low:find("^%s*ort") then showPlace()
    elseif low:find("^%s*wild") then
        TZ(); db.tzWild = not db.tzWild or nil
        say("Wilde Regeln: " .. (db.tzWild and "AN (1–2 zufällige Regeln je Spiel, +20 Splitter pro Sieg)" or "AUS (Grundregeln)"))
    elseif low:find("^%s*duell") then pvpChallenge(msg:match("^%s*%S+%s+(%S+)"))
    elseif low:find("^%s*tutorial") or low:find("^%s*anleitung") then
        if GreifzeitRaetsel.duellTutorial then GreifzeitRaetsel.duellTutorial() end
    elseif low:find("^%s*hilfe") then
        say("/tavernenzauber – Spiel · modelle – Figuren prüfen · modell <Karte> – Figur vom Ziel übernehmen"
            .. " (modell <Karte> - = entfernen) · ohne – Karten ohne Figur · duell <Name> – Spieler herausfordern"
            .. " · anleitung – Comic-Anleitung · wild – Wilde Regeln an/aus · ort – Instanzname und ID")
    else open() end
end
-- für die Tests
GreifzeitRaetsel.duellTest = {
    CARDS = CARDS, PAIRS = PAIRS, WIRTE = WIRTE, START = START, resolve = resolve, effValue = effValue,
    aiMove = aiMove, TZ = TZ, grant = grant, wirtHand = wirtHand, flightRec = flightRec,
    restartsAllowed = restartsAllowed, onNewButton = onNewButton,
    game = function() return game end, finish = finish, place = function(k) place(k) end,
    doMove = function(...) return doMove(...) end, handClick = handClick, summonCells = summonCells,
    canMove = canMove, HAND = HAND, CTHUN = CTHUN, QIRAJI = QIRAJI, PAIR_OF = PAIR_OF,
    BOSSES = BOSSES, BOSS = BOSS, startBoss = startBoss, checkInvite = checkInvite, showBossPick = function() return showBossPick() end,
    setDim = setDim, dim = function() return DIM, CELLS end, grantLegend = grantLegend, dayText = dayText, tzDay = tzDay,
    LEGEND_BUY = LEGEND_BUY, LEGEND_RANDOM = LEGEND_RANDOM, VET_GIFT = VET_GIFT, open = function() open() end,
    neighbor = neighbor, makeRules = makeRules, playerHand = playerHand, bossHand = bossHand,
    win = function() return win end, C5 = C5, SPL = SPL, activeDeck = function() return C5.activeDeck() end,
}
-- für die Comic-Anleitung (DuellTutorial.lua)
GreifzeitRaetsel.duellCore = {
    cardFrame = cardFrame, paint = paint, txt = txt, snd = snd, CARDS = CARDS, MEDIA = MEDIA,
    CTHUN = CTHUN, BLUE = BLUE, RED = RED, YELL = YELL, CYAN = CYAN, PINK = PINK, ORANGE = ORANGE,
    win = function() return win end, db = function() TZ(); return db end,
    open = function() open() end,
}
-- für andere Rätsel (Grabräuber): Splitter und Ahn'Qiraj-Karten gutschreiben
GreifzeitRaetsel.tavern = {
    splinters = function(n)
        TZ()
        tz.splinters = tz.splinters + (tonumber(n) or 0)
    end,
    -- zufällige fehlende Ahn'Qiraj-Karte als Holo; alle da → Holo-Aufwertung, sonst 2000 Splitter
    qirajiHolo = function()
        TZ()
        local miss, plain = {}, {}
        for _, id in ipairs(QIRAJI) do
            if not tz.cards[id] then miss[#miss + 1] = id elseif not tz.holo[id] then plain[#plain + 1] = id end
        end
        local list = #miss > 0 and miss or plain
        if #list == 0 then
            tz.splinters = tz.splinters + 2000
            return nil, 2000
        end
        local id = list[math.random(#list)]
        tz.cards[id], tz.holo[id] = true, true
        return CARDS[id][1]
    end,
}
