-- Mondhain – Fundament
-- Alles läuft ereignisgesteuert: Code wird nur ausgeführt, wenn das Spiel etwas meldet.
-- Kein OnUpdate pro Bild, damit das Interface leicht bleibt.

local ADDON, ns = ...
ns.name = ADDON

-- Mondhain-Symbol (vorläufig) – an einer Stelle, damit ein neues Logo überall greift
ns.ICON = "Interface\\Icons\\Spell_Arcane_TeleportMoonglade"
-- Als Textsymbol für Menüs und Chat: ns.IconText(16) .. " Mondhain"
function ns.IconText(size)
    size = size or 16
    return ("|T%s:%d:%d:0:0:64:64:5:59:5:59|t"):format(ns.ICON, size, size)
end

---------------------------------------------------------------------------
-- Standardeinstellungen (werden mit den gespeicherten Werten zusammengeführt)
---------------------------------------------------------------------------
ns.defaults = {
    locked = true,
    formIndicator = {
        enabled = false, -- ersetzt durch die Gestaltleiste
        point = { "CENTER", "UIParent", "CENTER", 0, -180 },
        width = 180,
        height = 26,
    },
    questTracker = {
        enabled = true,
        point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -12, 12 },
        width = 680,
        fontSize = 14,
        hideBlizzard = true, -- Blizzard-Questtracker rechts ausblenden
    },
    blizz = {}, -- Positionen/Größen von Mikromenü, Taschen, Erfahrung, Ruf …
    manageBlizz = true, -- Blizzard-Teile in Mondhain-Rahmen stecken
    minimap = { angle = 200, hide = false }, -- Mondhain-Knopf am Kartenrand
    chat = { -- schlanker Chat unten links, ohne Kasten
        enabled = true,
        width = 390,
        height = 150,
        point = { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 8, 8 },
        imStyle = true, -- Eingabezeile nur beim Schreiben
        bgAlpha = 40,          -- Hintergrund-Deckkraft in Prozent (0 = unsichtbar)
        bgColor = "schwarz",   -- Farbe des Hintergrunds
    },
    woodFrames = true, -- Holzrahmen um Fenster
    branch = { -- der Ast (Teldrassil): ein durchgehender Ast, darunter der Stamm
        enabled = true,
        thickness = 28,
        wave = 4,          -- Höhen und Tiefen
        palette = "mahagoni", -- Farbstimmung
        depth = true,      -- Schatten unter dem Ast, Glanzkante oben
        tendrils = true,   -- Ranken mit Schnörkeln
        fillAlpha = 100,   -- Deckkraft des Stamms
        fillBright = 85,   -- Helligkeit der Stammrinde
        tint = { 1, 1, 1 },
        moon = true,       -- Mondsichel auf der Krone
        leaves = true,     -- ein paar Blätter am Ast
        wisps = false,     -- Irrlichter darüber
        xpBranch = true,   -- Erfahrungs-Ast über den Quests, Liane wächst mit den EP
        repBranch = true,  -- Ruf-Ast darüber (blau-türkise Liane), wenn eine Fraktion verfolgt wird
        castBranch = true, -- Zauber-Ast: Zauberbalken zwischen Zweig und Ast (statt Blizzards Zauberleiste)
    },
    root = { -- die Wurzel am unteren Rand (nur ohne Ast)
        enabled = true,
        thickness = 24,    -- Dicke des Strangs
        bed = true,        -- dickes Wurzelbett links hinter Chat und Karte
        bedHeight = 240,   -- Höhe des Wurzelbetts (links, an der dicksten Stelle)
        questWrap = true,  -- Wurzel schlingt sich um den Questtracker
        wrapBoards = true, -- … und um die beiden Tafeln
        wrapThickness = 34,
        arch = false,      -- Wurzelbogen über die oberste Tastenreihe (aus: Mitte ruhiger)
        archHeight = 165,
        bedRight = true,   -- Wurzelbett auch rechts (bis unter den Questtracker)
        bedHeightRight = 180,
        knot = true,       -- Knoten um die Kartenecke
        shoots = false,    -- Triebe hinter Spieler und Ziel
        xp = false,        -- EP-Ranke in der Mulde (ersetzt durch den EP-Balken im Mittelblock)
        hideXPBar = true,  -- Blizzards EP-Balken ausblenden
    },
    auras = { -- eigene Stärkungen/Schwächungen oben rechts
        enabled = true,
        blizzardMode = true,   -- Blizzards Leiste nutzen (funktioniert auch im Kampf)
        healFirst = true,      -- Heilung/HoTs/Kurzes ganz links
        hideBlizzard = false,
        size = 40,
        perRow = 12,
        showTime = true,
        buffs   = { point = { "TOPRIGHT", "UIParent", "TOPRIGHT", -14, -14 } },
        debuffs = { point = { "TOPRIGHT", "UIParent", "TOPRIGHT", -14, -170 } },
    },
    levelUp = { enabled = true, sound = true, hideBlizzard = true },  -- Stufenaufstieg (Blitz, Stufe, Zeichen)
    meterSkin = { enabled = true },  -- Blizzards Schadensmesser im Mondhain-Look
    range = { enabled = true, text = false, fade = 0.35 },   -- Reichweite an den Einheitenfenstern
    -- Questpunkte aus Questies Datenbank (Ben 27.11.)
    questMap = { enabled = true, worldmap = true, minimap = true, areas = true, spawns = false, givers = true, hideQuestie = true },   -- Stufenaufstieg (Ben 26.11.)
    combatAlert = {
        enabled = true,
        sound = false,
        textIn = "Kampf",
        textOut = "Kampf verlassen",
        point = { "CENTER", "UIParent", "CENTER", 0, 180 },
    },
    mouseover = {},    -- [Aktionsplatz] = true → Zauber wirkt per Mouseover auf Freunde
    healPrediction = true, -- eingehende Heilung/Schilde in Lebensbalken
    moveWindows = true,    -- Blizzard-Fenster verschiebbar (Plätze in windows)
    editModeFit = true,    -- HUD-Bearbeitungsmodus: Fensterhöhe an den Inhalt anpassen
    loot = {               -- Beute: automatisch plündern, Hinweise, Herkunft im Tooltip
        enabled = true,
        autoLoot = true,
        popups = true,
        tooltip = true,
        minQuality = 2,    -- Hinweis ab Grün (3 = Blau, 4 = Lila)
        history = {},
        origin = {},
    },
    tracker = { warnBefore = 30 }, -- Wächter 2 (einzelne Symbole, Ben 28.11.); Liste entsteht beim Start
    watch = {              -- Wächter: Nachbuffen-Erinnerung, Zeiten am Gegner
        enabled = true,
        warnBefore = 30,   -- Sekunden Vorwarnung (außerhalb des Kampfs), 0 = aus
        rowHeight = 18,
        remind = {},       -- [key] = false → aus
        dots = {},
        learned = {},      -- echte Dauer je Zauber (gemessen, wenn lesbar)
        remindFrame = { point = { "CENTER", "UIParent", "CENTER", 0, 110 } },
        dotFrame = {},     -- ohne Platz: zwischen Spieler- und Zielrahmen
    },
    character = {          -- Charakterfenster: breiter, Mondhain-Look, Verzauberungen
        enabled = true,
        skin = true,
        enchants = true,
        gearscore = true,  -- Ben 16.12.: GearScore + Ø Gegenstandsstufe oben im Fenster
    },
    windows = {},
    tooltip = {        -- fester Platz für Tooltips, Mondhain-Look
        enabled = true,
        skin = true,
        ids = true,     -- IDs von Zaubern, Auren, Gegenständen, NPCs … im Tooltip
        point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -16, 340 },
    },
    groupFrames = {
        enabled = true,
        hideBlizzard = true,
        showSolo = false, -- auch allein anzeigen (zum Einrichten)
        party = { w = 150, h = 34, point = { "BOTTOMRIGHT", "UIParent", "BOTTOM", -240, 124 } },
        raid  = { w = 58,  h = 30, point = { "BOTTOMRIGHT", "UIParent", "BOTTOM", -240, 216 } },
        clicks = {}, -- ["shift-2"] = "Zaubername" · Linksklick ist immer „anvisieren“
    },
    buttonBag = { enabled = true, hideButtons = true }, -- Addon-Beutel in der Karte, Einzelknöpfe weg
    menuButton = {
        enabled = true,
        point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -12, 246 },
    },
    unitFrames = {
        enabled = true,
        hideBlizzard = true,
        mirror = true,     -- Ziel steht spiegelgleich zum Spieler
        look = {
            colorPct = 55,    -- Farbstärke der Balken in Prozent (gedämpft = besser lesbar)
            barBgAlpha = 70,  -- Hintergrund hinter den Balken
            frameAlpha = 85,  -- Hintergrund des ganzen Fensters
            fontSize = 13,    -- Schriftgröße (Name)
            outline = true,   -- dunkle Kontur um die Schrift
        },
        player       = { portrait = true, point = { "BOTTOMRIGHT", "UIParent", "BOTTOM", -240, 46 } },
        target       = { portrait = true, point = { "BOTTOMLEFT", "UIParent", "BOTTOM", 240, 46 } },
        targettarget = { enabled = true,  point = { "BOTTOMLEFT", "UIParent", "BOTTOM", 508, 46 } },
        pet          = { enabled = true,  point = { "BOTTOMLEFT", "UIParent", "BOTTOM", 240, 8 } },
        focus        = { enabled = false, point = { "BOTTOM", "UIParent", "BOTTOM", 0, 320 } },
        targetAuras  = {   -- Auren über dem Ziel
            size = 22,         -- Symbolgröße in Pixeln
            max = 16,          -- höchstens so viele
            debuffs = true,    -- Schwächungen zeigen
            onlyMine = false,  -- nur eigene Schwächungen
            buffs = true,      -- Stärkungen zeigen
            enemyDispel = false, -- bei Gegnern nur bannbare/stehlbare Stärkungen
            blizzard = true,   -- Blizzards Symbole übernehmen (aktualisieren sich auch im Kampf)
        },
    },
    minimapFrame = { -- die Minikarte selbst: eckig, frei platzierbar
        enabled = true,
        size = 200,
        boards = true,     -- Tafeln links und rechts neben der Karte
        boardWidth = 150,
        boardLeft = {},    -- eigene Position, sobald man eine Tafel verschiebt
        boardRight = {},
        point = { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 406, 8 },
    },
    centerBlock = { -- ruhiger Grund hinter den drei Leisten
        enabled = true,
        alpha = 88,
        wrap = true,            -- Wurzel um den Block
        stack = true,           -- Schwung/Zauber gestapelt direkt über dem Block
        matchWidth = true,      -- … und so breit wie die Leisten
        swingCombatOnly = true, -- Schwungtimer nur im Kampf
        swingSkin = true,       -- Schwungtimer im Mondhain-Look
        swingUnderPlayer = true, -- Schwungtimer direkt unter dem Spielerrahmen
        xp = true,              -- EP-Balken unten im Grund
    },
    actionBars = {
        enabled = true,
        hideBlizzard = true,
        hotkeys = true,    -- Tastenkürzel auf den Tasten zeigen
        hotkeySize = 9,
        rangeTint = true,  -- Zauber rot, wenn das Ziel außer Reichweite ist
        center = { point = { "BOTTOM", "UIParent", "BOTTOM", 0, 8 }, scale = 1.25 },
        park = { enabled = true, point = { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 8, 330 } },
        counts = { bar1 = 8, bar2 = 9, bar3 = 9, park = 12 }, -- Tasten je Leiste (1–12)
        wandel = {}, -- ["Leiste:Taste"] = { cat = Platz, prowl = …, bear = …, moonkin = … }
        -- Wie Wandeltasten gekennzeichnet werden (frei einstellbar)
        wandelLook = {
            mark = "frame",   -- frame · corner · line · leaf · none
            thickness = 2,    -- Rahmen-/Liniendicke in Pixeln (1–4)
            flash = true,     -- beim Gestaltwechsel aufleuchten
            flashAlpha = 85,  -- Helligkeit in Prozent
            flashTime = 9,    -- Dauer in Zehntelsekunden
        },
    },
    stanceBar = {
        enabled = true,
        inBoard = true, -- sitzt in der rechten Tafel (bis man sie selbst verschiebt)
        point = { "BOTTOM", "UIParent", "BOTTOM", 0, 160 },
    },
    merchant = { -- Händlerliste mit Suche, Filter, Sortierung
        enabled = true,
        filter = "all",
        sort = "default",
    },
    itemBar = {
        enabled = true,
        point = { "BOTTOMLEFT", "UIParent", "BOTTOM", -420, 8 },
        vertical = true,
        max = 12,
        -- Automatisch auffüllen ist aus: die Leiste zeigt, was du selbst einträgst
        cats = { potion = false, stone = false, food = false, bandage = false, quest = false, elixir = false, other = false },
        showID = true, -- Item-ID im Tooltip
        pinned = {}, -- [itemID] = Reihenfolge  → zeigen, sobald im Inventar
        hidden = {}, -- [itemID] = true  → nie zeigen
    },
    questHelp = {      -- Questhilfe (Stufe, beste Belohnung, Gruppe)
        enabled = true,
        bestReward = true,
        party = true,      -- im Questlog zeigen, wer aus der Gruppe die Quest hat
        announce = true,   -- Fortschritt eigener Quests melden (Hauptschalter)
        announceAccept = true,     -- „Quest angenommen: [Titel]“ (ohne Details)
        announceProgress = false,  -- Zwischenstände (3/8 …)
        announceDone = true,       -- „Quest fertig“, wenn alle Ziele erfüllt
        announceSelf = false,  -- … nur im eigenen Chat (wenn nicht ohnehin in einen Kanal)
        announceParty = true,  -- … an die Gruppe
        announceRaid = false,  -- … an den Schlachtzug
        autoAccept = true, -- Quests automatisch annehmen (Shift = diesmal nicht)
        autoTurnIn = true, -- Quests automatisch abgeben (bei Belohnungswahl wählst du)
    },
}

local function merge(target, source)
    for k, v in pairs(source) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then target[k] = {} end
            merge(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
end

---------------------------------------------------------------------------
-- Ausgabe im Chat
---------------------------------------------------------------------------
-- How to Quest (eigenständiges Addon, 30.11.) – falls geladen
function ns.HTQ() return rawget(_G, "HowToQuest") end

function ns.Print(...)
    print("|cffff7c0aMondhain|r:", ...)
end

---------------------------------------------------------------------------
-- Interne Nachrichten (z. B. "FORM_CHANGED"), damit Module sich nicht
-- gegenseitig kennen müssen. Wie ein schwarzes Brett im Hain.
---------------------------------------------------------------------------
local listeners = {}

function ns.On(message, func)
    listeners[message] = listeners[message] or {}
    table.insert(listeners[message], func)
end

function ns.Fire(message, ...)
    local list = listeners[message]
    if not list then return end
    for i = 1, #list do
        list[i](...)
    end
end

---------------------------------------------------------------------------
-- Module
---------------------------------------------------------------------------
ns.modules = {}

function ns.NewModule(name)
    local mod = { name = name }
    ns.modules[#ns.modules + 1] = mod
    return mod
end

---------------------------------------------------------------------------
-- Verschieben
-- Jedes Element bekommt eine blaue Schablone, die nur erscheint, wenn
-- Blizzards Bearbeitungsmodus offen ist oder per /mh unlock entsperrt wurde.
-- Die Schablone liegt über dem Element und dient als Griff zum Ziehen.
---------------------------------------------------------------------------
local movers = {}
ns.Movers = movers          -- für die Größenregler im Optionsmenü

-- Rechtsklick auf eine Schablone öffnet ein Menü mit dem Namen des Elements;
-- „Einstellungen“ darin springt auf die passende Optionsseite. Eintrag:
-- "seite" oder { "seite", "Zeile, die hervorgehoben wird" }.
-- Ben 14.12.: unbekannte Elemente landen nicht mehr irgendwo, sondern bekommen
-- nur die Schablonen-Befehle; „Abklingzeiten: Stärkungen“ ging vorher auf „Auren“.
local MOVER_PAGES = {
    ["Stärkungen"] = { "auras", "Größe der Symbole" }, ["Schwächungen"] = { "auras", "Größe der Symbole" },
    ["Buff-Knopf"] = { "auras", "Buff-Knopf zeigen" },
    ["Haupttanks"] = { "group", "Haupttank" }, ["Markierungsleiste"] = { "group", "Markierungsleiste" },
    ["Schlachtgruppen-Steuerung"] = { "group", "Schlachtgruppen-Steuerung" },
    ["Menü"] = { "general", "Menüknopf" },
    ["Mikromenü"] = { "general", "Mikromenü" }, ["Taschen"] = { "general", "Mikromenü" },
    ["Ruf"] = { "branch", "Ruf-Anzeige" },
    ["Schlafsack-Uhr"] = "watch",
    ["Aktionsleisten"] = "bars", ["Parkleiste"] = "bars", ["Absteigen"] = "bars", ["Begleiterleiste"] = "bars",
    ["Gestaltleiste"] = "forms", ["Gestalt"] = "forms",
    ["Vorratsleiste"] = "items",
    ["Minikarte"] = "map", ["Linke Tafel"] = "map", ["Rechte Tafel"] = "map",
    ["Chat"] = "chat",
    ["Questtracker"] = "questtracker",
    ["Spieler"] = "units", ["Ziel"] = "units", ["Ziel des Ziels"] = "units", ["Begleiter"] = "units", ["Fokus"] = "units",
    ["Gruppe"] = "group", ["Schlachtzug"] = "group",
    ["Kampfanzeige"] = "combat",
    ["Erfahrung"] = "root",
    ["Tooltip"] = "general",
    ["Beute-Hinweise"] = "loot",
    ["Zauber-Medaillon"] = "branch",
    ["Nachbuffen"] = "watch", ["Zeiten am Gegner"] = "watch",
    ["Zauberleiste"] = "center", ["Schwung Waffenhand"] = "center",
    ["Schwung Schildhand"] = "center", ["Schwung Distanz"] = "center",
}
-- Seite (und Suchzeile) zu einer Schablone; nil = keine passende Seite
local function moverPage(label)
    local e = MOVER_PAGES[label]
    if type(e) == "table" then return e[1], e[2] end
    return e
end
ns.MoverPages = MOVER_PAGES

local selectMover   -- (unten definiert)
local function updateMovers()
    local show = ns.db and not ns.db.locked
    for i = 1, #movers do
        movers[i]:SetShown(show)
    end
    if not show and selectMover then selectMover(nil) end
end

---------------------------------------------------------------------------
-- Feinschliff mit den Pfeiltasten: Schablone anklicken (goldener Rand), dann
-- Pfeiltasten = 1 Pixel, Umschalt + Pfeil = 10 Pixel. Esc oder Klick ins
-- Leere hebt die Auswahl auf. Andere Tasten gehen normal ans Spiel weiter.
---------------------------------------------------------------------------
local selected
local nudger = CreateFrame("Frame", "MondhainNudger", UIParent)
nudger:EnableKeyboard(false)
local ARROWS = { UP = { 0, 1 }, DOWN = { 0, -1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }

function selectMover(m)
    if selected and selected ~= m then
        selected.edgeTex:SetColorTexture(0.20, 0.34, 0.50, 0.85)
        selected.isSel = nil
        if selected.refresh then selected.refresh() end
    end
    selected = m
    if m then
        m.edgeTex:SetColorTexture(1, 0.80, 0.25, 1)
        m.isSel = true
        if m.refresh then m.refresh() end
    end
    -- Ben 08.12.: angeklickte Schablone → Leiste mit Größenregler und X/Y (Options.lua)
    if ns.ShowMoverBar then pcall(ns.ShowMoverBar, m) end
    -- Ben 29.11.: Tasten kamen zeitweise nicht an den Leisten an. Ursache: eine
    -- ausgewählte Schablone blieb nach dem Bearbeiten aktiv und hörte weiter auf die
    -- Tastatur; nach einer Pfeiltaste wurden die Tasten verschluckt (im Kampf
    -- ließ sich das nicht mehr umstellen). Jetzt nur noch im Bearbeitungsmodus.
    if not InCombatLockdown() then
        nudger:EnableKeyboard(m ~= nil and ns.db and ns.db.locked == false)
        if nudger.SetPropagateKeyboardInput then nudger:SetPropagateKeyboardInput(true) end
    end
end

nudger:SetScript("OnKeyDown", function(self, key)
    if InCombatLockdown() or not (ns.db and ns.db.locked == false) then
        -- nie im Spiel Tasten schlucken
        if not InCombatLockdown() then
            if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(true) end
            self:EnableKeyboard(false)
        end
        return
    end
    local d = ARROWS[key]
    local m = selected
    local pass = true
    if m and key == "ESCAPE" then
        selectMover(nil)
        pass = false
    elseif m and d and not InCombatLockdown() then
        pass = false
        m.nudge(d[1] * (IsShiftKeyDown() and 10 or 1), d[2] * (IsShiftKeyDown() and 10 or 1))
    end
    if self.SetPropagateKeyboardInput and not InCombatLockdown() then
        self:SetPropagateKeyboardInput(pass)
    end
end)
-- (eigenes Ereignis: ns.RegisterEvent gibt es an dieser Stelle der Datei noch nicht)
nudger:RegisterEvent("PLAYER_REGEN_DISABLED")
nudger:SetScript("OnEvent", function(self)
    if selected then selectMover(nil) end
    if self.SetPropagateKeyboardInput then pcall(self.SetPropagateKeyboardInput, self, true) end
    pcall(self.EnableKeyboard, self, false)
end)

-- Schablone: Linke Maustaste ziehen = verschieben, Mausrad = Größe,
-- Rechtsklick = Einstellungen dieses Bereichs, Umschalt + Rechtsklick = Größe 100 %.
-- Die Größe wird als db.scale gespeichert.
-- noScale: nur verschieben (z. B. Chat – dessen Größe kommt aus den Optionen)
-- sizer (optional): { set = function(w, h), minW, minH } → im Bearbeiten-Modus
-- lässt sich das Element an jedem Rand einzeln ziehen (links, rechts, oben, unten)
-- Ben 28.11.: Klick auf jemanden außer Reichweite hat den Zauber auf einen
-- selbst gelenkt („Automatisch selbst wirken“). Für die Dauer des Klicks
-- schalten wir das ab und danach wieder zurück.
-- Ben 28.11.: Klick ins Leere hebt das Ziel auf (statt Esc). Blizzard-Einstellung
-- „deselectOnClick“; beim Ausschalten bekommt das Spiel seinen alten Wert zurück.
-- Ben 30.11.: rote Spam-Fehler („Nicht genug Energie“, „Fähigkeit noch nicht bereit“ …)
-- ausblenden; wichtige Meldungen (Taschen voll, außer Reichweite usw.) und die
-- gesprochene Fehlermeldung bleiben (Ben 30.11.). Blizzards Fehlerfeld hört
-- dafür nicht mehr selbst zu, Mondhain reicht alles außer dem Spam weiter.
local SPAM_KEYS = {
    "ERR_OUT_OF_ENERGY", "ERR_OUT_OF_RAGE", "ERR_OUT_OF_MANA", "ERR_OUT_OF_FOCUS",
    "ERR_OUT_OF_RUNIC_POWER", "ERR_OUT_OF_COMBO_POINTS", "ERR_NO_ATTACK_TARGET",
    "ERR_ABILITY_COOLDOWN", "ERR_SPELL_COOLDOWN", "ERR_ITEM_COOLDOWN", "ERR_POTION_COOLDOWN",
    "SPELL_FAILED_NOT_READY", "SPELL_FAILED_SPELL_IN_PROGRESS", "ERR_SPELL_FAILED_ANOTHER_IN_PROGRESS",
    "SPELL_FAILED_NO_COMBO_POINTS", "SPELL_FAILED_TARGETS_DEAD", "OUT_OF_ENERGY", "OUT_OF_RAGE", "OUT_OF_MANA",
}
local spamText
local errFilter
function ns.ApplyErrorFilter()
    local on = ns.db and ns.db.hideSpamErrors ~= false
    local UEF = UIErrorsFrame
    if not UEF then return end
    if not spamText then
        spamText = {}
        for _, k in ipairs(SPAM_KEYS) do
            local t = rawget(_G, k)
            if type(t) == "string" then spamText[t] = true end
        end
    end
    if on then
        if not errFilter then
            errFilter = CreateFrame("Frame")
            errFilter:SetScript("OnEvent", function(_, event, a, b, ...)
                -- UI_ERROR_MESSAGE: (messageType, text) – ältere Clients: (text)
                local text = type(b) == "string" and b or a
                if type(text) == "string" and spamText[text] then return end
                local h = UEF:GetScript("OnEvent")
                if h then h(UEF, event, a, b, ...) end
            end)
        end
        UEF:UnregisterEvent("UI_ERROR_MESSAGE")
        errFilter:RegisterEvent("UI_ERROR_MESSAGE")
    else
        if errFilter then errFilter:UnregisterEvent("UI_ERROR_MESSAGE") end
        UEF:RegisterEvent("UI_ERROR_MESSAGE")
        if ns.db.errorSpeechOld ~= nil then
            pcall(SetCVar, "Sound_EnableErrorSpeech", ns.db.errorSpeechOld)
            ns.db.errorSpeechOld = nil
        end
    end
end

function ns.ApplyDeselect()
    if not (GetCVar and SetCVar) then return end
    local ok, cur = pcall(GetCVar, "deselectOnClick")
    if not ok or cur == nil then return end
    if ns.db.deselectOnClick ~= false then
        if ns.db.deselectSaved == nil then ns.db.deselectSaved = cur end
        if cur ~= "1" then pcall(SetCVar, "deselectOnClick", "1") end
    elseif ns.db.deselectSaved ~= nil then
        pcall(SetCVar, "deselectOnClick", ns.db.deselectSaved)
        ns.db.deselectSaved = nil
    end
end

function ns.NoSelfCast(b)
    if not (b and b.HookScript and GetCVar and SetCVar) then return end
    local restore
    b:HookScript("PreClick", function()
        local ok, v = pcall(GetCVar, "autoSelfCast")
        if ok and v == "1" then
            local ok2 = pcall(SetCVar, "autoSelfCast", "0")
            restore = ok2
        end
    end)
    b:HookScript("PostClick", function()
        if restore then pcall(SetCVar, "autoSelfCast", "1"); restore = nil end
    end)
end

function ns.MakeMovable(frame, db, label, onMoved, noScale, sizer)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    if db.scale then frame:SetScale(db.scale) end

    local m = CreateFrame("Frame", nil, frame)
    m:SetAllPoints()
    m:SetFrameLevel(frame:GetFrameLevel() + 20)
    m.label, m.db, m.frame, m.noScale = label, db, frame, noScale
    -- unter Optionen und Dialogen; nur wenn das Element selbst höher liegt, mit ihm
    local ORDER = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6,
        FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
    local fs = frame:GetFrameStrata()
    m:SetFrameStrata((ORDER[fs] or 0) > 4 and fs or "HIGH")

    local bg = m:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.08, 0.17, 0.28, 0.50)

    local edge = m:CreateTexture(nil, "BORDER")
    edge:SetPoint("TOPLEFT", -1, 1)
    edge:SetPoint("BOTTOMRIGHT", 1, -1)
    edge:SetColorTexture(0.20, 0.34, 0.50, 0.85)
    edge:SetDrawLayer("BACKGROUND", -1)
    m.edgeTex = edge

    local text = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("CENTER")
    local function updateText()
        local base = noScale and label
            or ("%s  |cff8fa8c4%d%%|r"):format(label, math.floor((db.scale or 1) * 100 + 0.5))
        if m.isSel then
            local l, b = frame:GetLeft(), frame:GetBottom()
            if l and b then
                local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
                base = base .. ("\n|cffffd100%d, %d|r  |cff8fa8c4Pfeiltasten|r"):format(l * k, b * k)
            end
        end
        text:SetText(base)
    end
    m.refresh = updateText
    updateText()

    -- Größe setzen (Optionen, Leiste im Bearbeitungsmodus): 0,4–2,5, auf 1 % gerundet.
    -- Ben 14.12.: Das Element blieb beim Skalieren nicht stehen, sondern rutschte zur
    -- Ankerecke (Versatz wird mitskaliert). Jetzt bleibt ein Punkt fest: px/py
    -- (UIParent-Einheiten, beim Mausrad der Mauszeiger), sonst die Mitte.
    function m.setScale(s, px, py)
        if noScale then return false end
        if InCombatLockdown() and frame:IsProtected() then ns.Print("Im Kampf nicht möglich.") return false end
        s = math.floor(s * 100 + 0.5) / 100
        if s < 0.4 then s = 0.4 elseif s > 2.5 then s = 2.5 end
        local uis = UIParent:GetEffectiveScale()
        local l, b, w, h = frame:GetLeft(), frame:GetBottom(), frame:GetWidth(), frame:GetHeight()
        local fx, fy
        if l and b and w and h and w > 0 and h > 0 then
            local k0 = frame:GetEffectiveScale() / uis
            local L, B, W, H = l * k0, b * k0, w * k0, h * k0
            px, py = px or (L + W / 2), py or (B + H / 2)
            fx = math.max(0, math.min(1, (px - L) / W))
            fy = math.max(0, math.min(1, (py - B) / H))
            px, py = L + fx * W, B + fy * H
        end
        db.scale = s
        frame:SetScale(s)
        -- Anker nachziehen, nur wenn das Element frei am Bildschirm hängt
        local p, rel, rp, x, y = frame:GetPoint(1)
        if fx and p and frame:GetNumPoints() == 1 and (rel == nil or rel == UIParent) then
            local k1 = frame:GetEffectiveScale() / uis
            local cl, cb = frame:GetLeft(), frame:GetBottom()
            if cl and cb then
                local nx = (x or 0) + (px - fx * w * k1) / k1 - cl
                local ny = (y or 0) + (py - fy * h * k1) / k1 - cb
                frame:ClearAllPoints()
                frame:SetPoint(p, UIParent, rp, nx, ny)
                db.point = { p, "UIParent", rp, nx, ny }
                if onMoved then onMoved() end
            end
        end
        updateText()
        if m.isSel and ns.ShowMoverBar then pcall(ns.ShowMoverBar, m) end
        return true
    end

    -- Pfeiltasten: um dx/dy Pixel (UI-Einheiten) schieben und wie nach dem Ziehen merken
    function m.nudge(dx, dy)
        if InCombatLockdown() and frame:IsProtected() then return end
        local l, b = frame:GetLeft(), frame:GetBottom()
        if not (l and b) then return end
        local k = UIParent:GetEffectiveScale() / frame:GetEffectiveScale()
        frame:ClearAllPoints()
        frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l + dx * k, b + dy * k)
        db.point = { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", l + dx * k, b + dy * k }
        if onMoved then onMoved() end
        updateText()
    end

    local function blocked()
        if InCombatLockdown() and frame:IsProtected() then
            ns.Print("Im Kampf nicht möglich.")
            return true
        end
    end

    m:EnableMouse(true)
    m:RegisterForDrag("LeftButton")
    m:SetScript("OnDragStart", function()
        if blocked() then return end
        frame.mhMoving = true
        frame:StartMoving()
    end)
    m:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        frame.mhMoving = nil
        local p, _, rp, x, y = frame:GetPoint()
        db.point = { p, "UIParent", rp, x, y }
        if onMoved then onMoved() end
        selectMover(m)
        updateText()
    end)
    m:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then selectMover(m) end
    end)

    -- Ränder ziehen (Ben 26.11. 05:26: links, rechts, oben, unten einzeln):
    -- die gegenüberliegende Kante bleibt stehen
    if sizer then
        local GRIP = 10
        local function grip(side)
            local g = CreateFrame("Frame", nil, m)
            g:SetFrameLevel(m:GetFrameLevel() + 5)
            if side == "LEFT" or side == "RIGHT" then
                g:SetPoint("TOP" .. side, m, "TOP" .. side, side == "LEFT" and -4 or 4, -GRIP)
                g:SetPoint("BOTTOM" .. side, m, "BOTTOM" .. side, side == "LEFT" and -4 or 4, GRIP)
                g:SetWidth(GRIP)
            else
                g:SetPoint(side .. "LEFT", m, side .. "LEFT", GRIP, side == "TOP" and 4 or -4)
                g:SetPoint(side .. "RIGHT", m, side .. "RIGHT", -GRIP, side == "TOP" and 4 or -4)
                g:SetHeight(GRIP)
            end
            local t = g:CreateTexture(nil, "OVERLAY")
            t:SetAllPoints()
            t:SetColorTexture(1, 0.82, 0.2, 0.18)
            g:EnableMouse(true)
            g:SetScript("OnEnter", function(self)
                t:SetColorTexture(1, 0.82, 0.2, 0.7)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(label, 1, 0.82, 0)
                GameTooltip:AddLine((side == "LEFT" or side == "RIGHT") and "Ziehen: Breite (nur diese Seite)"
                    or "Ziehen: Höhe (nur diese Seite)", 0.8, 0.8, 0.8)
                GameTooltip:Show()
            end)
            g:SetScript("OnLeave", function()
                if not g.start then t:SetColorTexture(1, 0.82, 0.2, 0.18) end
                GameTooltip:Hide()
            end)
            g:SetScript("OnMouseDown", function(_, button)
                if button ~= "LeftButton" or blocked() then return end
                local l, b, w, h = frame:GetLeft(), frame:GetBottom(), frame:GetWidth(), frame:GetHeight()
                if not (l and b and w and h) then return end
                local es = frame:GetEffectiveScale()
                local cx, cy = GetCursorPosition()
                g.start = { cx / es, cy / es, l, b, w, h, es }
                frame.mhMoving = true
                selectMover(m)
                g:SetScript("OnUpdate", function()
                    local st = g.start
                    if not st then return end
                    local x, y = GetCursorPosition()
                    local dx, dy = x / st[7] - st[1], y / st[7] - st[2]
                    local nl, nb, nw, nh = st[3], st[4], st[5], st[6]
                    local minW, minH = sizer.minW or 40, sizer.minH or 30
                    if side == "LEFT" then
                        nw = math.max(minW, st[5] - dx); nl = st[3] + st[5] - nw
                    elseif side == "RIGHT" then
                        nw = math.max(minW, st[5] + dx)
                    elseif side == "TOP" then
                        nh = math.max(minH, st[6] + dy)
                    else
                        nh = math.max(minH, st[6] - dy); nb = st[4] + st[6] - nh
                    end
                    frame:ClearAllPoints()
                    frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", nl, nb)
                    sizer.set(math.floor(nw + 0.5), math.floor(nh + 0.5))
                end)
            end)
            g:SetScript("OnMouseUp", function()
                g:SetScript("OnUpdate", nil)
                if not g.start then return end
                g.start = nil
                t:SetColorTexture(1, 0.82, 0.2, 0.18)
                frame.mhMoving = nil
                local l, b = frame:GetLeft(), frame:GetBottom()
                if l and b then db.point = { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", l, b } end
                if onMoved then onMoved() end
                updateText()
            end)
        end
        for _, side in ipairs({ "LEFT", "RIGHT", "TOP", "BOTTOM" }) do grip(side) end
    end

    m:EnableMouseWheel(true)
    m:SetScript("OnMouseWheel", function(_, delta)
        if noScale then return end
        if blocked() then return end
        -- Ben 08.12.: 1 % je Raste, mit Umschalt 5 %
        local cx, cy = GetCursorPosition()
        local uis = UIParent:GetEffectiveScale()
        m.setScale((db.scale or 1) + delta * (IsShiftKeyDown() and 0.05 or 0.01), cx / uis, cy / uis)
        if m.isSel and ns.ShowMoverBar then pcall(ns.ShowMoverBar, m) end
    end)

    -- in die Bildschirmmitte rücken (waagrecht und/oder senkrecht)
    local function centerOn(horiz, vert)
        if blocked() then return end
        local l, b, w, h = frame:GetLeft(), frame:GetBottom(), frame:GetWidth(), frame:GetHeight()
        if not (l and b and w and h) then return end
        local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local dx = horiz and (UIParent:GetWidth() / 2 - (l + w / 2) * k) or 0
        local dy = vert and (UIParent:GetHeight() / 2 - (b + h / 2) * k) or 0
        m.nudge(dx, dy)
    end

    -- Rechtsklick: Menü mit dem Namen des Elements und nur dem, was dazu passt
    local function openMenu()
        local page, term = moverPage(label)
        local own = frame.mhRightClick
        if not (MenuUtil and MenuUtil.CreateContextMenu) then
            if own then own(frame) elseif page and ns.OpenOptionsAt then ns.OpenOptionsAt(page, term) end
            return
        end
        selectMover(m)
        MenuUtil.CreateContextMenu(m, function(_, root)
            root:CreateTitle(label)
            if own then
                root:CreateButton(frame.mhRightClickText or "Eigene Einstellungen …", function() own(frame) end)
            end
            if page and ns.OpenOptionsAt then
                local t = ns.OptionsAreaTitle and ns.OptionsAreaTitle(page)
                root:CreateButton("Einstellungen" .. (t and (": " .. t) or "") .. " …",
                    function() ns.OpenOptionsAt(page, term) end)
            end
            local cdm = (label:find("^Abklingzeiten") or label:find("^Dornen")) and _G.CooldownViewerSettings
            if cdm then
                root:CreateButton("Abklingzeiten-Manager (Blizzard) …", function()
                    if not pcall(ShowUIPanel, cdm) then pcall(cdm.Show, cdm) end
                end)
            end
            if own or page or cdm then root:CreateDivider() end
            if not noScale then
                root:CreateButton(("Größe 100 %% (jetzt %d %%)"):format(math.floor((db.scale or 1) * 100 + 0.5)),
                    function() m.setScale(1) end)
            end
            root:CreateButton("Waagrecht in die Mitte", function() centerOn(true, false) end)
            root:CreateButton("Senkrecht in die Mitte", function() centerOn(false, true) end)
            root:CreateButton("Schablone ausblenden (bis „Fertig“)", function()
                selectMover(nil)
                m:Hide()
            end)
        end)
    end

    m:SetScript("OnMouseUp", function(_, button)
        if button ~= "RightButton" then return end
        if IsShiftKeyDown() then
            -- Kurzweg: Größe 100 %
            if noScale or blocked() then return end
            m.setScale(1)
            return
        end
        openMenu()
    end)
    m:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(label, 1, 0.82, 0)
        GameTooltip:AddLine("Ziehen: verschieben", 0.8, 0.8, 0.8)
        if sizer then GameTooltip:AddLine("Gelbe Ränder ziehen: Breite/Höhe je Seite", 0.8, 0.8, 0.8) end
        GameTooltip:AddLine("Anklicken, dann Pfeiltasten: 1 Pixel (Umschalt: 10)", 0.8, 0.8, 0.8)
        if noScale then
            GameTooltip:AddLine("Größe: in den Optionen", 0.8, 0.8, 0.8)
        else
            GameTooltip:AddLine("Mausrad: Größe", 0.8, 0.8, 0.8)
            GameTooltip:AddLine("Umschalt + Rechtsklick: Größe 100 %", 0.8, 0.8, 0.8)
        end
        GameTooltip:AddLine("Rechtsklick: Menü zu diesem Element", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    m:SetScript("OnLeave", GameTooltip_Hide)

    m:Hide()
    movers[#movers + 1] = m
    updateMovers()
end

---------------------------------------------------------------------------
-- Verschiebe-Modus mit Hinweiskasten (/mh unlock, Optionen)
---------------------------------------------------------------------------
local banner
local function buildBanner()
    banner = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    banner:SetSize(520, 64)
    banner:SetPoint("TOP", 0, -120)
    banner:SetFrameStrata("FULLSCREEN_DIALOG")
    banner:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    banner:SetBackdropColor(0.05, 0.06, 0.08, 0.95)
    banner:SetBackdropBorderColor(0.20, 0.34, 0.50, 0.9)

    local t = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", 14, -10)
    t:SetText("Layout bearbeiten")
    t:SetTextColor(0.62, 0.74, 0.88)

    local d = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -6)
    d:SetText("Ziehen = verschieben  ·  Anklicken = Regler + Pfeiltasten  ·  Mausrad = Größe 1 % (Umschalt 5 %)  ·  Rechtsklick = Menü zum Element")

    local done = CreateFrame("Button", nil, banner, "UIPanelButtonTemplate")
    done:SetSize(80, 22)
    done:SetPoint("RIGHT", -10, 0)
    done:SetText("Fertig")
    done:SetScript("OnClick", function() ns.SetUnlocked(false) end)
    banner:Hide()
end

function ns.SetUnlocked(on)
    if on and InCombatLockdown() then
        ns.Print("Im Kampf nicht möglich.")
        return
    end
    ns.db.locked = not on
    if not banner then buildBanner() end
    banner:SetShown(on)
    ns.Fire("LOCK_CHANGED", not on)
end

ns.On("LOCK_CHANGED", updateMovers)
ns.On("LOCK_CHANGED", function(locked) if locked and selected then selectMover(nil) end end)

---------------------------------------------------------------------------
-- Gemeinsames Aussehen für kleine Tasten (Gestaltleiste, Vorratsleiste)
-- Dunkler Holzrahmen, Symbol, Abklingzeit, Zahl unten rechts.
---------------------------------------------------------------------------
-- Geldbetrag mit Münzsymbolen (Forever hat GetCoinTextureString nicht mehr global)
local GOLD = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local SILVER = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
local COPPER = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"
function ns.CoinString(c)
    c = math.floor(math.abs(c or 0))
    if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
        local ok, s = pcall(C_CurrencyInfo.GetCoinTextureString, c)
        if ok and s then return s end
    end
    if GetCoinTextureString then return GetCoinTextureString(c) end
    local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    local out = {}
    if g > 0 then out[#out + 1] = (ns.FormatNumber and ns.FormatNumber(g) or g) .. GOLD end
    if s > 0 or g > 0 then out[#out + 1] = s .. SILVER end
    out[#out + 1] = k .. COPPER
    return table.concat(out, " ")
end

-- Ast an? Dann treten Wurzel, Holzrahmen und Umrankungen am unteren Rand zurück
function ns.UseBranch()
    return ns.db and ns.db.branch and ns.db.branch.enabled and true or false
end

-- Tastenkürzel klein und gedämpft in der Ecke
function ns.StyleHotKey(fs)
    local file = (NumberFontNormalSmall and NumberFontNormalSmall:GetFont()) or STANDARD_TEXT_FONT
    local ab = ns.db and ns.db.actionBars
    fs:SetFont(file, (ab and ab.hotkeySize) or 9, "OUTLINE")
    fs:SetTextColor(0.72, 0.72, 0.66)
    fs:SetAlpha(0.85)
    fs:ClearAllPoints()
    fs:SetPoint("TOPRIGHT", -2, -2)
end

-- Tastenkürzel zeigen? (Optionen → Aktionsleisten)
function ns.ShowHotKeys()
    return not (ns.db and ns.db.actionBars and ns.db.actionBars.hotkeys == false)
end

function ns.SkinButton(b, size)
    local WHITE = "Interface\\Buttons\\WHITE8x8"
    b:SetSize(size, size)

    b.border = b:CreateTexture(nil, "BACKGROUND", nil, -2)
    b.border:SetAllPoints()
    b.border:SetColorTexture(unpack(ns.colors.border))

    local slotBg = b:CreateTexture(nil, "BACKGROUND", nil, -1)
    slotBg:SetPoint("TOPLEFT", 1, -1)
    slotBg:SetPoint("BOTTOMRIGHT", -1, 1)
    slotBg:SetColorTexture(0.05, 0.06, 0.08, 0.85)

    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 1, -1)
    b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    b.cooldown = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cooldown:SetAllPoints(b.icon)
    b.cooldown:SetDrawEdge(false)

    local textLayer = CreateFrame("Frame", nil, b)
    textLayer:SetAllPoints()
    textLayer:SetFrameLevel(b.cooldown:GetFrameLevel() + 2)
    b.Count = textLayer:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.Count:SetPoint("BOTTOMRIGHT", -2, 2)
    b.HotKey = textLayer:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
    b.HotKey:SetPoint("TOPRIGHT", -2, -3)
    b.HotKey:SetWidth(size - 4)
    b.HotKey:SetJustifyH("RIGHT")
    b.HotKey:SetWordWrap(false)
    ns.StyleHotKey(b.HotKey)

    b:SetHighlightTexture(WHITE)
    b:GetHighlightTexture():SetAllPoints(b.icon)
    b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.15)
    b:SetPushedTexture(WHITE)
    b:GetPushedTexture():SetAllPoints(b.icon)
    b:GetPushedTexture():SetVertexColor(1, 0.85, 0.4, 0.25)
end

-- Rahmen finden, die einen Text zeigen oder deren Name ihn enthält (/mh suche)
function ns.FindFrames(what)
    what = what:lower()
    local hits = 0
    local function chain(f)
        local parts, cur, depth = {}, f, 0
        while cur and cur ~= UIParent and depth < 6 do
            parts[#parts + 1] = cur:GetName() or ("(ohne Namen: " .. (cur:GetObjectType() or "?") .. ")")
            cur = cur:GetParent()
            depth = depth + 1
        end
        return table.concat(parts, "  <  ")
    end
    local f = EnumerateFrames()
    while f and hits < 15 do
        local name = f.GetName and f:GetName()
        local found = name and name:lower():find(what, 1, true)
        if not found and f.GetRegions then
            for _, r in ipairs({ f:GetRegions() }) do
                if r.GetObjectType and r:GetObjectType() == "FontString" then
                    local ok, t = pcall(r.GetText, r)
                    if ok and type(t) == "string" and not ns.isSecret(t) and t:lower():find(what, 1, true) then
                        found = true
                        break
                    end
                end
            end
        end
        if found then
            hits = hits + 1
            ns.Print("|cffffd100" .. chain(f) .. "|r" .. (f:IsShown() and "" or " |cff888888(versteckt)|r"))
        end
        f = EnumerateFrames(f)
    end
    if hits == 0 then ns.Print("Nichts gefunden zu: " .. what) end
end

---------------------------------------------------------------------------
-- Holzrahmen aus Einzelteilen (9-Slice): vier feste Ecken, vier dehnbare
-- Leisten. Wie ein Bilderrahmen aus der Werkstatt – das Fenster darf jede
-- Größe haben, die Ecken bleiben scharf.
---------------------------------------------------------------------------
local WOOD = "Interface\\AddOns\\Mondhain\\media\\holzrahmen"
local WOOD_PARTS = { -- Ausschnitte auf dem Teile-Blatt (256 x 256)
    tl = { 0, 0.25, 0, 0.25 },     tr = { 0.25, 0.5, 0, 0.25 },
    bl = { 0.5, 0.75, 0, 0.25 },   br = { 0.75, 1, 0, 0.25 },
    top = { 0, 0.5, 0.25, 0.5 },   bottom = { 0.5, 1, 0.25, 0.5 },
    left = { 0, 0.25, 0.5, 1 },    right = { 0.25, 0.5, 0.5, 1 },
}
local BAND = 21 / 64 -- Mitte des Holzstrangs im Eckstück

local woodFrames = {}
-- Gewand kann einen eigenen Rahmen mitbringen (palette.frame, gleiches Teile-Blatt)
local function frameSheet()
    local pal = ns.ActivePalette and ns.ActivePalette()
    return (pal and type(pal.frame) == "string" and pal.frame) or WOOD
end
local layoutWood
function ns.RefreshWoodFrames()
    local tex = frameSheet()
    for _, w in ipairs(woodFrames) do
        if w.tex ~= tex then
            w.tex = tex
            for _, t in pairs(w.parts) do t:SetTexture(tex) end
        end
        layoutWood(w)
    end
end

function layoutWood(w)
    local f = w.owner
    local minDim = math.min(f:GetWidth(), f:GetHeight())
    -- Gewand-Rahmen mit großen Ecken (Krieger: Stacheln) kleiner zeichnen, damit die
    -- Ecken nicht über Zahlen liegen (Ben 01.12.)
    local pal = ns.ActivePalette and ns.ActivePalette()
    local k = (pal and pal.frame and pal.frameSize) or 1
    local c = math.max(8, math.min(w.size * k, minDim / 1.34))
    local o = c * BAND
    local p = w.parts
    for _, k in ipairs({ "tl", "tr", "bl", "br" }) do p[k]:SetSize(c, c) end
    p.tl:SetPoint("TOPLEFT", f, "TOPLEFT", -o, o)
    p.tr:SetPoint("TOPRIGHT", f, "TOPRIGHT", o, o)
    p.bl:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -o, -o)
    p.br:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", o, -o)
end

-- frame: das Fenster · size: Kantenlänge der Eckstücke (Standard 20)
function ns.WoodFrame(frame, size)
    if frame.mondhainWood then return frame.mondhainWood end
    local holder = CreateFrame("Frame", nil, frame)
    holder:SetAllPoints()
    holder:SetFrameLevel(frame:GetFrameLevel() + 4)
    local w = { owner = frame, size = size or 20, parts = {}, holder = holder, tex = frameSheet() }
    for key, tc in pairs(WOOD_PARTS) do
        local t = holder:CreateTexture(nil, "OVERLAY", nil, 5)
        t:SetTexture(frameSheet())
        t:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
        w.parts[key] = t
    end
    local p = w.parts
    p.top:SetPoint("TOPLEFT", p.tl, "TOPRIGHT");     p.top:SetPoint("BOTTOMRIGHT", p.tr, "BOTTOMLEFT")
    p.bottom:SetPoint("TOPLEFT", p.bl, "TOPRIGHT");  p.bottom:SetPoint("BOTTOMRIGHT", p.br, "BOTTOMLEFT")
    p.left:SetPoint("TOPLEFT", p.tl, "BOTTOMLEFT");  p.left:SetPoint("BOTTOMRIGHT", p.bl, "TOPRIGHT")
    p.right:SetPoint("TOPLEFT", p.tr, "BOTTOMLEFT"); p.right:SetPoint("BOTTOMRIGHT", p.br, "TOPRIGHT")
    layoutWood(w)
    frame:HookScript("OnSizeChanged", function() layoutWood(w) end)
    holder:SetShown(not ns.db or ns.db.woodFrames ~= false)
    frame.mondhainWood = w
    woodFrames[#woodFrames + 1] = w
    return w
end

---------------------------------------------------------------------------
-- Mondhain-Tafel (Ben 01.12.: Multibox, Fernsteuerung, Schlachtzugsteuerung
-- „mehr Mondhain“): dunkle Rinden-Tafel, Gewand-Rahmen, Überschrift in der
-- Akzentfarbe mit auslaufender Linie, Knöpfe mit warmem Rand
---------------------------------------------------------------------------
local PANEL_WHITE = "Interface\\Buttons\\WHITE8x8"
local function barkTex()
    local pal = ns.ActivePalette and ns.ActivePalette()
    local b = pal and pal.bark
    if type(b) == "string" then
        return b:find("\\") and b or ("Interface\\AddOns\\Mondhain\\media\\" .. b)
    end
    return "Interface\\AddOns\\Mondhain\\media\\stamm_mahagoni"
end
local function accent() if ns.Accent then return ns.Accent() end return 1, 0.49, 0.04 end

-- frame: Tafel · wood: Größe der Rahmen-Ecken (0 = ohne) · title: FontString (optional)
function ns.SkinPanel(frame, wood, title)
    if frame.mhPanel then return frame.mhPanel end
    local P = {}
    if frame.SetBackdrop then
        frame:SetBackdrop({ bgFile = PANEL_WHITE, edgeFile = PANEL_WHITE, edgeSize = 1 })
        frame:SetBackdropColor(0.035, 0.03, 0.025, 0.92)
        local r, g, b = accent()
        frame:SetBackdropBorderColor(r * 0.35, g * 0.35, b * 0.35, 1)
    end
    -- Rindenmaserung, sehr dunkel – gibt der Tafel Holz statt Plastik
    local grain = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    grain:SetPoint("TOPLEFT", 1, -1)
    grain:SetPoint("BOTTOMRIGHT", -1, 1)
    grain:SetTexture(barkTex(), "REPEAT", "REPEAT")
    grain:SetHorizTile(true); grain:SetVertTile(true)
    grain:SetVertexColor(0.22, 0.19, 0.16)
    grain:SetAlpha(0.55)
    P.grain = grain
    -- weicher Schatten nach innen (oben dunkler)
    local shade = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    shade:SetAllPoints(grain)
    shade:SetTexture(PANEL_WHITE)
    if shade.SetGradient and CreateColor then
        pcall(shade.SetGradient, shade, "VERTICAL", CreateColor(0, 0, 0, 0.05), CreateColor(0, 0, 0, 0.45))
    else
        shade:SetVertexColor(0, 0, 0, 0.25)
    end
    if wood and wood > 0 then P.wood = ns.WoodFrame(frame, wood) end
    if title then ns.SkinTitle(frame, title) end
    frame.mhPanel = P
    return P
end

function ns.SkinTitle(frame, fs)
    local r, g, b = accent()
    fs:SetTextColor(r, g, b)
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 1)
    local line = frame:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -3)
    line:SetPoint("RIGHT", frame, "RIGHT", -10, 0)
    line:SetTexture(PANEL_WHITE)
    if line.SetGradient and CreateColor then
        pcall(line.SetGradient, line, "HORIZONTAL", CreateColor(r, g, b, 0.8), CreateColor(r, g, b, 0))
    else
        line:SetVertexColor(r, g, b, 0.5)
    end
    return line
end

-- Textknopf im Tafel-Stil (auch für UIPanelButtonTemplate: Blizzard-Teile weg)
function ns.SkinTextButton(b)
    if b.mhSkinned then return end
    b.mhSkinned = true
    for _, k in ipairs({ "Left", "Middle", "Right", "LeftDisabled", "MiddleDisabled", "RightDisabled" }) do
        if b[k] and b[k].SetAlpha then b[k]:SetAlpha(0) end
    end
    for _, fn in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture" }) do
        local t = b[fn] and b[fn](b)
        if t then t:SetAlpha(0) end
    end
    if not b.SetBackdrop then Mixin(b, BackdropTemplateMixin) end
    b:SetBackdrop({ bgFile = PANEL_WHITE, edgeFile = PANEL_WHITE, edgeSize = 1 })
    b:SetBackdropColor(0.09, 0.075, 0.06, 0.95)
    local r, g, bl = accent()
    b:SetBackdropBorderColor(r * 0.5, g * 0.5, bl * 0.5, 1)
    local hl = b.GetHighlightTexture and b:GetHighlightTexture()
    if not hl then b:SetHighlightTexture(PANEL_WHITE); hl = b:GetHighlightTexture() end
    if hl then
        hl:SetTexture(PANEL_WHITE)
        hl:ClearAllPoints(); hl:SetPoint("TOPLEFT", 1, -1); hl:SetPoint("BOTTOMRIGHT", -1, 1)
        hl:SetVertexColor(r, g, bl, 0.16)
        if hl.SetBlendMode then hl:SetBlendMode("ADD") end
    end
    local fs = b.GetFontString and b:GetFontString()
    if fs then
        fs:SetTextColor(0.94, 0.87, 0.72)
        fs:SetShadowOffset(1, -1); fs:SetShadowColor(0, 0, 0, 1)
    end
end

---------------------------------------------------------------------------
-- Eingehende Heilung, Schilde und Heil-Absorbs an einem Lebensbalken
-- Die Balken hängen jeweils an der Füllkante des vorigen (Leben → eigene
-- Heilung → fremde Heilung → Schild). So rechnet das Spiel die Breiten selbst –
-- das klappt auch im Kampf, wenn Forever die Werte geheim hält.
---------------------------------------------------------------------------
local PRED_WHITE = "Interface\\Buttons\\WHITE8x8"
function ns.AttachHealPrediction(health)
    if health.mhPred then return health.mhPred end
    local clip = CreateFrame("Frame", nil, health)
    clip:SetAllPoints()
    clip:SetClipsChildren(true) -- Überheilung ragt nicht aus dem Balken
    clip:SetFrameLevel(health:GetFrameLevel() + 1)
    -- Schrift über die Vorschau heben
    local top = CreateFrame("Frame", nil, health)
    top:SetAllPoints()
    top:SetFrameLevel(health:GetFrameLevel() + 2)
    for _, r in ipairs({ health:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "FontString" then r:SetParent(top) end
    end
    local function bar(r, g, b, a, reverse)
        local s = CreateFrame("StatusBar", nil, clip)
        s:SetStatusBarTexture(PRED_WHITE)
        s:SetStatusBarColor(r, g, b, a)
        if reverse then s:SetReverseFill(true) end
        s:SetMinMaxValues(0, 1)
        s:SetValue(0)
        return s
    end
    local fill = health:GetStatusBarTexture()
    local P = { clip = clip, text = top }
    P.mine = bar(0.55, 1.00, 0.50, 0.60)          -- eigene Heilung: kräftig
    P.mine:SetPoint("TOPLEFT", fill, "TOPRIGHT")
    P.mine:SetPoint("BOTTOMLEFT", fill, "BOTTOMRIGHT")
    P.other = bar(0.25, 0.75, 0.35, 0.50)         -- fremde Heilung: blasser
    P.other:SetPoint("TOPLEFT", P.mine:GetStatusBarTexture(), "TOPRIGHT")
    P.other:SetPoint("BOTTOMLEFT", P.mine:GetStatusBarTexture(), "BOTTOMRIGHT")
    P.absorb = bar(0.85, 0.95, 1.00, 0.45)        -- Schild: heller Schimmer
    P.absorb:SetPoint("TOPLEFT", P.other:GetStatusBarTexture(), "TOPRIGHT")
    P.absorb:SetPoint("BOTTOMLEFT", P.other:GetStatusBarTexture(), "BOTTOMRIGHT")
    P.healAbs = bar(0.40, 0.02, 0.05, 0.80, true) -- Heil-Absorb: dunkelrot im Leben
    P.healAbs:SetPoint("TOPRIGHT", fill, "TOPRIGHT")
    P.healAbs:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
    -- Überheilung: helle Kante am rechten Rand (nur wenn die Werte lesbar sind)
    P.over = clip:CreateTexture(nil, "OVERLAY")
    P.over:SetTexture(PRED_WHITE)
    P.over:SetVertexColor(0.7, 1, 0.6, 0.9)
    P.over:SetPoint("TOPRIGHT")
    P.over:SetPoint("BOTTOMRIGHT")
    P.over:SetWidth(2)
    P.over:Hide()
    local function size()
        local w = health:GetWidth()
        if ns.isSecret(w) or not w or w <= 0 then return end
        for _, k in ipairs({ "mine", "other", "absorb", "healAbs" }) do P[k]:SetWidth(w) end
    end
    health:HookScript("OnSizeChanged", size)
    size()
    health.mhPred = P
    return P
end

-- nil → 0, ohne den Wert anzufassen (geheime Werte dürfen nicht geprüft werden)
local function nz(v) if type(v) == "nil" then return 0 end return v end

local function predGet(fn, ...)
    if not fn then return nil end
    local ok, v = pcall(fn, ...)
    if ok then return v end
end

function ns.UpdateHealPrediction(health, u)
    local P = health.mhPred
    if not P then return end
    if not u or not UnitExists(u) or (ns.db and ns.db.healPrediction == false) then
        for _, k in ipairs({ "mine", "other", "absorb", "healAbs" }) do P[k]:SetValue(0) end
        P.over:Hide()
        return
    end
    local maxHP = predGet(UnitHealthMax, u)
    if type(maxHP) == "nil" then maxHP = 1 end
    local all = predGet(UnitGetIncomingHeals, u)
    local mine = predGet(UnitGetIncomingHeals, u, "player")
    local absorb = predGet(UnitGetTotalAbsorbs, u)
    local healAbs = predGet(UnitGetTotalHealAbsorbs, u)
    for _, k in ipairs({ "mine", "other", "absorb", "healAbs" }) do pcall(P[k].SetMinMaxValues, P[k], 0, maxHP) end
    local readable = not (ns.isSecret(all) or ns.isSecret(mine))
    if readable then
        all, mine = all or 0, mine or 0
        if mine > all then mine = all end
        pcall(P.mine.SetValue, P.mine, mine)
        pcall(P.other.SetValue, P.other, all - mine)
    else
        -- geheim: alles in einem Abschnitt (Aufteilen bräuchte eine Rechnung)
        if not pcall(P.mine.SetValue, P.mine, nz(all)) then P.mine:SetValue(0) end
        P.other:SetValue(0)
    end
    if not pcall(P.absorb.SetValue, P.absorb, nz(absorb)) then P.absorb:SetValue(0) end
    if not pcall(P.healAbs.SetValue, P.healAbs, nz(healAbs)) then P.healAbs:SetValue(0) end
    local ok, over = pcall(function()
        local cur = UnitHealth(u) or 0
        return cur + (all or 0) + (absorb or 0) > maxHP and ((all or 0) + (absorb or 0)) > 0
    end)
    P.over:SetShown(ok and over and true or false)
end

-- Tooltip seitlich neben einen Knopf setzen, zur Bildschirmmitte hin
-- (nie über den Knopf, auch nicht am Bildschirmrand)
function ns.TooltipBeside(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    local cx, cy = owner:GetCenter()
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local s = owner:GetEffectiveScale() / UIParent:GetEffectiveScale()
    cx, cy = (cx or 0) * s, (cy or 0) * s
    local v = (cy > H / 2) and "TOP" or "BOTTOM"
    if cx < W / 2 then
        GameTooltip:SetPoint(v .. "LEFT", owner, v .. "RIGHT", 8, 0)
    else
        GameTooltip:SetPoint(v .. "RIGHT", owner, v .. "LEFT", -8, 0)
    end
end

-- Holzrahmen an/aus (Optionen)
function ns.SetWoodShown(on)
    for _, w in ipairs(woodFrames) do w.holder:SetShown(on) end
end

-- Tastennamen kurz machen: ALT-Q → a-Q, MOUSEWHEELDOWN → MwD, BUTTON4 → M4
function ns.ShortKey(key)
    if not key then return "" end
    local k = key:upper()
    k = k:gsub("ALT%-", "a-"):gsub("CTRL%-", "c-"):gsub("SHIFT%-", "s-")
    k = k:gsub("MOUSEWHEELUP", "MwU"):gsub("MOUSEWHEELDOWN", "MwD")
    k = k:gsub("MIDDLEMOUSE", "M3"):gsub("BUTTON(%d+)", "M%1")
    k = k:gsub("NUMPADPLUS", "N+"):gsub("NUMPADMINUS", "N-"):gsub("NUMPAD", "N")
    k = k:gsub("SPACE", "Spc"):gsub("ESCAPE", "Esc"):gsub("BACKSPACE", "Bs")
    k = k:gsub("PAGEUP", "PgU"):gsub("PAGEDOWN", "PgD"):gsub("INSERT", "Ins"):gsub("DELETE", "Del")
    return k
end

-- Geheime Werte (Midnight-Regeln) erkennen, ohne sie zu vergleichen
ns.isSecret = issecretvalue or function() return false end

-- Forever-Client-Patch 14.12.2026 (Build 1.60.1): das globale GetItemInfo ist
-- weg (nil) → GearScore und Post-Sammler brachen ab. Nicht global nachbauen
-- (Taint), die Module fragen hierüber.
ns.GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo or function() end

-- Ereignis gibt es in diesem Client? (Forever kennt z. B. UNIT_COMBO_POINTS und
-- LEARNED_SPELL_IN_TAB nicht – RegisterEvent wirft dann und bricht OnEnable ab.)
function ns.IsEventValid(event)
    if C_EventUtils and C_EventUtils.IsEventValid then
        local ok, v = pcall(C_EventUtils.IsEventValid, event)
        if ok and v ~= nil then return v and true or false end
    end
    return true
end

-- Ben 05.12.: Beim Boss-Pull sperrt Forever die Auren schon („Encounter“), bevor der
-- Kampf zählt. Dann sind Auren-Listen leer/geheim – das heißt NICHT „Buff fehlt“.
-- Alle „fehlt“-Prüfungen fragen deshalb hier statt nur InCombatLockdown().
local RESTRICT_KEYS = { "Combat", "Encounter", "ChallengeMode" }
local RESTRICT_CVARS = { "addonCombatRestrictionsForced", "addonEncounterRestrictionsForced" }
function ns.Restricted()
    if InCombatLockdown() then return true end
    local R, E = C_RestrictedActions, Enum and Enum.AddOnRestrictionType
    if R and R.GetAddOnRestrictionState and E then
        for _, k in ipairs(RESTRICT_KEYS) do
            if E[k] ~= nil then
                local ok, s = pcall(R.GetAddOnRestrictionState, E[k])
                if ok and type(s) == "number" and not ns.isSecret(s) and s > 0 then return true end
            end
        end
    end
    if C_CVar and C_CVar.GetCVarBool then
        for _, cv in ipairs(RESTRICT_CVARS) do
            local ok, v = pcall(C_CVar.GetCVarBool, cv)
            if ok and v == true then return true end
        end
    end
    if IsEncounterInProgress then
        local ok, v = pcall(IsEncounterInProgress)
        if ok and v == true then return true end
    end
    if UnitAffectingCombat then
        local ok, v = pcall(UnitAffectingCombat, "player")
        if ok and v == true then return true end
    end
    return false
end

-- 30.11. (Ben: Einheitenfenster im Kampf eingefroren): Auren wie ElvUI über
-- „Plätze“ lesen (C_UnitAuras.GetAuraSlots/GetAuraDataBySlot) – die liefern im
-- Kampf weiter Daten (Felder ggf. verschlüsselt); sonst die alte Liste.
-- fn(data, n) je Aura; gibt fn true zurück, wird abgebrochen. Ein Fehler in fn
-- betrifft nur diese eine Aura.
function ns.ForEachAura(unit, filter, fn)
    local U = C_UnitAuras
    if not U then return 0 end
    local n, stop = 0, false
    local function each(data)
        if stop or not data then return end
        n = n + 1
        local ok, r = pcall(fn, data, n)
        if ok and r == true then stop = true end
    end
    if U.GetAuraSlots and U.GetAuraDataBySlot then
        local function slots(token, ...)
            for i = 1, select("#", ...) do
                if stop then return nil end
                local ok, data = pcall(U.GetAuraDataBySlot, unit, (select(i, ...)))
                if ok then each(data) end
            end
            return token
        end
        local okS, token = pcall(function() return slots(U.GetAuraSlots(unit, filter)) end)
        if okS then
            local guard = 0
            while token and not stop and guard < 20 do
                guard = guard + 1
                local okT, t2 = pcall(function() return slots(U.GetAuraSlots(unit, filter, nil, token)) end)
                if not okT then break end
                token = t2
            end
            return n
        end
    end
    if U.GetAuraDataByIndex then
        for i = 1, 40 do
            if stop then break end
            local ok, data = pcall(U.GetAuraDataByIndex, unit, i, filter)
            if not ok or not data then break end
            each(data)
        end
    end
    return n
end

-- Kleiner Hinweiskasten oben mit „Fertig“-Knopf (Wandeltasten, Vorrat …)
function ns.MakeBanner(title, desc, r, g, b, onDone)
    local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    f:SetSize(500, 64)
    f:SetPoint("TOP", 0, -120)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    f:SetBackdropColor(unpack(ns.colors.background))
    f:SetBackdropBorderColor(r, g, b, 0.8)
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", 14, -10)
    t:SetText(title)
    t:SetTextColor(r, g, b)
    local d = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -6)
    d:SetPoint("RIGHT", -100, 0)
    d:SetJustifyH("LEFT")
    d:SetText(desc)
    local done = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    done:SetSize(80, 22)
    done:SetPoint("RIGHT", -10, 0)
    done:SetText("Fertig")
    done:SetScript("OnClick", onDone)
    f.done = done
    f:Hide()
    return f
end

---------------------------------------------------------------------------
-- Spiel-Ereignisse
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
local eventHandlers = {}

-- Ben 27.11. 06:12: Einloggen mitten im Kampf – geschützte Einstellungen
-- (Einheiten-Wächter, Knopf-Belegungen) gehen erst danach. Hier sammeln.
local afterCombat = {}
local acFrame = CreateFrame("Frame")
acFrame:SetScript("OnEvent", function(self)
    local list = afterCombat
    afterCombat = {}
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    for _, fn in ipairs(list) do pcall(fn) end
end)
-- Versionen: Paket (Release-Tag) und die einzelnen Add-ons
function ns.VersionText()
    local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    if not meta then return "" end
    local function v(name, key)
        local ok, r = pcall(meta, name, key or "Version")
        return ok and r or nil
    end
    local parts = {}
    local pack = v("Mondhain", "X-Paket")
    if pack then parts[#parts + 1] = "|cffffd100Paket " .. pack .. "|r" end
    parts[#parts + 1] = "Mondhain " .. (v("Mondhain") or "?")
    for _, a in ipairs({ { "Mondhain_Paladin", "Paladin" }, { "Mondhain_Multibox", "Multibox" }, { "Greifzeit", "Greifzeit" } }) do
        local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(a[1])) or (IsAddOnLoaded and IsAddOnLoaded(a[1]))
        if loaded then parts[#parts + 1] = a[2] .. " " .. (v(a[1]) or "?") end
    end
    return table.concat(parts, "  ·  ")
end

function ns.AfterCombat(fn)
    if not InCombatLockdown() then return fn() end
    afterCombat[#afterCombat + 1] = fn
    acFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
end


---------------------------------------------------------------------------
-- Leistungsmessung (Ben 14.12.: „Mondhain ruckelt“) – /mh last
-- ns.Timed umhüllt Dauerläufer der Module; kostet nichts, solange keine Messung läuft.
---------------------------------------------------------------------------
ns.prof = {}
local dps = debugprofilestop
local function profAdd(name, ms, kb)
    local p = ns.prof[name]
    if not p then p = { t = 0, n = 0, max = 0, kb = 0 }; ns.prof[name] = p end
    p.t, p.n = p.t + ms, p.n + 1
    if kb and kb > 0 then p.kb = p.kb + kb end
    if ms > p.max then p.max = ms end
end
ns.ProfAdd = profAdd
local gcc = collectgarbage
function ns.Timed(name, fn)
    if type(fn) ~= "function" then return fn end
    return function(...)
        if not ns.profOn then return fn(...) end
        local s, m = dps(), gcc("count")
        local a, b, c, d = fn(...)
        profAdd(name, dps() - s, gcc("count") - m)
        return a, b, c, d
    end
end
function ns.ProfileRun(secs)
    secs = secs or 10
    wipe(ns.prof)
    ns.profOn = true
    -- Ben 14.12.: Rechenzeit war winzig → auch Speicher-Müll (Aufräum-Ruckler) und
    -- lange Bilder zählen
    local function mem()
        local t = {}
        if UpdateAddOnMemoryUsage then pcall(UpdateAddOnMemoryUsage) end
        local get = (C_AddOns and C_AddOns.GetAddOnMemoryUsage) or GetAddOnMemoryUsage
        for i = 1, C_AddOns.GetNumAddOns() do
            local name = C_AddOns.GetAddOnInfo(i)
            if C_AddOns.IsAddOnLoaded(i) and get then
                local ok, v = pcall(get, name)
                if ok and type(v) == "number" then t[name] = v end
            end
        end
        return t, collectgarbage("count")
    end
    local mem0, lua0 = mem()
    local frames, hitch, worst = 0, 0, 0
    local hf = ns.profHitch or CreateFrame("Frame")
    ns.profHitch = hf
    hf:SetScript("OnUpdate", function(_, el)
        frames = frames + 1
        if el > 0.1 then hitch = hitch + 1 end
        if el > worst then worst = el end
    end)
    local P = C_AddOnProfiler
    ns.Print(("Messe %d Sekunden … einfach normal weiterspielen."):format(secs))
    C_Timer.After(secs, function()
        ns.profOn = false
        local rows = {}
        local total = 0
        for k, p in pairs(ns.prof) do rows[#rows + 1] = { k = k, p = p }; total = total + p.t end
        table.sort(rows, function(a, b) return a.p.kb > b.p.kb end)   -- Ben 14.12.: Müll zuerst
        local lines = { ("Mondhain in %d s: %.0f ms gesamt (%.1f ms pro Sekunde)"):format(secs, total, total / secs) }
        hf:SetScript("OnUpdate", nil)
        local mem1, lua1 = mem()
        local churn = {}
        for k, v in pairs(mem1) do
            local d = v - (mem0[k] or v)
            if d > 0 then churn[#churn + 1] = { k, d } end
        end
        table.sort(churn, function(a, b) return a[2] > b[2] end)
        lines[#lines + 1] = ("Bilder: %d (%.0f pro Sekunde) · Ruckler über 100 ms: %d · längstes Bild: %.0f ms"):format(
            frames, frames / secs, hitch, worst * 1000)
        lines[#lines + 1] = ("Lua-Speicher gesamt: %.1f MB, Änderung %+.0f KB in %d s"):format(lua1 / 1024, lua1 - lua0, secs)
        lines[#lines + 1] = "— Speicher-Zuwachs (KB pro Sekunde) —"
        for i = 1, math.min(6, #churn) do
            lines[#lines + 1] = ("%7.1f  %s (%.1f MB)"):format(churn[i][2] / secs, churn[i][1], (mem1[churn[i][1]] or 0) / 1024)
        end
        local kbSum = 0
        for _, r in ipairs(rows) do kbSum = kbSum + r.p.kb end
        lines[#lines + 1] = ("— Mondhain-Teile nach Speicher-Müll (davon erfasst: %.1f KB/s) —"):format(kbSum / secs)
        for i = 1, math.min(10, #rows) do
            local r = rows[i]
            lines[#lines + 1] = ("%6.1f KB/s  %4.1f ms/s  %5d×  %s"):format(r.p.kb / secs, r.p.t / secs, r.p.n, r.k)
        end
        -- Vergleich mit anderen Addons, wenn das Spiel es kann
        if P and P.GetAddOnMetric and Enum and Enum.AddOnProfilerMetric then
            local m = Enum.AddOnProfilerMetric.RecentAverageTime or Enum.AddOnProfilerMetric.SessionAverageTime
            local list = {}
            for i = 1, C_AddOns.GetNumAddOns() do
                local name = C_AddOns.GetAddOnInfo(i)
                if C_AddOns.IsAddOnLoaded(i) then
                    local ok, v = pcall(P.GetAddOnMetric, name, m)
                    if ok and type(v) == "number" then list[#list + 1] = { name, v } end
                end
            end
            table.sort(list, function(a, b) return a[2] > b[2] end)
            lines[#lines + 1] = "— Addons (Spiel-Messung, ms pro Bild) —"
            for i = 1, math.min(8, #list) do lines[#lines + 1] = ("%6.2f  %s"):format(list[i][2], list[i][1]) end
        end
        local text = table.concat(lines, "\n")
        if ns.ShowDiag then ns.ShowDiag(text, 40 + #lines * 15) else ns.Print(text) end
    end)
end

function ns.RegisterEvent(event, func)
    if not eventHandlers[event] then
        -- unbekanntes Ereignis: still auslassen statt das ganze Modul abzubrechen
        if not ns.IsEventValid(event) or not pcall(events.RegisterEvent, events, event) then return end
        eventHandlers[event] = {}
    end
    table.insert(eventHandlers[event], func)
end

events:SetScript("OnEvent", function(_, event, ...)
    local list = eventHandlers[event]
    if not list then return end
    -- ein fehlerhafter Empfänger darf die anderen nicht abschneiden
    -- (sonst fehlen z. B. die Kampf-Schwerter, wenn ein Modul davor stolpert)
    for i = 1, #list do
        local s, m0 = ns.profOn and dps(), ns.profOn and collectgarbage("count")
        local ok, err = pcall(list[i], event, ...)
        if s then profAdd("Ereignis " .. event, dps() - s, collectgarbage("count") - m0) end
        if not ok then
            local h = geterrorhandler and geterrorhandler()
            if h then C_Timer.After(0, function() h(err) end) end
        end
    end
end)

-- Ben 14.12. („Mondhain fühlt sich schwer an“): Ereignisse nur für bestimmte
-- Einheiten – das Spiel filtert selbst (wie ElvUI/oUF), Namensplaketten und
-- fremde Raidmitglieder kommen gar nicht erst in Lua an. Höchstens 2 Einheiten.
function ns.RegisterUnitEvent(event, unit1, unit2, func)
    if type(unit2) == "function" then func, unit2 = unit2, nil end
    if not ns.IsEventValid(event) then return end
    local f = CreateFrame("Frame")
    local okReg
    if unit2 then okReg = pcall(f.RegisterUnitEvent, f, event, unit1, unit2)
    else okReg = pcall(f.RegisterUnitEvent, f, event, unit1) end
    if not okReg then return end
    local label = "Ereignis " .. event .. " (" .. unit1 .. ")"
    f:SetScript("OnEvent", function(_, e, ...)
        local s, m0 = ns.profOn and dps(), ns.profOn and collectgarbage("count")
        local ok, err = pcall(func, e, ...)
        if s then profAdd(label, dps() - s, collectgarbage("count") - m0) end
        if not ok then
            local h = geterrorhandler and geterrorhandler()
            if h then C_Timer.After(0, function() h(err) end) end
        end
    end)
    return f
end

---------------------------------------------------------------------------
-- Je Charakter (Ben 30.11.): Wächter, Vorratsleiste, Mouseover-Plätze und das
-- Gewand gehören zum Charakter. Ein neuer Charakter startet leer mit
-- Grundeinstellungen; Fensterplätze und alles andere bleiben für alle gleich.
-- Beim Laden werden die Teile des Charakters eingesetzt, beim Abmelden wieder
-- in sein Fach gelegt (die Module merken davon nichts).
---------------------------------------------------------------------------
local CHAR_KEYS = { "tracker", "watch", "itemBar", "mouseover", "buffButton" }   -- buffButton: Ben 04.12.
-- einzelne Felder in sonst gemeinsamen Bereichen (Gewand; Wandeltasten, Ben 30.11. 20:18)
local CHAR_SUB = {
    branch = { "palette", "palettePicked", "paletteAuto", "crest" },
    actionBars = { "wandel" },
}
local function charKey()
    local n = UnitName("player") or "?"
    local r = (GetNormalizedRealmName and GetNormalizedRealmName()) or (GetRealmName and GetRealmName()) or ""
    return n .. "-" .. r
end
local function moveSub(fromDB, toCD)
    for sect, keys in pairs(CHAR_SUB) do
        local src = fromDB[sect] or {}
        toCD[sect] = toCD[sect] or {}
        for _, k in ipairs(keys) do toCD[sect][k] = src[k]; src[k] = nil end
    end
end
function ns.CharSwapIn()
    MondhainDB.chars = MondhainDB.chars or {}
    if not MondhainDB.charsInit then
        -- bisherige Einstellungen gehören dem bisherigen Hauptcharakter: dem ersten
        -- Druiden oder Paladin, der sich anmeldet (Ben bzw. Steve)
        local legacy = {}
        for _, k in ipairs(CHAR_KEYS) do legacy[k] = MondhainDB[k]; MondhainDB[k] = nil end
        moveSub(MondhainDB, legacy)
        MondhainDB.legacyChar = legacy
        MondhainDB.charsInit = true
        MondhainDB.wandelMigrated = true
    end
    if not MondhainDB.wandelMigrated then
        -- 1.25: Wandeltasten kamen später dazu – sie warten auf den ersten Druiden
        MondhainDB.pendingWandel = MondhainDB.actionBars and MondhainDB.actionBars.wandel
        if MondhainDB.actionBars then MondhainDB.actionBars.wandel = nil end
        MondhainDB.wandelMigrated = true
    end
    local key = charKey()
    local cd = MondhainDB.chars[key]
    if not cd then
        local _, class = UnitClass("player")
        if MondhainDB.legacyChar and (class == "DRUID" or class == "PALADIN") then
            cd = MondhainDB.legacyChar
            MondhainDB.legacyChar = nil
        else
            cd = {}
            ns.freshChar = true
        end
        MondhainDB.chars[key] = cd
    end
    for sect in pairs(CHAR_SUB) do cd[sect] = cd[sect] or {} end
    if MondhainDB.pendingWandel and cd.actionBars.wandel == nil and select(2, UnitClass("player")) == "DRUID" then
        cd.actionBars.wandel = MondhainDB.pendingWandel
        MondhainDB.pendingWandel = nil
    end
    ns.charDB, ns.charKey = cd, key
    for _, k in ipairs(CHAR_KEYS) do MondhainDB[k] = cd[k] end
    for sect, keys in pairs(CHAR_SUB) do
        MondhainDB[sect] = MondhainDB[sect] or {}
        for _, k in ipairs(keys) do MondhainDB[sect][k] = cd[sect][k] end
    end
end
function ns.CharSwapOut()
    local cd = ns.charDB
    if not (cd and MondhainDB) then return end
    for _, k in ipairs(CHAR_KEYS) do cd[k] = MondhainDB[k]; MondhainDB[k] = nil end
    moveSub(MondhainDB, cd)
end
ns.RegisterEvent("PLAYER_LOGOUT", function() ns.CharSwapOut() end)

ns.RegisterEvent("ADDON_LOADED", function(_, name)
    if name ~= ADDON then return end
    MondhainDB = MondhainDB or {}

    -- Umzug alter Einstellungen
    local v = MondhainDB.version or 0
    if v < 2 and MondhainDB.questTracker then
        MondhainDB.questTracker.width = nil -- v0.2.0 hatte 520 Breite gespeichert
    end
    if MondhainDB.actionBars and MondhainDB.actionBars.park and not MondhainDB.parkScaled then
        if not MondhainDB.actionBars.park.scale then MondhainDB.actionBars.park.scale = 0.8 end
        MondhainDB.parkScaled = true
    end
    if v < 3 then
        -- v0.10.0: Leiste 4/5 entfallen, Leiste 6 wird zur Parkleiste,
        -- der Gestalt-Balken wird durch die Gestaltleiste ersetzt
        if MondhainDB.formIndicator then MondhainDB.formIndicator.enabled = false end
        if MondhainDB.actionBars then
            MondhainDB.actionBars.bar4 = nil
            MondhainDB.actionBars.bar5 = nil
            MondhainDB.actionBars.bar6 = nil
        end
    end
    MondhainDB.version = 3

    -- v0.8.6: eigene Aktionstasten erzeugen unter den Midnight-Regeln Fehler
    -- (Abklingzeiten sind „geheime Werte“). Vorerst abschalten, Blizzard-Leisten zurück.
    if (MondhainDB.abVersion or 0) < 1 then
        MondhainDB.actionBars = MondhainDB.actionBars or {}
        MondhainDB.actionBars.enabled = false
        MondhainDB.actionBars.hideBlizzard = false
        MondhainDB.abVersion = 1
    end
    -- v0.9.0: eigene, Midnight-taugliche Tasten → wieder einschalten
    if MondhainDB.abVersion < 2 then
        MondhainDB.actionBars.enabled = true
        MondhainDB.actionBars.hideBlizzard = true
        MondhainDB.abVersion = 2
    end

    -- v0.13.0: Vorratsleiste wird selbst gebaut – automatisches Auffüllen einmalig aus
    if (MondhainDB.itemVersion or 0) < 1 and MondhainDB.itemBar and MondhainDB.itemBar.cats then
        for k in pairs(MondhainDB.itemBar.cats) do MondhainDB.itemBar.cats[k] = false end
    end
    MondhainDB.itemVersion = 1

    -- v0.19.2: Wurzelbett etwas höher (nur wenn noch der alte Standardwert drinsteht)
    if MondhainDB.root and MondhainDB.root.bedHeight == 210 then MondhainDB.root.bedHeight = 240 end

    -- v0.24.0: Nachtelfen-Grafiken – Ast ungefärbt, Stamm als Rinde
    if (MondhainDB.branchVersion or 0) < 1 then
        if MondhainDB.branch then
            MondhainDB.branch.tint = nil
            MondhainDB.branch.fillColor = nil
            MondhainDB.branch.fillAlpha = nil
        end
        MondhainDB.branchVersion = 1
    end
    -- v0.25.0: Ast schlanker, Schwung/Zauber schweben darüber
    if (MondhainDB.branchVersion or 0) < 2 then
        local b = MondhainDB.branch
        if b and (b.thickness == 22 or b.thickness == 34) then b.thickness = 28 end
        MondhainDB.branchVersion = 2
    end
    -- v0.26.0: Mahagoni statt Violett
    if (MondhainDB.branchVersion or 0) < 3 then
        if MondhainDB.branch then MondhainDB.branch.palette = "mahagoni" end
        MondhainDB.branchVersion = 3
    end
    -- v0.27.0: Irrlichter aus (passten nicht), Efeu statt leuchtender Blätter
    if (MondhainDB.branchVersion or 0) < 4 then
        if MondhainDB.branch then MondhainDB.branch.wisps = false end
        MondhainDB.branchVersion = 4
    end
    -- v0.34.4: Stärkungen über Blizzards eigene Leiste (Forever gibt sie im Kampf
    -- an Addons nicht heraus) – im Mondhain-Look an Mondhains Platz
    if (MondhainDB.auraVersion or 0) < 1 then
        if MondhainDB.auras then
            MondhainDB.auras.blizzardMode = true
            MondhainDB.auras.hideBlizzard = false
        end
        MondhainDB.auraVersion = 1
    end
    ns.CharSwapIn()
    merge(MondhainDB, ns.defaults)
    ns.db = MondhainDB

    -- v0.10.1: einmalig die Grundaufstellung setzen (unten links Chat + Karte,
    -- Mitte Leisten, unten rechts Questtracker)
    -- v0.10.2: größere Karte, Parkleiste höher → Grundaufstellung erneut
    if (MondhainDB.layoutVersion or 0) < 2 and ns.ApplyDefaultLayout then
        if (MondhainDB.minimapFrame.size or 0) < 200 then MondhainDB.minimapFrame.size = 200 end
        ns.ApplyDefaultLayout()
        MondhainDB.layoutVersion = 2
    end
    -- v0.15.0: Einheitenfenster – Gestaltleiste unter den Spieler, über den Leisten
    -- zuerst Schwungtimer, darüber Zauberbalken (nur diese Plätze werden neu gesetzt)
    if (MondhainDB.layoutVersion or 0) < 4 and ns.CenterStackPoints then
        ns.CenterStackPoints(MondhainDB)
        MondhainDB.layoutVersion = 4
    end
    -- v0.10.3: Schwungtimer dazu – nur seine Plätze setzen, der Rest bleibt, wie du ihn hast
    if (MondhainDB.layoutVersion or 0) < 3 and ns.DefaultSwingPoints then
        if not (MondhainDB.blizz.swingMain and MondhainDB.blizz.swingMain.point) then
            ns.DefaultSwingPoints(MondhainDB)
        end
        MondhainDB.layoutVersion = 3
    end
    -- v0.16.0: Absteigen-Knopf neben Leiste 1 (nur dieser Platz)
    if (MondhainDB.layoutVersion or 0) < 5 and ns.DefaultLeavePoint then
        ns.DefaultLeavePoint(MondhainDB)
        MondhainDB.layoutVersion = 5
    end
    -- v0.19.0: Wurzel – Leisten ein Stück höher, damit die EP-Ranke darunter in der Mulde liegt
    if (MondhainDB.layoutVersion or 0) < 6 and ns.RootShift then
        ns.RootShift(MondhainDB)
        MondhainDB.layoutVersion = 6
    end
    -- v0.22.0: ruhige Mitte – Ranken in der Mitte aus (Bogen, Triebe, EP-Ranke),
    -- dafür Grund hinter den Leisten und EP-Balken; Schwung/Zauber stapeln sich darüber
    if (MondhainDB.layoutVersion or 0) < 7 then
        local r = MondhainDB.root
        r.arch, r.shoots, r.xp = false, false, false
        for _, k in ipairs({ "swingMain", "cast", "swingOff", "swingRanged" }) do
            if MondhainDB.blizz[k] then MondhainDB.blizz[k].free = nil end
        end
        MondhainDB.layoutVersion = 7
    end

    for _, mod in ipairs(ns.modules) do
        if mod.OnInitialize then xpcall(function() mod:OnInitialize() end, geterrorhandler()) end
    end
end)

ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
    if ns.db and not ns.db.locked then ns.SetUnlocked(false) end
end)

---------------------------------------------------------------------------
-- Blizzards Bearbeitungsmodus: Blizzard-Fenster, die Mondhain ersetzt, nicht
-- als Vorschau zeigen (sonst stehen Spieler/Ziel/Gruppe doppelt im Bild).
-- Mondhains eigene Teile verschiebt man mit /mh verschieben.
---------------------------------------------------------------------------
local function replacedFrames()
    local list = {}
    local d = ns.db
    if d.unitFrames.enabled and d.unitFrames.hideBlizzard ~= false then
        for _, n in ipairs({ "PlayerFrame", "TargetFrame", "TargetFrameToT", "PetFrame", "FocusFrame" }) do list[#list + 1] = n end
    end
    if d.groupFrames.enabled and d.groupFrames.hideBlizzard ~= false then
        for _, n in ipairs({ "PartyFrame", "CompactPartyFrame", "CompactRaidFrameContainer", "CompactRaidFrameManager" }) do list[#list + 1] = n end
    end
    if d.auras.enabled and d.auras.hideBlizzard ~= false then
        for _, n in ipairs({ "BuffFrame", "DebuffFrame" }) do list[#list + 1] = n end
    end
    return list
end
local function editModePreviews(hide)
    for _, n in ipairs(replacedFrames()) do
        local f = _G[n]
        if f and f.SetAlpha then pcall(f.SetAlpha, f, hide and 0 or 1) end
    end
end

-- Blizzards HUD-Bearbeitungsmodus wird in Forever erst später geladen (beim
-- Login gibt es EditModeManagerFrame noch nicht – darum griff bisher keiner
-- der Haken). Wer sich daran hängen will, meldet sich hier an und wird
-- aufgerufen, sobald das Fenster existiert.
local emWaiting, emWatch = {}, nil
local function emReady()
    local em = _G.EditModeManagerFrame
    if not (type(em) == "table" and em.HookScript) then return false end
    local list = emWaiting
    emWaiting = {}
    for _, fn in ipairs(list) do xpcall(fn, geterrorhandler(), em) end
    return true
end
function ns.OnEditMode(fn)
    local em = _G.EditModeManagerFrame
    if type(em) == "table" and em.HookScript then fn(em) return end
    emWaiting[#emWaiting + 1] = fn
    if emWatch then return end
    emWatch = CreateFrame("Frame")
    emWatch:RegisterEvent("ADDON_LOADED")
    emWatch:SetScript("OnEvent", function(self) if emReady() then self:UnregisterAllEvents() end end)
    -- Sicherheitsnetz, falls das Fenster ohne eigenes Laden entsteht
    local ticker
    ticker = C_Timer.NewTicker(1, function()
        if emReady() then ticker:Cancel(); emWatch:UnregisterAllEvents() end
    end)
end

ns.RegisterEvent("PLAYER_LOGIN", function()
    ns.OnEditMode(function(em)
        if em.mhPreviews then return end
        em.mhPreviews = true
        em:HookScript("OnShow", function() editModePreviews(true) end)
        em:HookScript("OnHide", function() editModePreviews(false) end)
        if em:IsShown() then editModePreviews(true) end
    end)
end)

ns.RegisterEvent("PLAYER_LOGIN", function()
    C_Timer.After(1, function() pcall(ns.ApplyDeselect); pcall(ns.ApplyErrorFilter) end)
    ns.db.locked = true
    -- Kein Andocken an Blizzards Bearbeitungsmodus mehr: dessen Rückrufe liefen
    -- sonst in Mondhain-Code und könnten Blizzards Kette „verschmutzen“.
    -- Verschieben läuft über Mondhains eigenen Modus (Minikarten-Knopf, /mh verschieben).
    local function start()
        for _, mod in ipairs(ns.modules) do
            -- Fehler in einem Modul melden, aber die anderen trotzdem starten
            if mod.OnEnable then xpcall(function() mod:OnEnable() end, geterrorhandler()) end
        end
        local GM = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
        local pk = GM and select(2, pcall(GM, "Mondhain", "X-Paket"))
        ns.Print(("geladen%s. |cffffd100/mh|r für Optionen, |cffffd100/mh hilfe|r für Befehle."):format(
            type(pk) == "string" and (" (Paket " .. pk .. ")") or ""))
    end
    -- Ben 27.11. 06:14: mit Aggro eingeloggt → Blizzard sperrt das Umbauen
    -- (Blizzard-Rahmen ausblenden, Fenster einrichten). Halbfertig ist schlimmer
    -- als kurz Blizzards Oberfläche: Mondhain startet dann nach dem Kampf.
    if InCombatLockdown() then
        ns.Print("im Kampf eingeloggt – Mondhain richtet sich nach dem Kampf ein.")
        ns.AfterCombat(start)
    else
        start()
    end
end)

---------------------------------------------------------------------------
-- Chatbefehle
---------------------------------------------------------------------------
-- Blizzards eingebauter Schadensmesser (Ben 25.11. 11:01: „zeigt nichts mehr an“).
-- Mondhain fasst ihn nirgends gezielt an; damit er nicht unter Ast/Stamm
-- (Hintergrund-Ebene) oder außerhalb des Bildes landet: prüfen und richten.
local function meterFrames()
    local list = {}
    for _, n in ipairs({ "DamageMeter" }) do
        if _G[n] then list[#list + 1] = { n, _G[n] } end
    end
    for i = 1, 6 do
        local n = "DamageMeterSessionWindow" .. i
        if _G[n] then list[#list + 1] = { n, _G[n] } end
    end
    return list
end
function ns.DamageMeterCheck(verbose)
    local say = verbose and ns.Print or function() end
    if C_DamageMeter and C_DamageMeter.IsDamageMeterAvailable then
        local ok, avail, why = pcall(C_DamageMeter.IsDamageMeterAvailable)
        if ok then
            say(("Schadensmesser: Daten %s%s"):format(avail and "|cff7fff7fverfügbar|r" or "|cffff5555nicht verfügbar|r",
                (why and why ~= "") and (" – " .. tostring(why)) or ""))
        end
    else
        say("Schadensmesser: keine Schnittstelle C_DamageMeter in diesem Client")
    end
    if C_DamageMeter and C_DamageMeter.GetAvailableCombatSessions then
        local ok, list = pcall(C_DamageMeter.GetAvailableCombatSessions)
        if ok then say(("  Kampfabschnitte gespeichert: %s"):format(type(list) == "table" and #list or tostring(list))) end
    end
    if GetCVar then
        for _, cv in ipairs({ "damageMeterEnabled", "showDamageMeter" }) do
            local ok, v = pcall(GetCVar, cv)
            if ok and v ~= nil then say(("  Einstellung %s = %s"):format(cv, tostring(v))) end
        end
    end
    local list = meterFrames()
    if #list == 0 then
        say("  Kein Fenster gefunden – im Spiel unter Optionen den Schadensmesser einschalten.")
        return
    end
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    for _, it in ipairs(list) do
        local n, f = it[1], it[2]
        if not (f.IsForbidden and f:IsForbidden()) then
            local p = f:GetParent()
            local pn = p and (p.GetName and p:GetName() or "?") or "–"
            local l, b = f:GetLeft(), f:GetBottom()
            -- Inhalt: sichtbare Kinder (Balkenbereich) zählen
            local kids, shownKids = 0, 0
            for _, c in ipairs({ f:GetChildren() }) do
                kids = kids + 1
                if c:IsShown() then shownKids = shownKids + 1 end
            end
            say(("  %s: %s, Alpha %.2f, Ebene %s/%d, Eltern %s, Lage %s, Größe %dx%d, Teile %d/%d sichtbar"):format(n,
                f:IsShown() and (f:IsVisible() and "sichtbar" or "an, aber Eltern aus") or "aus",
                f:GetAlpha(), f:GetFrameStrata(), f:GetFrameLevel(), pn,
                l and ("%d,%d"):format(l, b) or "?", f:GetWidth() or 0, f:GetHeight() or 0, shownKids, kids))
            if not InCombatLockdown() then
                -- nicht unter Mondhains Hintergrund-Ebene
                if f:GetFrameStrata() == "BACKGROUND" then f:SetFrameStrata("LOW") end
                if f:GetAlpha() < 0.05 then f:SetAlpha(1) end
                if p and p ~= UIParent and not p:IsVisible() and n == "DamageMeter" then f:SetParent(UIParent) end
                -- außerhalb des Bildes: zurück an den rechten Rand
                if l and b and (l > W - 20 or b > H - 20 or l + f:GetWidth() < 20 or b + f:GetHeight() < 20) then
                    f:ClearAllPoints()
                    f:SetPoint("RIGHT", UIParent, "RIGHT", -40, 0)
                    say("    → war außerhalb des Bildes, zurückgeholt")
                end
            end
        end
    end
end
-- leise beim Einloggen und wenn Blizzard den Messer lädt
do
    local mf = CreateFrame("Frame")
    mf:RegisterEvent("PLAYER_ENTERING_WORLD")
    mf:RegisterEvent("ADDON_LOADED")
    mf:SetScript("OnEvent", function(_, e, name)
        if e == "ADDON_LOADED" and name ~= "Blizzard_DamageMeter" then return end
        C_Timer.After(2, function() pcall(ns.DamageMeterCheck, false) end)
    end)
end

-- 29.11.: /mh last – welches Add-on wie viel Zeit pro Bild braucht
-- (Blizzards Add-on-Messung, falls Forever sie hat) und welche
-- Bearbeitungsmodus-Teile keine Mitte haben (Warnung „centerX nil“).
function ns.Performance()
    local P, E = C_AddOnProfiler, Enum and Enum.AddOnProfilerMetric
    if not (P and P.GetAddOnMetric and E) then
        ns.Print("Diese Spielversion hat keine Add-on-Messung (C_AddOnProfiler fehlt).")
    else
        local rows = {}
        local n = (C_AddOns and C_AddOns.GetNumAddOns or GetNumAddOns)()
        for i = 1, n do
            local name = (C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo)(i)
            local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded)(i)
            if name and loaded then
                local ok, avg = pcall(P.GetAddOnMetric, name, E.RecentAverageTime)
                local _, peak = pcall(P.GetAddOnMetric, name, E.PeakTime)
                local _, o10 = pcall(P.GetAddOnMetric, name, E.CountTimeOver10Ms)
                local _, o50 = pcall(P.GetAddOnMetric, name, E.CountTimeOver50Ms)
                if ok and avg then rows[#rows + 1] = { name, avg, peak or 0, o10 or 0, o50 or 0 } end
            end
        end
        table.sort(rows, function(a, b) return a[2] > b[2] end)
        ns.Print("Zeit pro Bild (Schnitt zuletzt · Spitze · Bilder über 10/50 ms):")
        for i = 1, math.min(10, #rows) do
            local r = rows[i]
            print(string.format("  %-22s %6.2f ms · %6.1f ms · %d / %d", r[1], r[2], r[3], r[4], r[5]))
        end
    end
    local em = EditModeManagerFrame
    local bad = {}
    if em and em.registeredSystemFrames then
        for _, f in ipairs(em.registeredSystemFrames) do
            local ok, x = pcall(f.GetCenter, f)
            if not (ok and x) then bad[#bad + 1] = (f.GetName and f:GetName()) or "?" end
        end
    end
    ns.Print("Bearbeitungsmodus-Teile ohne Mitte: " .. (#bad > 0 and table.concat(bad, ", ") or "keine"))
end

-- 30.11.: Kopierfenster – Text markieren (Strg+A) und kopieren (Strg+C).
-- Für Fehlerberichte und den Chat (/mh kopieren), weil der Chat selbst nichts kopiert.
local copyWin
function ns.ShowCopy(title, text)
    if not copyWin then
        local f = CreateFrame("Frame", "MondhainCopyWindow", UIParent, "BackdropTemplate")
        f:SetSize(620, 420)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        f:SetBackdropColor(0.05, 0.04, 0.03, 0.96)
        f:SetBackdropBorderColor(0.6, 0.5, 0.3, 1)
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        f.title:SetPoint("TOPLEFT", 10, -8)
        f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        f.hint:SetPoint("TOPRIGHT", -30, -10)
        f.hint:SetText("Strg+A markiert alles, Strg+C kopiert")
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", 2, 2)
        local sf = CreateFrame("ScrollFrame", "MondhainCopyScroll", f, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 10, -30)
        sf:SetPoint("BOTTOMRIGHT", -30, 10)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(false)
        eb:SetFontObject(ChatFontNormal)
        eb:SetWidth(570)
        eb:SetScript("OnEscapePressed", function() f:Hide() end)
        -- Text bleibt fest (Tippen ändert nichts)
        eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(f.text or "") self:HighlightText() end end)
        sf:SetScrollChild(eb)
        f.eb = eb
        tinsert(UISpecialFrames, "MondhainCopyWindow")
        copyWin = f
    end
    copyWin.title:SetText(title or "Mondhain")
    copyWin.text = (tostring(text or "")):gsub("|", "||")   -- Steuerzeichen sichtbar statt verschluckt
    copyWin.eb:SetText(copyWin.text)
    copyWin:Show()
    copyWin.eb:SetFocus()
    copyWin.eb:HighlightText()
end

local function plainChat(t)
    t = tostring(t or "")
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    t = t:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", "")
    return t
end
function ns.CopyChat(cf)
    cf = cf or SELECTED_CHAT_FRAME or DEFAULT_CHAT_FRAME
    local lines = {}
    local n = cf and cf.GetNumMessages and cf:GetNumMessages() or 0
    for i = math.max(1, n - 300), n do
        local ok, msg = pcall(cf.GetMessageInfo, cf, i)
        if ok and msg then
            local ok2, line = pcall(plainChat, msg)
            lines[#lines + 1] = ok2 and line or "(nicht lesbar)"
        end
    end
    ns.ShowCopy("Chat – letzte " .. #lines .. " Zeilen", table.concat(lines, "\n"))
end

SLASH_MONDHAIN1 = "/mh"
SLASH_MONDHAIN2 = "/mondhain"

SlashCmdList.MONDHAIN = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")

    if msg == "unlock" or msg == "verschieben" then
        ns.SetUnlocked(true)
    elseif msg == "lock" then
        ns.SetUnlocked(false)
    elseif msg == "levelplan" or msg == "lp" then
        local H = ns.HTQ(); if H then H:Start("zone") end
    elseif msg == "tour" or msg == "rundreise" then
        local H = ns.HTQ(); if H then H:Start() end
    elseif msg == "tour pfeil" or msg == "pfeil" then
        local H = ns.HTQ(); if H then H:ToggleArrow() end
    elseif msg == "tour bericht" or msg == "rundreise bericht" then
        local H = ns.HTQ(); if H then H:Report() end
    elseif msg == "tour stop" or msg == "rundreise stop" or msg == "tour aus" then
        local H = ns.HTQ(); if H then H:Stop() end
    elseif msg == "lagerfeuer" or msg:match("^lagerfeuer%s+") then
        if ns.CampSit and ns.CampSit.Learn then ns.CampSit.Learn(msg:match("^lagerfeuer%s+(%S+)")) end
    elseif msg == "wächter warum" or msg == "waechter warum" then
        if ns.Tracker and ns.Tracker.Why then ns.Tracker:Why() end
    elseif msg == "wächter diag" or msg == "waechter diag" then
        if ns.Tracker and ns.Tracker.Diag then ns.Tracker.mhDiag = not ns.Tracker.mhDiag; ns.Tracker:Diag(ns.Tracker.mhDiag) end
    elseif msg == "kürschner" or msg == "kuerschner" then
        if ns.SkinLog and ns.SkinLog.Diag then ns.SkinLog:Diag() end
    elseif msg == "last" then
        ns.ProfileRun(10)
    elseif msg == "fehlt" then
        if ns.MissingDiag then ns.MissingDiag() end
    elseif msg == "bgfilter" then
        if ns.BGFilterDiag then ns.BGFilterDiag() end
    elseif msg == "auren ziel" then
        if ns.GroupAuras and ns.GroupAuras.DiagTarget then ns.GroupAuras.DiagTarget() end
    elseif msg == "auren" then
        if ns.GroupAuras and ns.GroupAuras.Diag then ns.GroupAuras.Diag() end
    elseif msg == "kopieren" or msg == "copy" or msg == "chat" then
        ns.CopyChat()
    elseif msg == "charaktere" or msg:match("^charakter") then
        -- /mh charaktere: Liste; /mh charakter <Name>: dessen Wächter, Vorratsleiste und
        -- Gewand auf diesen Charakter übernehmen (danach /reload)
        local want = msg:match("^charakter%s+(.+)$")
        if not want then
            ns.Print("Charaktere mit eigenen Einstellungen (übernehmen: |cffffd100/mh charakter Name|r):")
            for k in pairs(MondhainDB.chars or {}) do print("   " .. k .. (k == ns.charKey and "  (du)" or "")) end
            if MondhainDB.legacyChar then print("   (alte Einstellungen warten noch auf den ersten Druiden/Paladin)") end
        else
            local src
            for k, v in pairs(MondhainDB.chars or {}) do
                if k:lower() == want or k:lower():match("^" .. want:gsub("%p", "%%%0") .. "%-") then src = v end
            end
            if not src or src == ns.charDB then ns.Print("Charakter nicht gefunden: " .. want) return end
            local function copy(t) if type(t) ~= "table" then return t end local c = {} for a, b in pairs(t) do c[a] = copy(b) end return c end
            for _, k in ipairs(CHAR_KEYS) do MondhainDB[k] = copy(src[k]) end
            for sect, keys in pairs(CHAR_SUB) do
                for _, k in ipairs(keys) do MondhainDB[sect][k] = copy(src[sect] and src[sect][k]) end
            end
            ns.Print("Übernommen. Bitte |cffffd100/reload|r.")
        end
    elseif msg == "last" or msg == "leistung" then
        ns.Performance()
    elseif msg == "rahmen" then
        if ns.DebugFrames then ns.DebugFrames() end
    elseif msg == "zieldebuffs" or msg == "zielschwächungen" then
        if ns.TargetDebuffsModule then ns.TargetDebuffsModule.Toggle() end
    elseif msg == "maus" then
        -- Zeigt, welcher Rahmen unter der Maus liegt (mit seinen Eltern)
        local foci = GetMouseFoci and GetMouseFoci() or { GetMouseFocus and GetMouseFocus() }
        if not foci or not foci[1] then
            ns.Print("Unter der Maus liegt kein Rahmen.")
        end
        for _, f in ipairs(foci or {}) do
            local chain, cur, depth = {}, f, 0
            while cur and cur ~= UIParent and depth < 8 do
                chain[#chain + 1] = cur:GetName() or ("(ohne Namen: " .. (cur:GetObjectType() or "?") .. ")")
                cur = cur:GetParent()
                depth = depth + 1
            end
            ns.Print("Unter der Maus: |cffffd100" .. table.concat(chain, "  <  ") .. "|r")
        end
    elseif msg == "reset" then
        MondhainDB = nil
        ReloadUI()
    elseif msg == "version" or msg == "v" then
        ns.Print(ns.VersionText())
    elseif msg == "meterlook" then
        ns.db.meterSkin = ns.db.meterSkin or {}
        ns.db.meterSkin.enabled = ns.db.meterSkin.enabled == false
        ns.Print("Schadensmesser im Mondhain-Look: " .. (ns.db.meterSkin.enabled and "an" or "aus") .. " – /reload zum Übernehmen")
    elseif msg:match("^levelup") or msg:match("^stufe") then
        -- /mh stufe = nächstes Zeichen, /mh stufe 2 = Zeichen 2
        if ns.LevelUp and ns.LevelUp.Preview then ns.LevelUp:Preview(tonumber(msg:match("(%d+)"))) end
    elseif msg == "questgruppe" then
        if ns.DebugQuestParty then ns.DebugQuestParty() end
    elseif msg == "quests" then
        if ns.DebugQuests then ns.DebugQuests() end
    elseif msg:match("^suche") then
        local what = msg:match("^suche%s+(.+)$")
        if what then ns.FindFrames(what) else ns.Print("Beispiel: /mh suche waffenhand") end
    elseif msg == "knöpfe" or msg == "knoepfe" then
        if ns.ButtonBag then ns.ButtonBag:Debug() end
    elseif msg == "test" or msg == "test gruppe" then
        if ns.GroupFrames then ns.GroupFrames:SetTest("party", not ns.GroupFrames:IsTest("party")) end
    elseif msg == "test auren" or msg == "test buffs" then
        if ns.PlayerAuras then ns.PlayerAuras:SetTest(not ns.PlayerAuras:IsTest()) end
    elseif msg == "test raid" or msg == "test schlachtzug" then
        if ns.GroupFrames then ns.GroupFrames:SetTest("raid", not ns.GroupFrames:IsTest("raid")) end
    elseif msg == "mouseover" then
        if ns.ActionBars then ns.ActionBars:SetMouseoverMode(true) end
    elseif msg == "chatreiter" then
        if ns.Chat then ns.Chat:SetupTabs() end
    elseif msg == "beute" then
        if ns.Loot then ns.Loot:List() end
    elseif msg == "buffs" then
        if ns.PlayerAuras and ns.PlayerAuras.Diagnose then ns.PlayerAuras:Diagnose() end
    elseif msg == "charakter" then
        ns.db.character.enabled = not (ns.db.character.enabled ~= false)
        ns.Print("Charakterfenster im Mondhain-Look " .. (ns.db.character.enabled and "|cff33ff33an|r" or "|cffff5555aus|r") .. " – wirkt nach /reload.")
    elseif msg == "charakter diag" then
        if ns.Character and ns.Character.Diag then ns.Character.Diag() end
    elseif msg == "gearscore" or msg == "gs" then
        ns.db.character.gearscore = ns.db.character.gearscore == false
        ns.Print("GearScore im Charakterfenster " .. (ns.db.character.gearscore and "|cff33ff33an|r" or "|cffff5555aus|r"))
        if ns.Character and CharacterFrame and CharacterFrame:IsShown() then ns.Character:Update() end
    elseif msg == "fenster" then
        if ns.Windows then ns.Windows:Reset() end
    elseif msg == "hud" or msg == "hud an" or msg == "hud ein" or msg == "hud aus" then
        if ns.ToggleEditModeFit then
            local want                       -- nil = umschalten
            if msg == "hud aus" then want = false elseif msg ~= "hud" then want = true end
            ns.ToggleEditModeFit(want)
        end
    elseif msg == "medaillon" then
        if ns.Branch and ns.Branch.ResetMedal then ns.Branch:ResetMedal() end
    elseif msg == "meter" then
        ns.DamageMeterCheck(true)
    elseif msg == "ziel" then
        local st = ns.UnitFrames and ns.UnitFrames.TargetAuraStats and ns.UnitFrames:TargetAuraStats() or {}
        local tf = _G.TargetFrame
        local c = ns.db.unitFrames.targetAuras or {}
        if st.container then ns.Print("Ziel-Auren: über den AuraContainer (läuft auch im Kampf/Schlachtfeld)" .. (ns.GroupAuras and ns.GroupAuras.err and (" · Fehler: " .. ns.GroupAuras.err) or "")) end
        ns.Print(("Ziel-Auren aus Blizzards Zielfenster: %s gefunden, %s sichtbar, %s angeordnet · Pools: %s · klassisch: %s"):format(
            tostring(st.found or "–"), tostring(st.shown or "–"), tostring(st.placed or "–"),
            tostring(tf and tf.auraPools ~= nil), tostring(_G.TargetFrameBuff1 ~= nil or _G.TargetFrameDebuff1 ~= nil)))
        ns.Print(("Eigener Weg: %s (%s gezeigt) · Filter: Schwächungen %s, nur meine %s, Stärkungen %s, bannbar %s%s"):format(
            st.own and "an" or "aus", tostring(st.ownShown or "–"), tostring(c.debuffs ~= false), tostring(c.onlyMine == true),
            tostring(c.buffs ~= false), tostring(c.enemyDispel == true), st.err and (" · Fehler: " .. st.err) or ""))
    elseif msg == "hud info" then
        if ns.EditModeFitInfo then ns.EditModeFitInfo() end
    elseif msg == "ast" then
        if ns.Branch then ns.Branch:Debug() end
    elseif msg == "gestalten" then
        if ns.StanceBar then ns.StanceBar:Debug() end
    elseif msg == "gestalten tafel" then
        if ns.StanceBar then ns.StanceBar:BackToBoard() end
    elseif msg == "grundaufstellung" then
        if InCombatLockdown() then ns.Print("Im Kampf nicht möglich.") return end
        ns.ApplyDefaultLayout()
        ReloadUI()
    elseif msg == "form" then
        local id, key = ns.GetForm()
        local page = ns.ActionBars and select(2, ns.ActionBars:CurrentPage()) or "?"
        ns.Print(("Gestalt-ID: %s  →  %s   |  Leistenseite: %s"):format(tostring(id), key, page))
        -- Übernahme/Fahrzeug und Begleiterleiste (Quest-Mobs, Gedankenkontrolle)
        local function yn(f) local ok, v = pcall(f); return ok and v and "ja" or "nein" end
        local pet = _G.PetActionBar or _G.PetActionBarFrame
        ns.Print(("Fahrzeug: %s  Sonderleiste: %s  Übernahme: %s  Bonusseite: %s  |  Begleiterleiste: Aktionen %s, sichtbar %s"):format(
            yn(HasVehicleActionBar), yn(HasOverrideActionBar), yn(function() return SecureCmdOptionParse("[possessbar] 1") end),
            tostring(GetBonusBarOffset and GetBonusBarOffset() or "?"),
            yn(PetHasActionBar), pet and (pet:IsVisible() and "ja" or "nein") or "fehlt"))
    elseif msg == "wandel" then
        if ns.ActionBars then ns.ActionBars:SetWandelMode(not ns.ActionBars:IsWandelMode()) end
    elseif msg == "vorrat" then
        if ns.ItemBar then ns.ItemBar:SetEditMode(not ns.ItemBar:IsEditMode()) end
    elseif msg == "tasten" then
        if ns.KeyBind then ns.KeyBind:SetActive(true) end
    elseif msg == "" then
        if ns.ToggleOptions then ns.ToggleOptions() end
    else
        ns.Print("Befehle:")
        print("  |cffffd100/mh|r – Optionen öffnen")
        print("  |cffffd100/mh wandel|r – Wandeltasten festlegen (an/aus)")
        print("  |cffffd100/mh vorrat|r – Vorratsleiste bearbeiten (an/aus)")
        print("  |cffffd100/mh test|r · |cffffd100/mh test raid|r – Gruppe / Schlachtzug zum Einrichten anzeigen")
        print("  |cffffd100/mh mouseover|r – Heilzauber per Mouseover festlegen (je Gestalt)")
        print("  |cffffd100/mh tasten|r – Tasten belegen (auch Strg/Alt/Shift, Maustasten, Mausrad)")
        print("  |cffffd100/mh chatreiter|r – Reiter Allgemein · Kampflog · Handel einrichten")
        print("  |cffffd100/mh verschieben|r – alles verschieben und skalieren")
        print("  |cffffd100/mh lock|r – Elemente festsetzen")
        print("  |cffffd100/mh fenster|r – Blizzard-Fenster wieder an ihren Standardplatz")
        print("  |cffffd100/mh medaillon|r – Zauber-Medaillon zurück an die Gabelung")
        print("  |cffffd100/mh ziel|r – Ziel-Auren: was Mondhain von Blizzards Zielfenster übernimmt")
        print("  |cffffd100/mh meter|r – Blizzards Schadensmesser prüfen und wieder sichtbar machen")
        print("  |cffffd100/mh hud an|r / |cffffd100aus|r – HUD-Bearbeitungsmodus: Fensterhöhe anpassen · |cffffd100/mh hud info|r – Messung anzeigen")
        print("  |cffffd100/mh charakter|r – Charakterfenster im Mondhain-Look an/aus")
        print("  |cffffd100/mh beute|r – letzte gute Beute mit Herkunft")
        print("  |cffffd100/mh quests|r – zeigt, welche Quests der Tracker erkennt (Test)")
        print("  |cffffd100/mh suche <text>|r – Rahmen mit diesem Text oder Namen finden (Test)")
        print("  |cffffd100/mh knöpfe|r – welche Kartenknöpfe gefunden wurden (Test)")
        print("  |cffffd100/mh maus|r – Name des Rahmens unter der Maus (Test)")
        print("  |cffffd100/mh rahmen|r – zeigt, welche Blizzard-Teile gefunden wurden (Test)")
        print("  |cffffd100/mh grundaufstellung|r – alles auf die Grundaufstellung setzen (lädt neu)")
        print("  |cffffd100/mh form|r – aktuelle Gestalt anzeigen (Test)")
        print("  |cffffd100/mh gestalten|r – was die Gestaltleiste findet (Test)")
        print("  |cffffd100/mh gestalten tafel|r – Gestaltleiste zurück in die rechte Tafel")
        print("  |cffffd100/mh reset|r – alle Einstellungen zurücksetzen")
    end
end
