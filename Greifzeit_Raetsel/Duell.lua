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
local HAND = 7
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

-- 10 Starterkarten: grau/grün, gemischte Familien
local START = { 2, 11, 21, 32, 41, 51, 4, 24, 35, 54 }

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
    if not db.duell2 then
        local veteran = type(db.duellDeck) == "table" and #db.duellDeck > 0
        db.tz = { cards = {}, holo = {}, splinters = 0, day = "", dayNew = 0, hand = {} }
        for _, id in ipairs(START) do db.tz.cards[id] = true end
        if veteran then
            db.tz.cards[VET] = true
            db.tz.holo[VET] = true
            db.tz.veteranNew = true
            db.tz.veteran = true
        end
        db.tzQiraji = true
        db.duellDeck, db.duellHand, db.duellHolo = nil, nil, nil
        db.duellWins, db.duellLosses, db.duellSkill = 0, 0, 0.3
        db.duellRulesSeen = nil
        db.duell2 = true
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
    local today = Kit.today()
    if tz.day ~= today then tz.day, tz.dayNew = today, 0 end
    -- C'Thun kommt von selbst, sobald alle 9 Ahn'Qiraj-Karten da sind
    if not tz.cards[CTHUN] then
        local all = true
        for _, id in ipairs(QIRAJI) do if not tz.cards[id] then all = false end end
        if all then tz.cards[CTHUN] = true; tz.whisper = true end
    end
    return tz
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
    local r, c = math.floor((k - 1) / 3), (k - 1) % 3
    if d == 1 then r = r - 1 elseif d == 2 then c = c + 1 elseif d == 3 then r = r + 1 else c = c - 1 end
    if r < 0 or r > 2 or c < 0 or c > 2 then return nil end
    return r * 3 + c + 1
end
local OPP = { 3, 4, 1, 2 }
-- Diagonalen: Versatz und die zwei Kanten, die zur Ecke zeigen
local DIAG = { { -1, 1, 1, 2 }, { 1, 1, 3, 2 }, { 1, -1, 3, 4 }, { -1, -1, 1, 4 } }
local function diag(k, i)
    local r, c = math.floor((k - 1) / 3) + DIAG[i][1], (k - 1) % 3 + DIAG[i][2]
    if r < 0 or r > 2 or c < 0 or c > 2 then return nil end
    return r * 3 + c + 1
end
local function adjacent(a, b) for d = 1, 4 do if neighbor(a, d) == b then return true end end return false end

local function owns(side, id)
    if side == "red" then return true end
    return tz and tz.cards[id] and true or false
end

-- Paar aktiv für side? Liefert true und die beiden Felder
local function pairActive(board, side, p)
    local ka, kb
    for k = 1, 9 do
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

local function beats(a, b, rule) if rule == "sturz" then return a >= b end return a > b end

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
        if o and o.owner ~= side and beats(effValue(g, board, k, d), effValue(g, board, n, OPP[d]), g.rule) then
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
    if g.rule == "gleich" then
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
    if g.rule == "kette" then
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
    for k = 1, 9 do
        local c = g.board[k]
        if c then if c.owner == "blue" then b = b + 1 else r = r + 1 end end
    end
    for _ in pairs(g.hand.blue) do b = b + 1 end
    for _ in pairs(g.hand.red) do r = r + 1 end
    return b, r
end
local function boardFull(g) for k = 1, 9 do if not g.board[k] then return false end end return true end

local function copyBoard(board)
    local o = {}
    for k = 1, 9 do
        local c = board[k]
        if c then o[k] = { id = c.id, owner = c.owner, holo = c.holo, mod = c.mod } end
    end
    return o
end

-- C'Thun: Felder mit eigenen Ahn'Qiraj-Karten (Beschwörung braucht 3, einmal pro Spiel)
local function summonCells(g, side)
    local list = {}
    if g.summoned and g.summoned[side] then return list end
    for k = 1, 9 do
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
    for q = 1, 9 do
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
    for k = 1, 9 do if g.board[k] and g.board[k].owner == side then before = before + 1 end end
    -- Beschwörung verhindern: hat der Gegner C'Thun in der Hand und schon 2+ Ahn'Qiraj liegen,
    -- sind seine Ahn'Qiraj-Karten besonders lohnende Ziele
    local foe = (side == "red") and "blue" or "red"
    local foeQ = {}
    if hasCThun(g, foe) and not (g.summoned and g.summoned[foe]) then
        local cells = summonCells(g, foe)
        if #cells >= 2 then for _, k in ipairs(cells) do foeQ[k] = true end end
    end
    for slot, id in pairs(g.hand[side]) do
        for k = 1, 9 do
            if not g.board[k] and id ~= CTHUN then
                local b2 = copyBoard(g.board)
                b2[k] = { id = id, owner = side, mod = 0 }
                resolve(g, b2, k, side, function() return 1 end)
                local mine = 0
                for q = 1, 9 do if b2[q] and b2[q].owner == side then mine = mine + 1 end end
                local gain = mine - before - 1
                local exposed = 0
                for d = 1, 4 do
                    local n = neighbor(k, d)
                    if n and not b2[n] then exposed = exposed + (10 - effValue(g, b2, k, d)) end
                end
                -- der Wirt ist kein Großmeister: etwas Zufall im Urteil
                local sc = gain * 100 - exposed - power(id) * 0.5 + rnd(25)
                for q in pairs(foeQ) do if b2[q] and b2[q].owner == side then sc = sc + 60 end end
                moves[#moves + 1] = { slot = slot, k = k, sc = sc }
            end
        end
    end
    if #moves == 0 then return end
    table.sort(moves, function(a, b) return a.sc > b.sc end)
    -- der Wirt spielt nur manchmal den besten Zug; wie oft, hängt von der Schwierigkeit ab
    local smart = 0.45 + 0.5 * ((db and db.duellSkill) or 0.3)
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
    f.seal:SetShown(id == VET and tz and tz.veteran and true or false)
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
local mod_toggleColl, mod_toggleRules, pvpChallenge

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
    local cut = (1 - (H - 6) / (W - 6)) / 2
    table_:SetTexCoord(0, 1, cut, 1 - cut)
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

    -- Brett 3 × 3
    local S, G, BY = 140, 8, -78          -- Feld 140, Karte darin 132
    local bx = (W - (3 * S + 2 * G)) / 2
    win.cells = {}
    for k = 1, 9 do
        local r, c = math.floor((k - 1) / 3), (k - 1) % 3
        local slot = CreateFrame("Button", nil, win, "BackdropTemplate")
        slot:SetSize(S, S)
        slot:SetPoint("TOPLEFT", bx + c * (S + G), BY - r * (S + G))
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
    win.fx:SetPoint("CENTER", win, "TOP", 0, BY - (3 * S + 2 * G) / 2)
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
    win.banner:SetPoint("CENTER", win, "TOP", 0, BY - (3 * S + 2 * G) / 2)
    win.banner:Hide()
    win.bannerAg = win.banner:CreateAnimationGroup()
    local b1 = win.bannerAg:CreateAnimation("Alpha"); b1:SetFromAlpha(0); b1:SetToAlpha(1); b1:SetDuration(0.25)
    local b2 = win.bannerAg:CreateAnimation("Alpha"); b2:SetFromAlpha(1); b2:SetToAlpha(1); b2:SetDuration(1.6); b2:SetOrder(2)
    local b3 = win.bannerAg:CreateAnimation("Alpha"); b3:SetFromAlpha(1); b3:SetToAlpha(0); b3:SetDuration(0.5); b3:SetOrder(3)
    win.bannerAg:SetScript("OnFinished", function() win.banner:Hide() end)

    -- C'Thun: Felder zum Beschwören leuchten rot
    for k = 1, 9 do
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
    dark.eye:SetPoint("CENTER", win, "TOP", 0, BY - (3 * S + 2 * G) / 2)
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
        local inner = f.i > 4
        local row = inner and (f.i - 5) or (f.i - 1)
        local x = HX + (inner and (HS + HG) or 0) + (up and 6 or 0)
        local y = HY - row * (HS + HG) - (inner and (HS + HG) / 2 or 0)
        local s = f.side == "blue" and 1 or -1
        f:ClearAllPoints()
        f:SetPoint(f.side == "blue" and "TOPLEFT" or "TOPRIGHT", s * x, y)
        setLevel(f, base + f.i * 5 + (up and 60 or 0))
    end
    win.layHand = lay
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
    for i = 1, HAND do
        local hb = cardFrame(win, HS, true)
        hb.side, hb.i = "blue", i
        lay(hb)
        hb:SetScript("OnClick", function(self)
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
            for k = 1, 9 do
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
            if not id or not game.open then return end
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
    win.newBtn = btn("NEUES DUELL", -320, 146, GREEN, function() onNewButton() end)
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
    win.rulesBtn = btn("REGELN", -160, 146, YELL, function() mod_toggleRules() end)
    win.collBtn = btn("SAMMLUNG", 0, 146, PINK, function() mod_toggleColl() end)
    win.tutBtn = btn("ANLEITUNG", 160, 146, CYAN, function()
        if GreifzeitRaetsel.duellTutorial then GreifzeitRaetsel.duellTutorial()
        else
            -- neue Datei (DuellTutorial.lua) lädt WoW erst nach einem Neustart des Spiels
            print("|cffffd100Tavernenzauber:|r Die Anleitung ist noch nicht geladen – WoW einmal ganz beenden und neu starten (/reload reicht für neue Dateien nicht).")
        end
    end)
    win.pvpBtn = btn("HERAUSFORDERN", 320, 146, ORANGE, function() if pvpChallenge then pvpChallenge() end end)
    win.pvpBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Duell gegen einen Spieler")
        GameTooltip:AddLine("Spieler ins Ziel nehmen und klicken (oder /tavernenzauber duell <Name>). "
            .. "Beide brauchen Greifzeit – Rätsel. Ihr spielt mit euren eigenen Sammlungen, ohne Beute.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    win.pvpBtn:SetScript("OnLeave", GameTooltip_Hide)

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
end

---------------------------------------------------------------------------
-- Sammlung: 6 Familien × 10, darunter die Legendären und die Sonderkarte
---------------------------------------------------------------------------
local function inHand(id)
    for i, v in ipairs(tz.hand) do if v == id then return i end end
end

local function paintColl()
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
    local wins = db.duellWins or 0
    local cap = math.min(4, 2 + math.floor(wins / 5))
    local nextIn = 5 - wins % 5
    c.info:SetText(("|T" .. MEDIA .. "Sym_Splitter:14|t |cffffd100%d|r Splitter · Heute %d / 3 neue Karten · Siege %d · Wirt spielt bis |cff%s%s|r%s")
        :format(tz.splinters, tz.dayNew or 0, wins, RAR_HEX[cap], RAR_NAME[cap],
            cap < 4 and (" (nächste Stufe in " .. nextIn .. ")") or ""))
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
            f.sel:SetShown(h ~= nil)
            f.sel:SetColorTexture(BLUE[1], BLUE[2], BLUE[3], 0.25)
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
    c.hand:SetText(#tz.hand > 0
        and ("Feste Hand: %d / " .. HAND .. " (Rest wird gelost) – Rechtsklick: alle raus"):format(#tz.hand)
        or "Klick auf eine Karte: in deine feste Hand (bis " .. HAND .. "). Sonst wird gelost.")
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
            local card = CARDS[id]
            if b == "RightButton" then
                wipe(tz.hand)
            elseif not tz.cards[id] then
                if card.rarity == 5 and tz.splinters >= 40 then
                    tz.splinters = tz.splinters - 40
                    tz.cards[id] = true
                    snd("IG_QUEST_LIST_COMPLETE")
                end
            elseif IsShiftKeyDown() then
                if not tz.holo[id] and tz.splinters >= 10 then
                    tz.splinters = tz.splinters - 10
                    tz.holo[id] = true
                    snd("IG_QUEST_LIST_COMPLETE")
                end
            else
                local h = inHand(id)
                if h then table.remove(tz.hand, h)
                elseif #tz.hand < HAND then tz.hand[#tz.hand + 1] = id end
            end
            paintColl()
        end)
        f:SetScript("OnEnter", function(self)
            local card = CARDS[id]
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if tz.cards[id] then
                cardTooltip(id)
                GameTooltip:AddLine("Klick: in die feste Hand / heraus", 0.5, 1, 0.5)
                if not tz.holo[id] then
                    GameTooltip:AddLine(("Umschalt-Klick: zur Holo-Karte aufwerten (10 Splitter, du hast %d)")
                        :format(tz.splinters), 1, 0.82, 0.3, true)
                end
            elseif id == CTHUN then
                cardTooltip(id)
                local have = 0
                for _, q in ipairs(QIRAJI) do if tz.cards[q] then have = have + 1 end end
                GameTooltip:AddLine(("Besitze alle 9 Ahn'Qiraj-Karten (%d / 9) – dann beginnt das Flüstern …"):format(have),
                    1, 0.3, 0.35, true)
            elseif card.rarity == 5 then
                cardTooltip(id)
                GameTooltip:AddLine(("Freischalten: Klick für 40 Splitter (du hast %d)"):format(tz.splinters), 1, 0.82, 0.3, true)
                GameTooltip:AddLine("Legendäre gibt es nie als Beute.", 0.7, 0.7, 0.7, true)
            else
                GameTooltip:AddLine(("Noch nicht gesammelt (%s, %s)"):format(RAR_NAME[card.rarity], FAM_NAME[card.family]))
                GameTooltip:AddLine("Schlag im Flug einen Wirt, der diese Familie spielt.", 1, 1, 1, true)
            end
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", GameTooltip_Hide)
        c.cards[id] = f
    end
    c.hand = txt(c, 13, YELL); c.hand:SetPoint("BOTTOM", 0, 28)
    c.how = txt(c, 12, { 0.85, 0.8, 0.7 }, "")
    c.how:SetPoint("BOTTOM", 0, 8)
    c.how:SetText("Neue Karten: im Flug gewinnen » 1 aus 3 verdeckten Karten des Wirts. Doppelte » 4 Splitter.")
    c:Hide()
    win.coll = c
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
    "|cffffd100Hausregeln|r – jeder Wirt hat eine, sie steht unter dem Feld:",
    "•  |cffffffffGleich|r: Zwei oder mehr Kanten genau gleich wie die Nachbarn → diese drehen.",
    "•  |cffffffffKette|r: Gedrehte Karten drehen ihrerseits schwächere Nachbarn.",
    "•  |cffffffffSturz|r: Auch gleiche Werte drehen.    •  |cffffffffVerdeckt|r: Wirtshand verdeckt.",
    "|cffffd100Elementfelder|r: Feuer/Frost/Natur – passende Karte +1 auf alle Kanten, andere −1.",
    "|cffffd100Paare|r (Kettensymbol): beide besessen und beide auf dem Feld → Bonus (Tooltip).",
    "|cff338cffBlaue Karten|r: +1 an der Kante zu einer Karte gleicher Familie.",
    " ",
    "|cffffd100Beute – nur im Flug|r (am Boden ist es Übung)",
    "•  Sieg: Du ziehst 1 aus 3 verdeckten Karten des Wirts. Höchstens 3 neue Karten am Tag.",
    "•  Doppelte und alles über 3 am Tag: 4 Splitter. 10 Splitter: Karte wird Holo.",
    "•  40 Splitter: eine Legendäre freischalten (in der Sammlung).",
    "•  Neustarts pro Flug: 1, ab 2 Minuten Flugzeit 2. Aufgeben zählt als Niederlage.",
    "•  Nach jedem Duell kommt von selbst der nächste Gegner – passend zur Zone unter dir.",
    " ",
    "|cffffd100Stufen|r  |cff9e9e9egrau|r · |cff40d959grün|r · |cff338cffblau|r · |cffb861fflila|r · |cffff8c1alegendär|r · |cffcc264duralt|r",
    "Alle 5 Siege spielt der Wirt eine Stufe höher.",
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
    if win.coll and win.coll:IsShown() then mod_toggleColl() end
    local show = not win.rules:IsShown()
    win.rules:SetShown(show)
    win.rulesBtn.label:SetText(show and "ZURÜCK" or "REGELN")
end

mod_toggleColl = function()
    if not win.coll then buildColl() end
    if win.rules and win.rules:IsShown() then mod_toggleRules() end
    local show = not win.coll:IsShown()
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
    for k = 1, 9 do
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
        for i = 1, HAND do if h[i] then s[#s + 1] = i end end
        return s
    end
    local sb, sr = slots(game.hand.blue), slots(game.hand.red)
    local blueHolo = game.blueHolo or tz.holo
    for i = 1, HAND do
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
        paint(hr, rid, "red", not game.open, rid and game.redHolo[rid])
        if not rid then hr.hover = nil end
        win.layHand(hr)
    end
    -- Beschwörungsfelder
    local glow = {}
    if game.sel and game.hand.blue[game.sel] == CTHUN and game.turn == "blue" and not game.over then
        for _, k in ipairs(summonCells(game, "blue")) do glow[k] = true end
    end
    for k = 1, 9 do
        local gl = win.cells[k].glow
        if glow[k] then if not gl:IsShown() then gl:Show(); gl.ag:Play() end
        elseif gl:IsShown() then gl.ag:Stop(); gl:Hide() end
    end
    local ri = RULES_INFO[game.rule]
    local mode = game.ranked and "|cff7fff7fIM FLUG – mit Beute|r" or "|cffff9933ÜBUNG (am Boden) – keine Beute|r"
    local theme = WIRTE[game.wirtKey].theme
    if game.pvp then
        mode = "|cffffd100SPIELER-DUELL – ohne Beute|r"
        theme = (game.turn == "blue" and not game.over) and "|cff7fff7fdu bist dran|r"
            or (not game.over and ("|cffff6060" .. game.wirt .. " ist dran|r") or "vorbei")
    end
    win.rule:SetText(("Hausregel: |cffffffff%s|r · %s · %s"):format(ri[1], theme, mode))
    -- Schild der Hausregel (Verdeckt = Schild „Offen“ abgedunkelt mit Schloss)
    local sh = game.rule == "verdeckt" and "offen" or game.rule
    win.shield:SetTexture(MEDIA .. "Schild_" .. sh:sub(1, 1):upper() .. sh:sub(2))
    win.shield:SetVertexColor(game.rule == "verdeckt" and 0.45 or 1, game.rule == "verdeckt" and 0.45 or 1,
        game.rule == "verdeckt" and 0.45 or 1)
    win.shieldLock:SetShown(game.rule == "verdeckt")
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
            and not (win.coll and win.coll:IsShown()) and not (win.rules and win.rules:IsShown()) then
            newGame()
        end
    end)
end

-- Belohnung für Karte id (Beute aus der Wahl): neu (≤3 am Tag) oder 4 Splitter
local function grant(id, holo)
    if not tz.cards[id] and (tz.dayNew or 0) < 3 then
        tz.cards[id] = true
        tz.dayNew = (tz.dayNew or 0) + 1
        if holo then tz.holo[id] = true end
        return "new"
    end
    if holo and tz.cards[id] and not tz.holo[id] then
        tz.holo[id] = true
        return "holo"
    end
    tz.splinters = tz.splinters + 4
    return tz.cards[id] and "dup" or "cap"
end

local function showReward(g)
    local rw = win.reward
    g.picking = true
    local pool = {}
    for _, id in ipairs(g.redStart) do pool[#pool + 1] = id end
    local three = {}
    for i = 1, 3 do three[i] = table.remove(pool, rnd(#pool)) end
    rw.sub:SetText(("Heute schon %d / 3 neue Karten · Splitter: %d"):format(tz.dayNew or 0, tz.splinters))
    rw.res:SetText("")
    for i = 1, 3 do paint(rw.cards[i], three[i], "red", true) end
    rw.pick = function(i)
        rw.pick = nil
        local id = three[i]
        local holo = g.redHolo[id]
        local res = grant(id, holo)
        TZ()                                  -- C'Thun-Prüfung (alle 9 Ahn'Qiraj?)
        for j = 1, 3 do
            paint(rw.cards[j], three[j], nil, false, g.redHolo[three[j]])
            rw.cards[j]:SetAlpha(j == i and 1 or 0.4)
        end
        local name = CARDS[id][1]
        if res == "new" then
            rw.res:SetText(("Neu: %s„%s“!"):format(holo and "HOLO-Karte " or "", name))
            snd("IG_QUEST_LIST_COMPLETE")
        elseif res == "holo" then
            rw.res:SetText(("„%s“ ist bei dir jetzt HOLO!"):format(name))
            snd("IG_QUEST_LIST_COMPLETE")
        elseif res == "dup" then
            rw.res:SetText(("„%s“ hast du schon » |cffffd100+4 Splitter|r (%d)"):format(name, tz.splinters))
            snd("LOOT_WINDOW_COIN_SOUND")
        else
            rw.res:SetText(("3 neue Karten heute erreicht » |cffffd100+4 Splitter|r (%d)"):format(tz.splinters))
            snd("LOOT_WINDOW_COIN_SOUND")
        end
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
    if b > r then
        snd("UI_QUEST_ROLLING_FORWARD_01")
        if g.ranked then
            db.duellWins = (db.duellWins or 0) + 1
            db.duellSkill = math.min(1, (db.duellSkill or 0.3) + 0.08)
            g.say = "SIEG! Wähle eine der drei verdeckten Karten."
            g.picking = true
            refresh()
            banner("Banner_Sieg")
            C_Timer.After(1.8, function() if game == g then showReward(g) end end)
            return
        end
        g.say = "Sieg! (Übung – Beute gibt es nur im Flug.)"
        banner("Banner_Sieg")
    elseif b < r then
        snd("IG_QUEST_FAILED")
        if g.ranked then
            db.duellLosses = (db.duellLosses or 0) + 1
            db.duellSkill = math.max(0, (db.duellSkill or 0.3) - 0.1)
        end
        banner("Banner_Niederlage")
        g.say = "Der Wirt gewinnt. „Noch eine Runde? Geht aufs Haus.“"
    else
        g.say = "Unentschieden. Der Wirt poliert verlegen ein Glas."
        snd("IG_QUEST_LOG_ABANDON_QUEST")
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
    -- Holo-Figuren: Angriff beim Legen, Treffer bei den Umgedrehten
    C_Timer.After(0.05, function()
        if game ~= g or not win then return end
        playAnim(win.cells[k].card, ANIM_ATTACK, 1.4)
        for _, q in ipairs(info.flips) do playAnim(win.cells[q].card, ANIM_HIT, 1.0) end
    end)
    nextTurn(g, who)
end

-- Klick auf eine eigene Handkarte
local function handClick(slot)
    local g = game
    if not g or g.turn ~= "blue" or g.over then return end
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
-- Hand des Wirts: 7 aus seinem Themendeck, etwa so stark wie deine Hand,
-- begrenzt auf die Stufe (alle 5 Siege eine höher). Ein Köder, den du noch nicht hast.
local function wirtHand(w, blue)
    local wins = db.duellWins or 0
    local cap = math.min(4, 2 + math.floor(wins / 5))
    local mySum = 0
    for _, id in ipairs(blue) do mySum = mySum + (id == CTHUN and 20 or power(id)) end
    local skill = db.duellSkill or 0.3
    local target = mySum * (0.86 + 0.18 * skill)
    local pool = {}
    for _, id in ipairs(w.deck) do if CARDS[id].rarity <= cap then pool[#pool + 1] = id end end
    if #pool < HAND then pool = {} for _, id in ipairs(w.deck) do pool[#pool + 1] = id end end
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
    for i = 2, HAND do
        local want = (target - sum) / (HAND + 1 - i)
        local bestId, bestD
        for _, id in ipairs(pool) do
            if not used[id] then
                local d = math.abs(power(id) - want) + math.random() * 3
                if not bestD or d < bestD then bestId, bestD = id, d end
            end
        end
        red[i], used[bestId] = bestId, true
        sum = sum + power(bestId)
    end
    return red
end

local function playerHand()
    local pool, fixed, blue = {}, {}, {}
    for _, id in ipairs(tz.hand) do
        if tz.cards[id] and not fixed[id] then fixed[id] = true; blue[#blue + 1] = id end
    end
    for id in pairs(tz.cards) do if not fixed[id] then pool[#pool + 1] = id end end
    table.sort(pool)
    while #blue < HAND and #pool > 0 do blue[#blue + 1] = table.remove(pool, rnd(#pool)) end
    return blue
end

newGame = function()
    TZ()
    local blue = playerHand()
    local wirtKey = zoneWirt()
    local w = WIRTE[wirtKey]
    local red = wirtHand(w, blue)
    local redStart = {}
    for i, v in ipairs(red) do redStart[i] = v end
    local redHolo = {}
    for i, id in ipairs(redStart) do
        if math.random() < (i == 1 and 0.12 or 0.04) then redHolo[id] = true end
    end
    -- Elementfelder: 1–2
    local elem = {}
    local free = { 1, 2, 3, 4, 5, 6, 7, 8, 9 }
    for _ = 1, rnd(2) do
        local k = table.remove(free, rnd(#free))
        elem[k] = ELEM_KEYS[rnd(#ELEM_KEYS)]
    end
    local g = { board = {}, hand = { blue = blue, red = red }, redStart = redStart, redHolo = redHolo,
        wirtKey = wirtKey, rule = w.rule, open = w.rule ~= "verdeckt", elem = elem,
        ranked = flightRec() ~= nil, turn = (rnd(2) == 1) and "blue" or "red" }
    game = g
    local ri = RULES_INFO[g.rule]
    g.say = (g.turn == "blue" and "Münzwurf: Du fängst an." or "Münzwurf: Der Wirt fängt an.")
        .. (" Hausregel |cffffffff%s|r: %s"):format(ri[1], ri[2])
    if next(redHolo) and g.open then g.say = g.say .. " |cffffd100Holo-Karte dabei!|r" end
    if not win then build() end
    win.onHandClick = safe(handClick)
    win:Show()
    win.reward:Hide()
    for j = 1, 3 do win.reward.cards[j]:SetAlpha(1) end
    if win.coll and win.coll:IsShown() then mod_toggleColl() end
    if win.rules and win.rules:IsShown() then mod_toggleRules() end
    -- Gesichter dürfen das Spiel nie aufhalten (Fehler landet trotzdem in BugSack)
    local ok, err = pcall(setFaces, g)
    if not ok then
        g.wirt = g.wirt or WIRTE[wirtKey].name
        report(err)
    end
    refresh()
    flash(ri[1]:upper(), YELL)
    -- einmal die Comic-Anleitung (statt der Regeln), sonst nach dem Umbau einmal die Regeln
    if not db.tzTutorialSeen and GreifzeitRaetsel.duellTutorial then
        db.duellRulesSeen = true
        GreifzeitRaetsel.duellTutorial()
    elseif not db.duellRulesSeen then
        db.duellRulesSeen = true
        mod_toggleRules()
    end
    do
        if tz.veteranNew then
            tz.veteranNew = nil
            g.say = "Tavernenzauber 2.0: Alle fangen neu an. Für deine alte Sammlung: das HOLO-„Auge von C'Thun“ mit Veteranensiegel!"
            refresh()
        end
    end
    if tz.whisper then
        tz.whisper = nil
        g.say = "|cffcc264dDas Flüstern beginnt …|r Alle 9 Ahn'Qiraj-Karten sind dein – C'Thun ist in deiner Sammlung."
        summonFx()
        refresh()
    end
    if g.turn == "red" then
        aiTurn(g, 0.9)
    end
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
        db.duellLosses = (db.duellLosses or 0) + 1
        db.duellSkill = math.max(0, (db.duellSkill or 0.3) - 0.1)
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
    for k = 1, 9 do if elem[k] then t[#t + 1] = k .. elem[k]:sub(1, 2) end end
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
        blueHolo = o.myHolo, wirtKey = "farley", rule = o.rule, open = o.rule ~= "verdeckt", elem = o.elem,
        ranked = false, turn = o.iStart and "blue" or "red", wirt = o.foeShort }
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
    if win.coll and win.coll:IsShown() then mod_toggleColl() end
    if win.rules and win.rules:IsShown() then mod_toggleRules() end
    -- Gesichter
    setFace(win.pBlue, "player")
    win.nBlue:SetText("DU")
    local tn = UnitExists("target") and UnitIsPlayer("target") and plain(GetUnitName and GetUnitName("target", true) or UnitName("target"))
    if tn and tn == o.foeShort then setFace(win.pRed, "target")
    else setFace(win.pRed, nil, "Achievement_PVP_A_01") end
    win.nRed:SetText(o.foeShort:upper())
    local ri = RULES_INFO[g.rule]
    g.say = (g.turn == "blue" and "Spieler-Duell gegen %s – du fängst an." or "Spieler-Duell gegen %s – %s fängt an.")
        :format(o.foeShort, o.foeShort) .. (" Hausregel |cffffffff%s|r: %s"):format(ri[1], ri[2])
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

SlashCmdList.TAVERNENZAUBER = function(msg)
    msg = msg or ""
    local low = msg:lower()
    if low:find("^%s*modelle") then showModels()
    elseif low:find("^%s*modell%s+") then capture(msg:match("^%s*%S+%s+(.+)$"))
    elseif low:find("^%s*ohne") then listMissing()
    elseif low:find("^%s*duell") then pvpChallenge(msg:match("^%s*%S+%s+(%S+)"))
    elseif low:find("^%s*tutorial") or low:find("^%s*anleitung") then
        if GreifzeitRaetsel.duellTutorial then GreifzeitRaetsel.duellTutorial() end
    elseif low:find("^%s*hilfe") then
        say("/tavernenzauber – Spiel · modelle – Figuren prüfen · modell <Karte> – Figur vom Ziel übernehmen"
            .. " (modell <Karte> - = entfernen) · ohne – Karten ohne Figur · duell <Name> – Spieler herausfordern"
            .. " · anleitung – Comic-Anleitung")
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
    win = function() return win end,
}
-- für die Comic-Anleitung (DuellTutorial.lua)
GreifzeitRaetsel.duellCore = {
    cardFrame = cardFrame, paint = paint, txt = txt, snd = snd, CARDS = CARDS, MEDIA = MEDIA,
    CTHUN = CTHUN, BLUE = BLUE, RED = RED, YELL = YELL, CYAN = CYAN, PINK = PINK, ORANGE = ORANGE,
    win = function() return win end, db = function() TZ(); return db end,
    open = function() open() end,
}
