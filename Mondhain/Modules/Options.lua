-- Mondhain – Optionen (/mh, Linksklick auf den Menüknopf)
--
-- Ben 08.12. (docs/Optionsmenue.md): neues Menü mit zwei Ansichten.
--   Einfach:   8 Kacheln mit den wichtigsten Einstellungen, „Alle Optionen →“
--   Erweitert: links Suche und Baum (7 Bereiche), rechts die Seite, scrollt
-- Bausteine: Haken, Regler (Schieber + Zahlenfeld + ↺, Mausrad 1, Umschalt 10),
-- Knopf, Hauptschalter oben (aus = Rest ausgegraut). Einstellungen, die ein
-- Neuladen brauchen, sammelt der Balken unten. Jede Einstellung landet beim
-- Bauen im Suchindex; die Suche baut bei Bedarf alle Seiten.

local _, ns = ...
local mod = ns.NewModule("Options")
ns.OptionsModule = mod

local WHITE = "Interface\\Buttons\\WHITE8x8"
local ORANGE = { 1, 0.49, 0.04 }
local WIN_W, WIN_H = 900, 620
local TREE_W = 200
local W = 628           -- Breite einer Seite (Erweitert)
local COL_W = 590       -- Breite der Einstellungen auf einer Seite
local PAGE_X = 24       -- linker Rand der Einstellungen
local RELOAD = " |cff888888(nach /reload)|r"

local panel, home, current, scroll
local pages = {}
local building           -- Schlüssel des Bereichs, der gerade gebaut wird (Suchindex)
local index = {}         -- { label, area, y }
local reloadNeed = {}    -- Name → true
local updateReloadBar    -- unten

local function noteReload(name)
    reloadNeed[name] = true
    if updateReloadBar then updateReloadBar() end
end

-- „(nach /reload)“ bzw. „– /reload“ am Namen: weg vom Namen, ab in den Balken
local function splitReload(label)
    local a, n1 = label:gsub(" |cff888888%(nach /reload%)|r", "")
    local b, n2 = a:gsub(" – /reload", "")
    return b, (n1 + n2) > 0
end

local function plain(s)
    return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", ""))
end

local function register(p, label, y)
    if not building or p.simple then return end
    index[#index + 1] = { label = plain(label), area = building, y = y }
end

local function track(p, ...)
    p.items = p.items or {}
    for i = 1, select("#", ...) do p.items[#p.items + 1] = select(i, ...) end
end

local function tooltip(owner, title, text, reload)
    owner:HookScript("OnEnter", ns.Timed("Options Hook OnEnter Z.58", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(plain(title), 1, 0.82, 0)
        if text then GameTooltip:AddLine(text, 0.85, 0.85, 0.85, true) end
        if reload then GameTooltip:AddLine("Wirkt nach dem Neuladen – Balken unten.", 1, 0.55, 0.2, true) end
        GameTooltip:Show()
    end))
    owner:HookScript("OnLeave", GameTooltip_Hide)
end

---------------------------------------------------------------------------
-- Bausteine für die Seiten
---------------------------------------------------------------------------
local function newPage()
    local p = CreateFrame("Frame", nil, scroll or panel)
    p:SetSize(W, 10)
    p.refreshers = {}
    p.items = {}
    p:Hide()
    return p
end

local function applyMaster(p)
    if not p.masterGet then return end
    local on = p.masterGet() and true or false
    for _, o in ipairs(p.items) do o:SetAlpha(on and 1 or 0.4) end
end

-- xoff: für zweispaltige Listen (zweite Spalte = COL_W / 2)
local function checkbox(p, y, label, get, set, xoff, tip)
    local text, reload = splitReload(label)
    local c = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    c:SetSize(26, 26)
    c:SetPoint("TOPLEFT", PAGE_X + (xoff or 0), y)
    local t = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("LEFT", c, "RIGHT", 6, 0)
    t:SetWidth(xoff and (COL_W / 2 - 40) or (COL_W - 40))
    t:SetJustifyH("LEFT")
    t:SetText(text)
    c:SetScript("OnClick", function(self)
        if set(self:GetChecked()) == false then self:SetChecked(get())
        elseif reload then noteReload(text) end
    end)
    tooltip(c, text, tip, reload)
    p.refreshers[#p.refreshers + 1] = function() c:SetChecked(get()) end
    track(p, c, t)
    register(p, text, y)
    return y - 30
end

-- Hauptschalter: oben auf der Seite, aus = Rest der Seite ausgegraut
local function master(p, y, label, get, set, tip)
    local text, reload = splitReload(label)
    local band = CreateFrame("Frame", nil, p, "BackdropTemplate")
    band:SetPoint("TOPLEFT", PAGE_X - 6, y + 4)
    band:SetSize(COL_W + 12, 34)
    band:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    band:SetBackdropColor(1, 0.49, 0.04, 0.07)
    band:SetBackdropBorderColor(1, 0.49, 0.04, 0.35)
    local c = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    c:SetSize(28, 28)
    c:SetPoint("TOPLEFT", PAGE_X, y + 1)
    local t = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("LEFT", c, "RIGHT", 6, 0)
    t:SetText(text)
    c:SetScript("OnClick", function(self)
        if set(self:GetChecked()) == false then self:SetChecked(get())
        elseif reload then noteReload(text) end
        applyMaster(p)
    end)
    tooltip(c, text, tip or "Hauptschalter: aus = der Rest der Seite wirkt nicht.", reload)
    p.masterGet = get
    p.refreshers[#p.refreshers + 1] = function() c:SetChecked(get()); applyMaster(p) end
    register(p, text, y)
    return y - 42
end

-- Standardwert: Zahl oder Pfad in ns.defaults („chat.width“)
local function defaultOf(def)
    if type(def) == "number" then return def end
    if type(def) ~= "string" then return nil end
    local t = ns.defaults
    for part in def:gmatch("[^%.]+") do
        if type(t) ~= "table" then return nil end
        t = t[part]
    end
    return type(t) == "number" and t or nil
end

-- Regler: Schieber + Zahlenfeld + ↺ (Standard). Mausrad 1 Schritt, Umschalt 10.
-- Beim Ziehen wird gedrosselt (alle 0,05 s) angewendet.
local function stepper(p, y, label, get, set, min, max, step, def, tip)
    step = step or 1
    local text, reload = splitReload(label)
    local t = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("TOPLEFT", PAGE_X + 6, y - 5)
    t:SetWidth(288)
    t:SetJustifyH("LEFT")
    t:SetWordWrap(false)
    t:SetText(text)
    local s = CreateFrame("Slider", nil, p, "BackdropTemplate")
    s:SetOrientation("HORIZONTAL")
    s:SetSize(180, 12)
    s:SetPoint("TOPLEFT", PAGE_X + 300, y - 6)
    s:SetHitRectInsets(0, 0, -6, -6)
    s:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    s:SetBackdropColor(0, 0, 0, 0.55)
    s:SetBackdropBorderColor(0.42, 0.33, 0.22, 1)
    s:SetThumbTexture(WHITE)
    local th = s:GetThumbTexture()
    th:SetSize(9, 18)
    th:SetVertexColor(1, 0.49, 0.04)
    s:SetMinMaxValues(min, max)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    s:EnableMouseWheel(true)
    local eb = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    eb:SetSize(42, 20)
    eb:SetPoint("LEFT", s, "RIGHT", 14, 0)
    eb:SetAutoFocus(false)
    eb:SetJustifyH("CENTER")
    local rs = CreateFrame("Button", nil, p)
    rs:SetSize(18, 18)
    rs:SetPoint("LEFT", eb, "RIGHT", 6, 0)
    rs:SetNormalTexture("Interface\\Buttons\\UI-RefreshButton")
    rs:SetHighlightTexture("Interface\\Buttons\\UI-RefreshButton", "ADD")
    local d = defaultOf(def)
    if d then
        tooltip(rs, "Standard: " .. d)
    else
        rs:Hide()
    end

    local busy, pending = false, nil
    local function snap(n)
        n = math.floor((n - min) / step + 0.5) * step + min
        if n < min then n = min elseif n > max then n = max end
        return n
    end
    local function show(n)
        busy = true
        s:SetValue(n)
        busy = false
        eb:SetText(tostring(n))
    end
    local function refresh() show(tonumber(get()) or min) end
    local function apply(n)
        n = snap(n)
        if n == get() then return end
        set(n)
        if reload then noteReload(text) end
        eb:SetText(tostring(get() or n))
    end
    s:SetScript("OnValueChanged", ns.Timed("Options OnValueChanged Z.211", function(_, v)
        if busy then return end
        v = snap(v)
        eb:SetText(tostring(v))
        if not (C_Timer and C_Timer.After) then apply(v) return end
        if pending == nil then
            C_Timer.After(0.05, function()
                local n = pending
                pending = nil
                if n then apply(n) end
            end)
        end
        pending = v
    end))
    s:SetScript("OnMouseWheel", function(_, dl)
        local n = snap((tonumber(get()) or min) + dl * step * (IsShiftKeyDown() and 10 or 1))
        show(n)
        apply(n)
    end)
    eb:SetScript("OnEnterPressed", function(self)
        local txt = (self:GetText() or ""):gsub(",", ".")
        local n = tonumber(txt)
        if n then n = snap(n); show(n); apply(n) end
        self:ClearFocus()
        refresh()
    end)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus(); refresh() end)
    rs:SetScript("OnClick", function() if d then show(d); apply(d) end end)
    tooltip(s, text, tip or ("%s bis %s · Mausrad: 1 Schritt, Umschalt: 10"):format(min, max), reload)
    p.refreshers[#p.refreshers + 1] = refresh
    track(p, t, s, eb, rs)
    register(p, text, y)
    return y - 30
end

local function button(p, y, label, onClick, tip)
    local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    b:SetSize(260, 26)
    b:SetPoint("TOPLEFT", PAGE_X + 4, y)
    b:SetText(label)
    b:SetScript("OnClick", onClick)
    if tip then tooltip(b, label, tip) end
    track(p, b)
    register(p, label, y)
    return y - 34
end

local function heading(p, y, text)
    local t = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOPLEFT", PAGE_X, y)
    t:SetText(text)
    t:SetTextColor(unpack(ORANGE))
    track(p, t)
    register(p, text, y)
    return y - 22
end

-- Kopf einer Seite: Bild, Titel, ein Satz Erklärung
local function pageHeader(p, icon, title, text)
    local ic = p:CreateTexture(nil, "ARTWORK")
    ic:SetSize(40, 40)
    ic:SetPoint("TOPLEFT", PAGE_X - 4, -12)
    ic:SetTexture(icon)
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local t = p:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", ic, "TOPRIGHT", 12, -2)
    t:SetText(title)
    t:SetTextColor(unpack(ORANGE))
    p.titleText = t

    local d = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -6)
    d:SetWidth(COL_W - 120)
    d:SetJustifyH("LEFT")
    d:SetText(text)
    d:SetTextColor(0.78, 0.76, 0.70)

    local line = p:CreateTexture(nil, "ARTWORK")
    line:SetTexture(WHITE)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", PAGE_X - 4, -84)
    line:SetWidth(COL_W)
    line:SetVertexColor(1, 0.49, 0.04, 0.35)
    register(p, title, -12)
    return -100
end

---------------------------------------------------------------------------
-- Größe einzelner Teile (dasselbe db.scale wie im Bearbeitungsmodus)
---------------------------------------------------------------------------
local function findMover(label)
    for _, m in ipairs(ns.Movers or {}) do
        if m.label == label and not m.noScale then return m end
    end
end

local function sizeRow(p, y, label, shown)
    local m = findMover(label)
    if not m then return y end
    return stepper(p, y, shown or ("Größe: " .. label .. " (%)"),
        function() local mm = findMover(label); return mm and math.floor((mm.db.scale or 1) * 100 + 0.5) or 100 end,
        function(n) local mm = findMover(label); if mm and mm.setScale then mm.setScale(n / 100) end end,
        40, 250, 1, 100, "Stufenlos 40–250 %. Gleiche Größe wie im Bearbeitungsmodus (Mausrad).")
end

local function sizeRows(p, y)
    local seen, list = {}, {}
    for _, m in ipairs(ns.Movers or {}) do
        if m.label and not m.noScale and not seen[m.label] then
            seen[m.label] = true
            list[#list + 1] = m.label
        end
    end
    table.sort(list)
    for _, l in ipairs(list) do y = sizeRow(p, y, l, l .. " (%)") end
    return y
end

---------------------------------------------------------------------------
-- Globale UI-Größe (UIParent). Blizzard setzt die Größe bei Änderungen der
-- Auflösung/UI-Skalierung neu → dann Grundwert neu merken und wieder anwenden.
---------------------------------------------------------------------------
local baseScale, lastApplied
local function applyUIScale()
    local v = ns.db and ns.db.uiScale or 1
    if InCombatLockdown() then mod.scalePending = true return end
    mod.scalePending = nil
    local cur = UIParent:GetScale()
    if not baseScale or (lastApplied and math.abs(cur - lastApplied) > 0.001) then baseScale = cur end
    if v == 1 and lastApplied == nil then return end
    lastApplied = baseScale * v
    UIParent:SetScale(lastApplied)
end
function mod.SetUIScale(v)
    if v < 0.5 then v = 0.5 elseif v > 1.5 then v = 1.5 end
    ns.db.uiScale = (math.abs(v - 1) < 0.001) and nil or v
    applyUIScale()
end
ns.RegisterEvent("UI_SCALE_CHANGED", function() if C_Timer then C_Timer.After(0.2, applyUIScale) end end)
ns.RegisterEvent("DISPLAY_SIZE_CHANGED", function() if C_Timer then C_Timer.After(0.2, applyUIScale) end end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() if mod.scalePending then applyUIScale() end end)

---------------------------------------------------------------------------
-- Vorgaben: benannte Wertesätze, setzen viele Werte passend zueinander
---------------------------------------------------------------------------
local PRESETS = {
    { key = "kompakt", label = "Kompakt", tip = "Kleiner, mehr Platz fürs Spiel.",
      ui = 0.9, font = 11, auras = 28, tauras = 18, chatW = 360, chatH = 130, map = 160 },
    { key = "normal", label = "Normal", tip = "Mondhain-Grundwerte.", ui = 1 },
    { key = "gross", label = "Groß", tip = "Größere Schrift und Symbole, gut für große Bildschirme.",
      ui = 1.1, font = 14, auras = 38, tauras = 26, chatW = 440, chatH = 180, map = 220 },
    { key = "streamer", label = "Streamer 16:9", tip = "Für 16:9-Bildschirme und Aufnahmen: etwas kleiner, Chat schmal.",
      ui = 0.95, font = 13, auras = 32, tauras = 22, chatW = 380, chatH = 140, map = 180 },
}
function mod.ApplyPreset(key)
    if InCombatLockdown() then ns.Print("Im Kampf nicht möglich.") return end
    local P
    for _, e in ipairs(PRESETS) do if e.key == key then P = e end end
    if not P then return end
    local D, db = ns.defaults, ns.db
    local u = db.unitFrames
    u.look.fontSize = P.font or D.unitFrames.look.fontSize
    db.auras.size = P.auras or D.auras.size
    u.targetAuras.size = P.tauras or D.unitFrames.targetAuras.size
    if ns.Chat and ns.Chat.SetSize then ns.Chat:SetSize(P.chatW or D.chat.width, P.chatH or D.chat.height)
    else db.chat.width, db.chat.height = P.chatW or D.chat.width, P.chatH or D.chat.height end
    if ns.Minimap and ns.Minimap.SetSize then ns.Minimap:SetSize(P.map or D.minimapFrame.size)
    else db.minimapFrame.size = P.map or D.minimapFrame.size end
    mod.SetUIScale(P.ui or 1)
    if ns.UnitFrames then
        if ns.UnitFrames.ApplyLook then pcall(ns.UnitFrames.ApplyLook, ns.UnitFrames) end
        if ns.UnitFrames.RefreshAuras then pcall(ns.UnitFrames.RefreshAuras, ns.UnitFrames) end
    end
    if ns.PlayerAuras and ns.PlayerAuras.Refresh then pcall(ns.PlayerAuras.Refresh, ns.PlayerAuras) end
    db.preset = key
    ns.Print("Vorgabe „" .. P.label .. "“ gesetzt.")
    if current then for _, r in ipairs(current.refreshers) do r() end end
end

local function presetRow(p, y)
    local x = PAGE_X + 4
    for _, e in ipairs(PRESETS) do
        local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
        b:SetSize(136, 26)
        b:SetPoint("TOPLEFT", x, y)
        b:SetText(e.label)
        b:SetScript("OnClick", function() mod.ApplyPreset(e.key) end)
        tooltip(b, "Vorgabe: " .. e.label, e.tip .. " Setzt UI-Größe, Schrift, Auren, Chat und Karte.")
        track(p, b)
        register(p, "Vorgabe " .. e.label, y)
        x = x + 144
    end
    return y - 34
end

---------------------------------------------------------------------------
-- Skin wählen (Auswahlliste; Klassen-Skins aus den Zusatz-Addons darunter)
---------------------------------------------------------------------------
local function skinMenu(owner, after)
    local b = ns.db.branch
    local order = ns.Branch and ns.Branch.PALETTE_ORDER
    local P = ns.Branch and ns.Branch.PALETTES
    if not (order and P and MenuUtil and MenuUtil.CreateContextMenu) then return end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle("Skin wählen")
        local cls
        for _, k in ipairs(order) do
            local e = P[k]
            if e then
                if e.arch and not cls then cls = true; root:CreateDivider(); root:CreateTitle("Klassen-Skins") end
                root:CreateRadio(e.label or k, function() return (b.palette or "mahagoni") == k end, function()
                    b.palette = k
                    b.palettePicked = true
                    if ns.Branch and ns.Branch.Refresh then ns.Branch:Refresh() end
                    if after then after() end
                end)
            end
        end
    end)
end
local function skinLabel()
    local b = ns.db.branch
    local P = ns.Branch and ns.Branch.PALETTES
    local e = P and P[b.palette or "mahagoni"]
    return e and e.label or "Mahagoni"
end

---------------------------------------------------------------------------
-- Die Bereiche
---------------------------------------------------------------------------
local AREAS = {
    {
        key = "bars", title = "Aktionsleisten", icon = "Interface\\Icons\\Ability_Druid_Ravage",
        short = "Tasten in der Mitte, Parkleiste, Wandeltasten",
        build = function(p)
            local adb, bars = ns.db.actionBars, ns.ActionBars
            local y = pageHeader(p, "Interface\\Icons\\Ability_Druid_Ravage", "Aktionsleisten",
                "Wie viele Tasten jede Leiste hat. Leiste 1 wechselt immer mit der Gestalt, in den anderen kannst du einzelne Tasten zu Wandeltasten machen.")
            local function count(label, key)
                y = stepper(p, y, label, function() return adb.counts[key] end, function(n)
                    if adb.enabled and bars then bars:SetCount(key, n) else adb.counts[key] = n end
                end, 1, 12, 1, "actionBars.counts." .. key)
            end
            y = heading(p, y, "Tasten je Leiste")
            count("Leiste 1 (wechselt mit der Gestalt)", "bar1")
            count("Leiste 2", "bar2")
            count("Leiste 3", "bar3")
            count("Parkleiste (über dem Chat)", "park")
            y = y - 6
            y = heading(p, y, "Mehr")
            y = checkbox(p, y, "Parkleiste anzeigen", function() return adb.park.enabled end, function(v)
                if not adb.enabled then adb.park.enabled = v and true or false return end
                return bars:SetBarEnabled("park", v and true or false)
            end)
            y = checkbox(p, y, "Blizzards eigene Leisten ausblenden" .. RELOAD,
                function() return adb.hideBlizzard end, function(v) adb.hideBlizzard = v and true or false end)
            y = button(p, y, "Wandeltasten festlegen", function()
                panel:Hide()
                if bars then bars:SetWandelMode(true) end
            end)
            y = button(p, y, "Mouseover-Zauber festlegen", function()
                panel:Hide()
                if bars then bars:SetMouseoverMode(true) end
            end)

            -- Wie Wandeltasten aussehen
            local look = adb.wandelLook
            local function repaint() if bars and adb.enabled then bars:RepaintWandel() end end
            y = y - 4
            y = heading(p, y, "Wandeltasten kennzeichnen")
            local markBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            markBtn:SetSize(260, 26)
            markBtn:SetPoint("TOPLEFT", PAGE_X + 4, y)
            local function markText()
                local label = "Rahmen"
                for _, m in ipairs(bars.MARKS) do if m.key == look.mark then label = m.label end end
                markBtn:SetText("Markierung: " .. label)
            end
            markBtn:SetScript("OnClick", function()
                local list, idx = bars.MARKS, 1
                for i, m in ipairs(list) do if m.key == look.mark then idx = i end end
                look.mark = list[idx % #list + 1].key
                markText()
                repaint()
            end)
            p.refreshers[#p.refreshers + 1] = markText
            y = y - 34
            y = stepper(p, y, "Dicke (Pixel)", function() return look.thickness end,
                function(n) look.thickness = n; repaint() end, 1, 4, 1, "actionBars.wandelLook.thickness")
            y = checkbox(p, y, "Beim Gestaltwechsel aufleuchten", function() return look.flash end,
                function(v) look.flash = v and true or false end)
            y = stepper(p, y, "Aufleuchten: Helligkeit (%)", function() return look.flashAlpha end,
                function(n) look.flashAlpha = n end, 20, 100, 5, "actionBars.wandelLook.flashAlpha")
            y = stepper(p, y, "Aufleuchten: Dauer (Zehntelsekunden)", function() return look.flashTime end,
                function(n) look.flashTime = n end, 3, 20, 1, "actionBars.wandelLook.flashTime")
            y = button(p, y, "Aufleuchten ausprobieren", function()
                if bars and adb.enabled then bars:PreviewFlash() end
            end)
            y = y - 4
            y = heading(p, y, "Reichweite")
            y = checkbox(p, y, "Zauber rot, wenn das Ziel außer Reichweite ist",
                function() return adb.rangeTint ~= false end, function(v)
                    adb.rangeTint = v and true or false
                    if bars and adb.enabled then bars.RefreshRange() end
                end)
            y = y - 4
            y = heading(p, y, "Tastenkürzel")
            y = checkbox(p, y, "Tastenkürzel auf den Tasten zeigen" .. RELOAD,
                function() return adb.hotkeys ~= false end, function(v) adb.hotkeys = v and true or false end)
            y = stepper(p, y, "Schriftgröße der Kürzel" .. RELOAD, function() return adb.hotkeySize or 9 end,
                function(n) adb.hotkeySize = n end, 7, 14, 1, 9)
            return y
        end,
    },
    {
        key = "center", title = "Leistenhintergrund", icon = "Interface\\Icons\\Spell_Nature_ProtectionformNature",
        short = "Grund hinter den Leisten, Schwung und Zauber, EP",
        build = function(p)
            local c = ns.db.centerBlock
            local y = pageHeader(p, "Interface\\Icons\\Spell_Nature_ProtectionformNature", "Leistenhintergrund",
                "Ein ruhiger, dunkler Grund fasst die drei Leisten zu einem Block zusammen. Schwung- und Zauberleiste sitzen direkt darüber.")
            y = master(p, y, "Leistenhintergrund an" .. RELOAD, function() return c.enabled end,
                function(v) c.enabled = v and true or false end)
            y = stepper(p, y, "Deckkraft des Grunds (%)", function() return c.alpha end,
                function(n) if ns.CenterBlock and ns.CenterBlock.SetAlpha and ns.db.centerBlock.enabled then
                    ns.CenterBlock:SetAlpha(n) else c.alpha = n end end, 0, 100, 5, "centerBlock.alpha")
            y = checkbox(p, y, "Rahmen um den Block" .. RELOAD, function() return c.wrap end,
                function(v) c.wrap = v and true or false end)
            y = y - 6
            y = heading(p, y, "Schwung und Zauber")
            y = checkbox(p, y, "Direkt über den Leisten stapeln", function() return c.stack end,
                function(v) c.stack = v and true or false end)
            y = checkbox(p, y, "So breit wie die Leisten" .. RELOAD, function() return c.matchWidth end,
                function(v) c.matchWidth = v and true or false end)
            y = checkbox(p, y, "Schwungtimer nur im Kampf", function() return c.swingCombatOnly end,
                function(v) c.swingCombatOnly = v and true or false end)
            y = button(p, y, "Alle wieder an den Block hängen", function()
                for _, k in ipairs({ "swingMain", "cast", "swingOff", "swingRanged" }) do
                    if ns.db.blizz[k] then ns.db.blizz[k].free = nil end
                end
                c.stack = true
            end)
            y = y - 6
            y = heading(p, y, "Erfahrung")
            y = checkbox(p, y, "EP-Balken unten im Grund" .. RELOAD, function() return c.xp end,
                function(v) c.xp = v and true or false end)
            return y
        end,
    },
    {
        key = "forms", title = "Haltungsleiste", icon = "Interface\\Icons\\Ability_Racial_BearForm",
        short = "Gestalten, Auren, Haltungen",
        build = function(p)
            local y = pageHeader(p, "Interface\\Icons\\Ability_Racial_BearForm", "Haltungsleiste",
                "Die kleine Leiste mit deinen Gestalten (Druide), Auren (Paladin) oder Haltungen. Die aktive leuchtet. Sie sitzt unten mittig in der rechten Tafel; verschiebst du sie selbst, bleibt sie dort.")
            y = master(p, y, "Haltungsleiste anzeigen" .. RELOAD,
                function() return ns.db.stanceBar.enabled end, function(v) ns.db.stanceBar.enabled = v and true or false end)
            y = checkbox(p, y, "Reisegestalt-Taste nimmt im Wasser die Wassergestalt",
                function() return ns.db.stanceBar.smartTravel ~= false end,
                function(v)
                    ns.db.stanceBar.smartTravel = v and true or false
                    if ns.StanceBar and ns.StanceBar.Rebuild then ns.StanceBar:Rebuild() end
                end)
            y = checkbox(p, y, "Alten Haltungs-Balken zusätzlich zeigen" .. RELOAD,
                function() return ns.db.formIndicator.enabled end, function(v) ns.db.formIndicator.enabled = v and true or false end)
            y = button(p, y, "Zurück an ihren Platz (rechte Tafel, unten mittig)", function()
                if ns.StanceBar then ns.StanceBar:BackToBoard() end
            end)
            return y
        end,
    },
    {
        key = "items", title = "Vorratsleiste", icon = "Interface\\Icons\\INV_Potion_54",
        short = "Deine eigene Leiste mit Tränken, Steinen, Essen",
        build = function(p)
            local idb = ns.db.itemBar
            local IB = ns.ItemBar
            local function rebuild() if IB then IB:Rebuild() end end
            local y = pageHeader(p, "Interface\\Icons\\INV_Potion_54", "Vorratsleiste",
                "Du bestimmst, was hineinkommt. Ist etwas aufgebraucht, bleibt das Fach grau stehen, bis du wieder welche hast.")

            -- Eintragen: Item-ID, Name oder Shift-Klick auf einen Gegenstand
            y = heading(p, y, "Gegenstand hinzufügen")
            local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
            box:SetSize(250, 24)
            box:SetPoint("TOPLEFT", PAGE_X + 10, y)
            box:SetAutoFocus(false)
            local hint = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            hint:SetPoint("LEFT", box, "LEFT", 4, 0)
            hint:SetText("Item-ID, Name oder Shift-Klick")
            local add = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            add:SetSize(110, 24)
            add:SetPoint("LEFT", box, "RIGHT", 10, 0)
            add:SetText("Hinzufügen")
            local msg = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            msg:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -4, -6)
            msg:SetWidth(COL_W - 20)
            msg:SetJustifyH("LEFT")

            local grid -- unten
            local function doAdd()
                local ok, res = IB:AddItem(box:GetText())
                if ok then
                    msg:SetText("|cff59e659Hinzugefügt:|r " .. (IB:ItemName(res) or ("Item " .. res)))
                    box:SetText("")
                else
                    msg:SetText("|cffff7777" .. res .. "|r")
                end
                box:ClearFocus()
                if grid then grid.refresh() end
            end
            add:SetScript("OnClick", doAdd)
            box:SetScript("OnEnterPressed", doAdd)
            box:SetScript("OnEscapePressed", box.ClearFocus)
            box:SetScript("OnTextChanged", function(self) hint:SetShown(self:GetText() == "") end)
            -- Shift-Klick auf einen Gegenstand, während das Feld aktiv ist
            local function takeLink(link)
                if box:HasFocus() and type(link) == "string" and link:find("item:") then box:SetText(link) end
            end
            if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", ns.Timed("Options Hook takeLink", takeLink)) end
            if HandleModifiedItemClick then hooksecurefunc("HandleModifiedItemClick", ns.Timed("Options Hook takeLink", takeLink)) end
            y = y - 52

            -- Was schon drin ist (Klick = entfernen)
            y = heading(p, y, "In deiner Leiste  |cff888888(Klick auf ein Fach: entfernen)|r")
            local ICON, PER_ROW, ROWS = 36, 12, 2
            grid = CreateFrame("Frame", nil, p)
            grid:SetPoint("TOPLEFT", PAGE_X + 6, y)
            grid:SetSize(PER_ROW * (ICON + 6), ROWS * (ICON + 6))
            grid.cells = {}
            local empty = grid:CreateFontString(nil, "OVERLAY", "GameFontDisable")
            empty:SetPoint("TOPLEFT", 2, -10)
            empty:SetText("Noch leer – trag oben etwas ein.")
            grid.refresh = function()
                local list = IB:GetPinnedList()
                empty:SetShown(#list == 0)
                for i = 1, PER_ROW * ROWS do
                    local c = grid.cells[i]
                    local id = list[i]
                    if id and not c then
                        c = CreateFrame("Button", nil, grid)
                        ns.SkinButton(c, ICON)
                        c:SetPoint("TOPLEFT", ((i - 1) % PER_ROW) * (ICON + 6), -math.floor((i - 1) / PER_ROW) * (ICON + 6))
                        c:SetScript("OnClick", function(self) IB:RemoveItem(self.itemID); grid.refresh() end)
                        c:SetScript("OnEnter", function(self)
                            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                            GameTooltip:SetItemByID(self.itemID)
                            GameTooltip:AddLine("Klick: aus der Leiste nehmen", 1, 0.5, 0.5)
                            GameTooltip:Show()
                        end)
                        c:SetScript("OnLeave", GameTooltip_Hide)
                        grid.cells[i] = c
                    end
                    if c then
                        c.itemID = id
                        if id then
                            c.icon:SetTexture(C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or select(5, C_Item.GetItemInfoInstant(id)))
                            c:Show()
                        else
                            c:Hide()
                        end
                    end
                end
            end
            p.refreshers[#p.refreshers + 1] = grid.refresh
            y = y - ROWS * (ICON + 6) - 8

            -- Optional: automatisch aus den Taschen auffüllen (zweispaltig)
            y = heading(p, y, "Zusätzlich automatisch auffüllen  |cff888888(optional)|r")
            local half = COL_W / 2
            local i = 0
            local rowY = y
            for _, c in ipairs(IB.CATS) do
                if c.key ~= "pinned" then
                    local col = i % 2
                    if col == 0 and i > 0 then rowY = rowY - 28 end
                    checkbox(p, rowY, c.label, function() return idb.cats[c.key] end, function(v)
                        if InCombatLockdown() then return false end
                        idb.cats[c.key] = v and true or false
                        rebuild()
                    end, col * half)
                    i = i + 1
                end
            end
            y = rowY - 34

            y = heading(p, y, "Aussehen")
            y = checkbox(p, y, "Senkrecht (4 übereinander, dann nächste Spalte)", function() return idb.vertical end, function(v)
                if InCombatLockdown() then return false end
                idb.vertical = v and true or false
                rebuild()
            end)
            y = checkbox(p, y, "Item-ID im Tooltip zeigen", function() return idb.showID end,
                function(v) idb.showID = v and true or false end)
            y = stepper(p, y, "Höchstens so viele Fächer (4 je Reihe)", function() return math.min(idb.max or 12, 12) end, function(n)
                if InCombatLockdown() then return end
                idb.max = n
                rebuild()
            end, 1, 12, 1, "itemBar.max")
            return y
        end,
    },
    {
        key = "map", title = "Karte", icon = "Interface\\Icons\\INV_Misc_Map_01",
        short = "Größe der Karte, Addon-Knöpfe daneben",
        build = function(p)
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Map_01", "Karte",
                "Die eckige Minikarte unten links. Oben links die Lupe (Kräutersuche usw.), unten links der Beutel mit deinen Addons.")
            y = master(p, y, "Eckige Mondhain-Karte benutzen" .. RELOAD,
                function() return ns.db.minimapFrame.enabled end, function(v) ns.db.minimapFrame.enabled = v and true or false end)
            y = stepper(p, y, "Größe der Karte", function() return ns.db.minimapFrame.size end, function(n)
                if ns.Minimap then ns.Minimap:SetSize(n) else ns.db.minimapFrame.size = n end
            end, 120, 320, 10, "minimapFrame.size")
            y = checkbox(p, y, "Addon-Beutel unten links in der Karte" .. RELOAD,
                function() return ns.db.buttonBag.enabled end, function(v) ns.db.buttonBag.enabled = v and true or false end)
            y = checkbox(p, y, "Einzelne runde Addon-Knöpfe verstecken" .. RELOAD,
                function() return ns.db.buttonBag.hideButtons end, function(v) ns.db.buttonBag.hideButtons = v and true or false end)
            y = checkbox(p, y, "Infotafeln links und rechts der Karte" .. RELOAD,
                function() return ns.db.minimapFrame.boards end, function(v) ns.db.minimapFrame.boards = v and true or false end)
            y = stepper(p, y, "Breite der Infotafeln" .. RELOAD, function() return ns.db.minimapFrame.boardWidth end,
                function(n) ns.db.minimapFrame.boardWidth = n end, 80, 300, 10, "minimapFrame.boardWidth")
            y = button(p, y, "Infotafeln zurück an ihren Platz", function()
                ns.db.minimapFrame.boardLeft = {}
                ns.db.minimapFrame.boardRight = {}
                ReloadUI()
            end)
            return y
        end,
    },
    {
        key = "chat", title = "Chat", icon = "Interface\\Icons\\INV_Misc_Note_01",
        short = "Größe und Reiter",
        build = function(p)
            local cdb = ns.db.chat
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Note_01", "Chat",
                "Der schlanke Chat ohne Kasten. Er wächst nach oben und nach rechts, die Ecke links unten bleibt stehen.")
            y = master(p, y, "Schlanken Chat benutzen" .. RELOAD,
                function() return cdb.enabled end, function(v) cdb.enabled = v and true or false end)
            y = stepper(p, y, "Breite", function() return cdb.width end,
                function(n) if ns.Chat then ns.Chat:SetSize(n, nil) else cdb.width = n end end, 200, 800, 10, "chat.width")
            y = stepper(p, y, "Höhe", function() return cdb.height end,
                function(n) if ns.Chat then ns.Chat:SetSize(nil, n) else cdb.height = n end end, 80, 500, 10, "chat.height")
            y = stepper(p, y, "Hintergrund (Deckkraft in %)", function() return cdb.bgAlpha end,
                function(n)
                    cdb.bgAlpha = n
                    if ns.Chat then ns.Chat:UpdateBackground() end
                end, 0, 90, 5, "chat.bgAlpha")
            local colorBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            colorBtn:SetSize(260, 26)
            colorBtn:SetPoint("TOPLEFT", PAGE_X + 4, y)
            local function colorText() colorBtn:SetText("Farbe: " .. (ns.Chat and ns.Chat:ColorLabel() or "Schwarz")) end
            colorBtn:SetScript("OnClick", function()
                if ns.Chat then ns.Chat:NextColor() end
                colorText()
            end)
            p.refreshers[#p.refreshers + 1] = colorText
            y = y - 34
            y = button(p, y, "Reiter neu einrichten", function()
                if ns.Chat then ns.Chat:SetupTabs() end
            end)
            return y
        end,
    },
    {
        key = "questtracker", title = "Questtracker", icon = "Interface\\Icons\\INV_Misc_Book_09",
        short = "Questtracker unten rechts",
        build = function(p)
            local qdb = ns.db.questTracker
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Book_09", "Questtracker",
                "Der Questtracker unten rechts. Größe änderst du an der Ecke unten rechts, Zone und Sortierung oben links im Tracker.")
            y = checkbox(p, y, "Blizzards Questtracker ausblenden" .. RELOAD,
                function() return qdb.hideBlizzard end, function(v) qdb.hideBlizzard = v and true or false end)
            y = checkbox(p, y, "Alle Quests zeigen, nach Gebiet gruppiert (wie bei Questie)",
                function() return qdb.showAll end, function(v)
                    qdb.showAll = v and true or false
                    if ns.QuestTracker and ns.QuestTracker.Refresh then ns.QuestTracker:Refresh() end
                end)
            y = checkbox(p, y, "Questies eigene Questliste ausblenden",
                function() return qdb.hideQuestieTracker ~= false end, function(v) qdb.hideQuestieTracker = v and true or false end)
            return y
        end,
    },
    {
        key = "general", title = "Allgemein", icon = "Interface\\Icons\\INV_Misc_Gear_01",
        short = "Rahmen, Tooltip, Fehlermeldungen, Menüknopf",
        build = function(p)
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Gear_01", "Allgemein",
                "Was für das ganze Interface gilt.")
            y = checkbox(p, y, "Holzrahmen um die Fenster", function() return ns.db.woodFrames ~= false end,
                function(v) ns.db.woodFrames = v and true or false; ns.SetWoodShown(ns.db.woodFrames) end,
                nil, "Dunkler Holzrahmen um Tafeln und Fenster.")
            y = checkbox(p, y, "IDs im Tooltip (Zauber, Auren, Gegenstände)",
                function() return ns.db.tooltip.ids ~= false end, function(v) ns.db.tooltip.ids = v and true or false end,
                nil, "Zeigt im Tooltip die Nummer von Zaubern, Auren und Gegenständen.")
            y = checkbox(p, y, "Rote Spam-Fehler ausblenden (nicht genug Energie, noch nicht bereit …)",
                function() return ns.db.hideSpamErrors ~= false end,
                function(v) ns.db.hideSpamErrors = v and true or false; pcall(ns.ApplyErrorFilter) end)
            y = checkbox(p, y, "Klick ins Leere hebt das Ziel auf (statt Esc)",
                function() return ns.db.deselectOnClick ~= false end,
                function(v) ns.db.deselectOnClick = v and true or false; pcall(ns.ApplyDeselect) end)
            y = checkbox(p, y, "Menüknopf an der Karte" .. RELOAD,
                function() return ns.db.menuButton.enabled end, function(v) ns.db.menuButton.enabled = v and true or false end)
            y = checkbox(p, y, "Mikromenü, Taschen, Erfahrung usw. mit verwalten" .. RELOAD,
                function() return ns.db.manageBlizz end, function(v) ns.db.manageBlizz = v and true or false end)
            return y
        end,
    },
    {
        key = "layout", title = "Layout", icon = "Interface\\Icons\\INV_Misc_Wrench_01",
        short = "Verschieben, UI-Größe, Vorgaben",
        build = function(p)
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Wrench_01", "Layout",
                "Wo was sitzt und wie groß es ist. Im Bearbeitungsmodus: ziehen, Mausrad = Größe (Umschalt: 5 %), anklicken = Regler und genaue Position.")
            y = button(p, y, "Layout bearbeiten", function()
                panel:Hide()
                ns.SetUnlocked(true)
            end)
            y = heading(p, y, "UI-Größe")
            y = stepper(p, y, "UI-Größe gesamt (%)", function() return math.floor((ns.db.uiScale or 1) * 100 + 0.5) end,
                function(n) mod.SetUIScale(n / 100) end, 50, 150, 1, 100,
                "Skaliert das ganze Interface stufenlos (auch Blizzard-Fenster).")
            y = heading(p, y, "Vorgaben")
            y = presetRow(p, y)
            y = heading(p, y, "Grundaufstellung")
            y = button(p, y, "Grundaufstellung (lädt neu)", function()
                if InCombatLockdown() then ns.Print("Im Kampf nicht möglich.") return end
                ns.ApplyDefaultLayout()
                ReloadUI()
            end)
            y = heading(p, y, "Größe einzelner Teile")
            y = sizeRows(p, y)
            return y
        end,
    },
    {
        key = "units", title = "Spieler & Ziel", icon = "Interface\\Icons\\Ability_Hunter_SniperShot",
        short = "Spieler, Ziel, Ziel des Ziels, Fokus",
        build = function(p)
            local u = ns.db.unitFrames
            local y = pageHeader(p, "Interface\\Icons\\Ability_Hunter_SniperShot", "Spieler & Ziel",
                "Spieler links und Ziel rechts neben den Leisten. Verschieben über „Layout bearbeiten“.")
            y = master(p, y, "Mondhain-Einheitenfenster benutzen" .. RELOAD,
                function() return u.enabled end, function(v) u.enabled = v and true or false end)
            y = sizeRow(p, y, "Spieler")
            y = sizeRow(p, y, "Ziel")
            y = checkbox(p, y, "Ziel spiegelgleich zum Spieler (gleiche Höhe)",
                function() return u.mirror ~= false end, function(v)
                    u.mirror = v and true or false
                    if v and ns.UnitFrames then ns.UnitFrames:Mirror("player", "target") end
                end)
            y = y - 6
            y = heading(p, y, "Porträts")
            y = checkbox(p, y, "Porträt beim Spieler" .. RELOAD,
                function() return u.player.portrait end, function(v) u.player.portrait = v and true or false end)
            y = checkbox(p, y, "Porträt beim Ziel" .. RELOAD,
                function() return u.target.portrait end, function(v) u.target.portrait = v and true or false end)
            y = y - 6
            y = heading(p, y, "Aussehen  |cff888888(wirkt sofort)|r")
            local l = u.look
            local function apply() if ns.UnitFrames then ns.UnitFrames:ApplyLook() end end
            y = stepper(p, y, "Farbstärke der Balken (%)", function() return l.colorPct end,
                function(n) l.colorPct = n; apply() end, 20, 100, 5, "unitFrames.look.colorPct")
            y = stepper(p, y, "Hintergrund hinter den Balken (%)", function() return l.barBgAlpha end,
                function(n) l.barBgAlpha = n; apply() end, 0, 100, 5, "unitFrames.look.barBgAlpha")
            y = stepper(p, y, "Hintergrund des Fensters (%)", function() return l.frameAlpha end,
                function(n) l.frameAlpha = n; apply() end, 0, 100, 5, "unitFrames.look.frameAlpha")
            y = stepper(p, y, "Schriftgröße", function() return l.fontSize end,
                function(n) l.fontSize = n; apply() end, 9, 18, 1, "unitFrames.look.fontSize")
            y = checkbox(p, y, "Dunkle Kontur um die Schrift", function() return l.outline end,
                function(v) l.outline = v and true or false; apply() end)
            y = y - 6
            y = heading(p, y, "Auren am Ziel  |cff888888(wirkt sofort)|r")
            local ta = u.targetAuras
            local function applyA() if ns.UnitFrames and ns.UnitFrames.RefreshAuras then ns.UnitFrames:RefreshAuras() end end
            y = checkbox(p, y, "Blizzards Symbole übernehmen (aktualisieren sich auch im Kampf)",
                function() return ta.blizzard ~= false end, function(v) ta.blizzard = v and true or false; applyA() end)
            y = stepper(p, y, "Größe der Stärkungen (Pixel)", function() return ta.size or 22 end,
                function(n) ta.size = n; applyA() end, 12, 48, 1, "unitFrames.targetAuras.size")
            y = stepper(p, y, "Größe meiner Schwächungen (Pixel)" .. RELOAD, function() return ta.mineSize or 30 end,
                function(n) ta.mineSize = n end, 16, 48, 1, 30)
            y = stepper(p, y, "Größe fremder Schwächungen (Pixel)" .. RELOAD, function() return ta.otherSize or 22 end,
                function(n) ta.otherSize = n end, 12, 40, 1, 22)
            y = stepper(p, y, "Höchstens so viele Symbole", function() return ta.max or 16 end,
                function(n) ta.max = n; applyA() end, 4, 32, 1, "unitFrames.targetAuras.max")
            y = checkbox(p, y, "Schwächungen zeigen", function() return ta.debuffs ~= false end,
                function(v) ta.debuffs = v and true or false; applyA() end)
            y = checkbox(p, y, "  nur meine eigenen (im Kampf entscheidet Blizzard)", function() return ta.onlyMine end,
                function(v) ta.onlyMine = v and true or false; applyA() end)
            y = checkbox(p, y, "Stärkungen zeigen", function() return ta.buffs ~= false end,
                function(v) ta.buffs = v and true or false; applyA() end)
            y = checkbox(p, y, "  bei Gegnern nur bannbare (Magie)", function() return ta.enemyDispel end,
                function(v) ta.enemyDispel = v and true or false; applyA() end)
            y = y - 6
            y = heading(p, y, "Reichweite")
            ns.db.range = ns.db.range or {}
            local rg = ns.db.range
            y = checkbox(p, y, "Außer Reichweite blass (Ziel, Fokus, Ziel des Ziels, Begleiter) – /reload",
                function() return rg.enabled ~= false end, function(v) rg.enabled = v and true or false end)
            y = checkbox(p, y, "Entfernung am Zielfenster anzeigen („≤ 30 m“)",
                function() return rg.text == true end, function(v) rg.text = v and true or false end)
            y = heading(p, y, "Weitere Fenster")
            y = checkbox(p, y, "Ziel des Ziels" .. RELOAD,
                function() return u.targettarget.enabled end, function(v) u.targettarget.enabled = v and true or false end)
            y = checkbox(p, y, "Fokus" .. RELOAD,
                function() return u.focus.enabled end, function(v) u.focus.enabled = v and true or false end)
            y = checkbox(p, y, "Begleiter" .. RELOAD,
                function() return u.pet.enabled end, function(v) u.pet.enabled = v and true or false end)
            y = y - 6
            y = heading(p, y, "Mehr")
            y = checkbox(p, y, "PvP-Wappen am Rahmen, wenn jemand PvP-markiert ist",
                function() return u.pvpIcon ~= false end,
                function(v) u.pvpIcon = v and true or false; if ns.UnitFrames and ns.UnitFrames.RefreshPvP then ns.UnitFrames:RefreshPvP() end end)
            y = checkbox(p, y, "Blizzards eigene Spieler-/Zielfenster ausblenden" .. RELOAD,
                function() return u.hideBlizzard end, function(v) u.hideBlizzard = v and true or false end)
            return y
        end,
    },
    {
        key = "group", title = "Gruppe & Schlachtzug", icon = "Interface\\Icons\\Spell_Nature_Rejuvenation",
        short = "Gruppen- und Schlachtzugsrahmen, Klickzauber",
        build = function(p)
            local g = ns.db.groupFrames
            local G = ns.GroupFrames
            local y = pageHeader(p, "Interface\\Icons\\Spell_Nature_Rejuvenation", "Gruppe & Schlachtzug",
                "Linksklick auf einen Rahmen visiert an. Was die anderen Maustasten wirken, legst du hier fest.")
            y = master(p, y, "Mondhain-Gruppenfenster benutzen" .. RELOAD,
                function() return g.enabled end, function(v) g.enabled = v and true or false end)
            y = sizeRow(p, y, "Gruppe")
            y = sizeRow(p, y, "Schlachtzug")
            y = checkbox(p, y, "Auch allein anzeigen (zum Einrichten)", function() return g.showSolo end,
                function(v) if G then return G:SetShowSolo(v and true or false) end end)
            -- Testmodus: ausgedachte Mitglieder
            local function testBtn(kind, label, xoff)
                local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
                b:SetSize(200, 26)
                b:SetPoint("TOPLEFT", PAGE_X + 4 + xoff, y)
                local function txt() b:SetText((G:IsTest(kind) and "Test aus: " or "Test an: ") .. label) end
                b:SetScript("OnClick", function()
                    if InCombatLockdown() then return end
                    G:SetTest(kind, not G:IsTest(kind))
                    txt()
                end)
                p.refreshers[#p.refreshers + 1] = txt
            end
            testBtn("party", "Gruppe", 0)
            testBtn("raid", "Schlachtzug", 210)
            y = y - 34
            y = y - 4
            y = heading(p, y, "Klickzauber  |cff888888(Zauber aus dem Zauberbuch aufs Feld ziehen oder Namen tippen)|r")
            for _, row in ipairs(G.CLICK_ROWS) do
                local t = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                t:SetPoint("TOPLEFT", PAGE_X + 6, y - 5)
                t:SetText(row.label)
                local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
                box:SetSize(250, 22)
                box:SetPoint("TOPLEFT", PAGE_X + 200, y)
                box:SetAutoFocus(false)
                local function save()
                    local txt = (box:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
                    g.clicks[row.key] = (txt ~= "") and txt or nil
                end
                local function takeSpell()
                    local kind, a, b, spellID = GetCursorInfo()
                    if kind ~= "spell" then return end
                    local name = spellID and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
                    if not name and a and C_SpellBook and C_SpellBook.GetSpellBookItemName then
                        name = C_SpellBook.GetSpellBookItemName(a, b)
                    end
                    if not name and a and GetSpellBookItemName then name = GetSpellBookItemName(a, b) end
                    ClearCursor()
                    if name then box:SetText(name); save() end
                end
                box:SetScript("OnReceiveDrag", takeSpell)
                box:HookScript("OnMouseDown", takeSpell)
                box:SetScript("OnEnterPressed", function(self) save(); self:ClearFocus() end)
                box:SetScript("OnEditFocusLost", save)
                box:SetScript("OnEscapePressed", box.ClearFocus)
                p.refreshers[#p.refreshers + 1] = function() box:SetText(g.clicks[row.key] or "") end
                y = y - 26
            end
            y = y - 4
            y = button(p, y, "Übernehmen (lädt neu)", function()
                if InCombatLockdown() then ns.Print("Im Kampf nicht möglich.") return end
                ReloadUI()
            end)
            y = heading(p, y, "Mehr")
            y = checkbox(p, y, "Blizzards Gruppen-/Schlachtzugsrahmen ausblenden" .. RELOAD,
                function() return g.hideBlizzard end, function(v) g.hideBlizzard = v and true or false end)
            -- Ben 28.11.: Markierungen und Schlachtgruppen-Steuerung
            local rt = ns.db.raidTools or {}
            ns.db.raidTools = rt
            local function rtApply() if ns.RaidTools and ns.RaidTools.Apply then ns.RaidTools.Apply() end end
            y = heading(p, y, "Markierungen & Steuerung")
            y = checkbox(p, y, "Markierungsleiste (Klick: Ziel, Umschalt+Klick: Boden)", function() return rt.barOn ~= false end,
                function(v) rt.barOn = v and true or false; rtApply() end)
            y = checkbox(p, y, "      auch ohne Gruppe zeigen", function() return rt.barSolo == true end,
                function(v) rt.barSolo = v and true or false; rtApply() end)
            y = checkbox(p, y, "Schlachtgruppen-Steuerung (Lasche oben)", function() return rt.panelOn ~= false end,
                function(v) rt.panelOn = v and true or false; rtApply() end)
            y = stepper(p, y, "Countdown in Sekunden" .. RELOAD, function() return rt.countdown or 10 end,
                function(v) rt.countdown = v end, 3, 30, 1, 10)
            y = checkbox(p, y, "Haupttank-Fenster im Schlachtzug (Tank + Ziel)" .. RELOAD,
                function() return not (ns.db.mainTanks and ns.db.mainTanks.enabled == false) end,
                function(v) ns.db.mainTanks = ns.db.mainTanks or {}; ns.db.mainTanks.enabled = v end)
            return y
        end,
    },
    {
        key = "auras", title = "Auren", icon = "Interface\\Icons\\Spell_Nature_Regeneration",
        short = "Deine Stärkungen und Schwächungen oben rechts",
        build = function(p)
            local a = ns.db.auras
            local function refresh() if ns.PlayerAuras then ns.PlayerAuras:Refresh() end end
            local y = pageHeader(p, "Interface\\Icons\\Spell_Nature_Regeneration", "Auren",
                "Deine Auren oben rechts: Stärkungen, darunter Schwächungen. Rechtsklick auf eine Stärkung entfernt sie (nur außerhalb des Kampfes). Auren am Ziel: Seite „Spieler & Ziel“.")
            y = master(p, y, "Mondhain-Auren benutzen" .. RELOAD,
                function() return a.enabled end, function(v) a.enabled = v and true or false end)
            y = stepper(p, y, "Größe der Symbole", function() return a.size end,
                function(n) a.size = n; refresh() end, 16, 64, 1, "auras.size")
            y = stepper(p, y, "Symbole pro Reihe", function() return a.perRow end,
                function(n) a.perRow = n; refresh() end, 4, 20, 1, "auras.perRow")
            y = checkbox(p, y, "Restzeit unter dem Symbol", function() return a.showTime end,
                function(v) a.showTime = v and true or false; refresh() end)
            local tb = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            tb:SetSize(260, 26)
            tb:SetPoint("TOPLEFT", PAGE_X + 4, y)
            local PA = ns.PlayerAuras
            local function tbText() tb:SetText(PA:IsTest() and "Test aus" or "Test an: je zwei Reihen") end
            tb:SetScript("OnClick", function()
                if InCombatLockdown() then return end
                PA:SetTest(not PA:IsTest())
                tbText()
            end)
            p.refreshers[#p.refreshers + 1] = tbText
            y = y - 34
            y = checkbox(p, y, "Blizzards eigene Stärkungsleiste ausblenden" .. RELOAD,
                function() return a.hideBlizzard end, function(v) a.hideBlizzard = v and true or false end)
            -- Ben 04.12.: Buff-Knopf gehört Mondhain (eigenständig, ohne Multibox)
            local BB = ns.BuffButton
            if BB then
                y = y - 8
                y = heading(p, y, "Buff-Knopf")
                y = checkbox(p, y, "Buff-Knopf zeigen", function() return BB:IsShown() end,
                    function(v) return BB:SetShown(v) end)
                y = checkbox(p, y, "Für 10 Spieler (im Schlachtzug Gruppe 1 und 2; aus = nur eigene 5er-Gruppe)",
                    function() return BB:GetSize() == 10 end, function(v) return BB:SetSize(v and 10 or 5) end)
                y = button(p, y, "Buffs verteilen …", function() BB:TogglePanel() end)
                y = button(p, y, "Buff-Knopf in die Bildmitte holen", function() BB:Center() end)
            end
            return y
        end,
    },
    {
        key = "branch", title = "Skin & Unterbau", icon = "Interface\\Icons\\Ability_Druid_ManaTree",
        short = "Skin, Farbe, Unterbau am unteren Rand, Deko",
        build = function(p)
            local b = ns.db.branch
            local function refresh() if ns.Branch and ns.Branch.Refresh then ns.Branch:Refresh() end end
            local y = pageHeader(p, "Interface\\Icons\\Ability_Druid_ManaTree", "Skin & Unterbau",
                "Der Skin bestimmt Farbe und Rahmen. Der Unterbau zieht sich am unteren Rand über Chat, Infotafeln, Karte, Leisten und Quests; Spieler und Ziel bleiben draußen.")
            y = master(p, y, "Unterbau über die ganze Breite (ersetzt den klassischen)" .. RELOAD, function() return b.enabled end,
                function(v) b.enabled = v and true or false end)
            y = stepper(p, y, "Dicke des Unterbaus", function() return b.thickness end,
                function(n) b.thickness = n; refresh() end, 16, 60, 1, "branch.thickness")
            y = stepper(p, y, "Höhen und Tiefen", function() return b.wave end,
                function(n) b.wave = n; refresh() end, 0, 14, 1, "branch.wave")
            y = stepper(p, y, "Deckkraft der Fläche (%)", function() return b.fillAlpha end,
                function(n) b.fillAlpha = n; refresh() end, 0, 100, 1, "branch.fillAlpha")
            y = stepper(p, y, "Helligkeit der Fläche (%)", function() return b.fillBright end,
                function(n) b.fillBright = n; refresh() end, 30, 130, 1, "branch.fillBright")
            -- Farbstimmung durchschalten
            local palBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            palBtn:SetSize(260, 26)
            palBtn:SetPoint("TOPLEFT", PAGE_X + 4, y)
            local function palText()
                local P = ns.Branch and ns.Branch.PALETTES
                local e = P and P[b.palette or "mahagoni"]
                palBtn:SetText("Skin: " .. (e and e.label or "Mahagoni"))
            end
            -- Ben 01.12.: Auswahlliste statt Durchklicken
            local function arrow(btn)
                local a = btn:CreateTexture(nil, "OVERLAY")
                a:SetSize(12, 12)
                a:SetPoint("RIGHT", -10, 0)
                a:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
                a:SetRotation(-math.pi / 2)
                btn.ddArrow = a
            end
            arrow(palBtn)
            palBtn:SetScript("OnClick", function(self)
                skinMenu(self, function()
                    palText()
                    if palBtn.onPick then palBtn.onPick() end
                end)
            end)
            p.refreshers[#p.refreshers + 1] = palText
            y = y - 34
            -- Mittelstück des Klassen-Skins (z. B. Paladin: Silberne Hand, Hammer, Libram)
            local crestBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            crestBtn:SetSize(260, 26)
            crestBtn:SetPoint("TOPLEFT", PAGE_X + 4, y)
            local function crestList()
                local P = ns.Branch and ns.Branch.PALETTES
                local e = P and P[b.palette or "mahagoni"]
                local a = e and type(e.arch) == "table" and e.arch
                return a and type(a.crests) == "table" and #a.crests > 0 and a.crests or nil
            end
            local function crestText()
                local list = crestList()
                if not list then
                    crestBtn:SetText("Mittelstück: – (nur mit Klassen-Skin)")
                    crestBtn:Disable()
                    return
                end
                crestBtn:Enable()
                local cur = list[1]
                for _, c in ipairs(list) do if c.key == b.crest then cur = c end end
                crestBtn:SetText("Mittelstück: " .. (cur.label or cur.key))
            end
            arrow(crestBtn)
            crestBtn:SetScript("OnClick", function(self)
                local list = crestList()
                if not (list and MenuUtil and MenuUtil.CreateContextMenu) then return end
                MenuUtil.CreateContextMenu(self, function(_, root)
                    root:CreateTitle("Mittelstück")
                    for i, c in ipairs(list) do
                        root:CreateRadio(c.label or c.key, function()
                            return b.crest == c.key or (b.crest == nil and i == 1)
                        end, function()
                            b.crest = c.key
                            crestText()
                            refresh()
                        end)
                    end
                end)
            end)
            palBtn.onPick = crestText
            p.refreshers[#p.refreshers + 1] = crestText
            y = y - 34
            y = y - 6
            y = heading(p, y, "Deko")
            y = checkbox(p, y, "Schatten und Glanzkante (Tiefe)", function() return b.depth ~= false end,
                function(v) b.depth = v and true or false; refresh() end)
            y = checkbox(p, y, "Schnörkel am Unterbau", function() return b.tendrils ~= false end,
                function(v) b.tendrils = v and true or false; refresh() end)
            y = checkbox(p, y, "Mittelstück oben in der Mitte", function() return b.moon ~= false end,
                function(v) b.moon = v and true or false; refresh() end)
            y = checkbox(p, y, "EP-Anzeige über den Quests (wächst mit den EP)" .. RELOAD,
                function() return b.xpBranch ~= false end, function(v) b.xpBranch = v and true or false end)
            y = checkbox(p, y, "Ruf-Anzeige darüber (verfolgte Fraktion)" .. RELOAD,
                function() return b.repBranch ~= false end, function(v) b.repBranch = v and true or false end)
            y = checkbox(p, y, "Zauber-Anzeige im Unterbau statt Zauberleiste (rechts der Karte)" .. RELOAD,
                function() return b.castBranch ~= false end, function(v) b.castBranch = v and true or false end)
            y = checkbox(p, y, "Blätter am Unterbau", function() return b.leaves ~= false end,
                function(v) b.leaves = v and true or false; refresh() end)
            y = checkbox(p, y, "Schwebende Lichter", function() return b.wisps ~= false end,
                function(v) b.wisps = v and true or false; refresh() end)
            return y
        end,
    },
    {
        key = "root", title = "Unterbau (klassisch)", icon = "Interface\\Icons\\Spell_Nature_StrangleVines",
        short = "Der ältere Unterbau mit EP-Anzeige",
        build = function(p)
            local r = ns.db.root
            local y = pageHeader(p, "Interface\\Icons\\Spell_Nature_StrangleVines", "Unterbau (klassisch)",
                "Der ältere Unterbau am unteren Rand. Wirkt nur, wenn „Unterbau über die ganze Breite“ (Seite „Skin & Unterbau“) aus ist.")
            y = master(p, y, "Klassischen Unterbau anzeigen" .. RELOAD, function() return r.enabled end,
                function(v) r.enabled = v and true or false end)
            y = stepper(p, y, "Dicke" .. RELOAD, function() return r.thickness end,
                function(n) r.thickness = n end, 12, 48, 1, "root.thickness")
            y = checkbox(p, y, "Bogen über die Leisten" .. RELOAD, function() return r.arch end,
                function(v) r.arch = v and true or false end)
            y = stepper(p, y, "Höhe des Bogens" .. RELOAD, function() return r.archHeight end,
                function(n) r.archHeight = n end, 80, 260, 1, "root.archHeight")
            y = checkbox(p, y, "Fläche auch rechts" .. RELOAD, function() return r.bedRight end,
                function(v) r.bedRight = v and true or false end)
            y = stepper(p, y, "Höhe rechts" .. RELOAD, function() return r.bedHeightRight end,
                function(n) r.bedHeightRight = n end, 80, 400, 1, "root.bedHeightRight")
            y = checkbox(p, y, "Fläche links hinter Chat und Karte" .. RELOAD, function() return r.bed end,
                function(v) r.bed = v and true or false end)
            y = stepper(p, y, "Höhe der Fläche links" .. RELOAD, function() return r.bedHeight end,
                function(n) r.bedHeight = n end, 100, 400, 1, "root.bedHeight")
            y = checkbox(p, y, "Rahmen um den Questtracker" .. RELOAD, function() return r.questWrap end,
                function(v) r.questWrap = v and true or false end)
            y = checkbox(p, y, "Rahmen um die Infotafeln" .. RELOAD, function() return r.wrapBoards end,
                function(v) r.wrapBoards = v and true or false end)
            y = stepper(p, y, "Dicke der Rahmen" .. RELOAD, function() return r.wrapThickness end,
                function(n) r.wrapThickness = n end, 12, 48, 1, "root.wrapThickness")
            y = checkbox(p, y, "Knoten um die Kartenecke" .. RELOAD, function() return r.knot end,
                function(v) r.knot = v and true or false end)
            y = checkbox(p, y, "Deko hinter Spieler und Ziel" .. RELOAD, function() return r.shoots end,
                function(v) r.shoots = v and true or false end)
            y = checkbox(p, y, "EP-Anzeige in der Mitte" .. RELOAD, function() return r.xp end,
                function(v) r.xp = v and true or false end)
            y = checkbox(p, y, "Blizzards EP-Balken ausblenden" .. RELOAD, function() return r.hideXPBar end,
                function(v) r.hideXPBar = v and true or false end)
            return y
        end,
    },
    {
        key = "combat", title = "Kampfanzeige", icon = "Interface\\Icons\\Ability_Druid_Rake",
        short = "Anzeige bei Kampfbeginn und -ende",
        build = function(p)
            local c = ns.db.combatAlert
            local CA = ns.CombatAlert
            local y = pageHeader(p, "Interface\\Icons\\Ability_Druid_Rake", "Kampfanzeige",
                "Kurze Anzeige mitten im Bild, wenn ein Kampf beginnt oder endet – und gekreuzte Schwerter am Spielerfenster, solange du kämpfst.")
            y = checkbox(p, y, "Anzeige mitten im Bild" .. RELOAD, function() return c.enabled end,
                function(v) c.enabled = v and true or false end)
            y = checkbox(p, y, "Schwerter am Spielerfenster im Kampf", function() return ns.db.unitFrames.combatIcon ~= false end,
                function(v) ns.db.unitFrames.combatIcon = v and true or false end)
            y = checkbox(p, y, "Ton bei Kampfbeginn", function() return c.sound end,
                function(v) c.sound = v and true or false end)
            y = y - 4
            y = heading(p, y, "Texte")
            local function textRow(label, key)
                local t = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                t:SetPoint("TOPLEFT", PAGE_X + 6, y - 5)
                t:SetText(label)
                local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
                box:SetSize(250, 22)
                box:SetPoint("TOPLEFT", PAGE_X + 150, y)
                box:SetAutoFocus(false)
                local function save() c[key] = box:GetText() end
                box:SetScript("OnEnterPressed", function(self) save(); self:ClearFocus() end)
                box:SetScript("OnEditFocusLost", save)
                box:SetScript("OnEscapePressed", box.ClearFocus)
                p.refreshers[#p.refreshers + 1] = function() box:SetText(c[key] or "") end
                y = y - 28
            end
            textRow("Kampfbeginn", "textIn")
            textRow("Kampfende", "textOut")
            y = y - 4
            y = heading(p, y, "Vorschau")
            local b1 = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            b1:SetSize(200, 26); b1:SetPoint("TOPLEFT", PAGE_X + 4, y); b1:SetText("Kampfbeginn zeigen")
            b1:SetScript("OnClick", function() if CA then CA:Play(true) end end)
            local b2 = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            b2:SetSize(200, 26); b2:SetPoint("TOPLEFT", PAGE_X + 214, y); b2:SetText("Kampfende zeigen")
            b2:SetScript("OnClick", function() if CA then CA:Play(false) end end)
            y = y - 34
            y = y - 6
            y = heading(p, y, "Stufenaufstieg")
            local lu = ns.db.levelUp
            y = checkbox(p, y, "Animation beim Stufenaufstieg (Blitz, Stufe, Zeichen der Spezialisierung)",
                function() return lu.enabled ~= false end, function(v) lu.enabled = v and true or false end)
            y = checkbox(p, y, "Blizzards eigenes Stufenbanner ausblenden",
                function() return lu.hideBlizzard ~= false end, function(v) lu.hideBlizzard = v and true or false end)
            y = button(p, y, "Vorschau (nächster Baum)", function() if ns.LevelUp then ns.LevelUp:Preview() end end)
            y = y - 6
            y = heading(p, y, "Schadensmesser")
            ns.db.meterSkin = ns.db.meterSkin or {}
            local ms = ns.db.meterSkin
            y = checkbox(p, y, "Blizzards Schadensmesser im Mondhain-Look (Rahmen des Skins, eigene Balken) – /reload",
                function() return ms.enabled ~= false end, function(v) ms.enabled = v and true or false end)
            return y
        end,
    },
    {
        key = "loot", title = "Beute & Händler", icon = "Interface\\Icons\\INV_Misc_Bag_10_Green",
        short = "Automatisch plündern, Hinweis bei guter Beute",
        build = function(p)
            local L = ns.db.loot
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Bag_10_Green", "Beute & Händler",
                "Alles wird automatisch geplündert. Bei guter Beute kommt ein kleiner Hinweis, woher sie stammt – und der Gegenstand merkt sich das für später im Tooltip.")
            y = master(p, y, "Beute-Teil an" .. RELOAD, function() return L.enabled end,
                function(v) L.enabled = v and true or false end)
            y = checkbox(p, y, "Automatisch plündern", function() return L.autoLoot end,
                function(v) if ns.Loot then ns.Loot:SetAutoLoot(v) else L.autoLoot = v and true or false end end)
            y = checkbox(p, y, "Hinweis bei guter Beute", function() return L.popups ~= false end,
                function(v) L.popups = v and true or false end)
            y = checkbox(p, y, "Herkunft im Gegenstands-Tooltip", function() return L.tooltip ~= false end,
                function(v) L.tooltip = v and true or false end)
            y = y - 4
            local q = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            q:SetSize(260, 26)
            q:SetPoint("TOPLEFT", PAGE_X + 4, y)
            local function qText()
                local name = ns.Loot and ns.Loot:QualityName(L.minQuality or 2) or tostring(L.minQuality)
                q:SetText("Hinweis ab: " .. name .. " (klicken zum Wechseln)")
            end
            q:SetScript("OnClick", function()
                if ns.Loot then ns.Loot:CycleQuality() end
                qText()
            end)
            p.refreshers[#p.refreshers + 1] = qText
            y = y - 34
            y = heading(p, y, "Ausprobieren")
            y = button(p, y, "Probe-Hinweis zeigen", function() if ns.Loot then ns.Loot:Test() end end)
            y = button(p, y, "Letzte Beute im Chat auflisten", function() if ns.Loot then ns.Loot:List() end end)
            y = heading(p, y, "Händler")
            y = checkbox(p, y, "Händlerliste mit Suche und Filter (statt Seiten)" .. RELOAD,
                function() return ns.db.merchant.enabled end, function(v) ns.db.merchant.enabled = v and true or false end)
            return y
        end,
    },
    {
        key = "questauto", title = "Quest-Automatik", icon = "Interface\\Icons\\INV_Misc_Book_08",
        short = "Automatisch annehmen/abgeben, Meldungen",
        build = function(p)
            local qh = ns.db.questHelp
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Book_08", "Quest-Automatik",
                "Alles rund um Quests an einem Ort: automatisch annehmen und abgeben, Fortschritt melden, Hilfen im Questlog. Shift beim Ansprechen eines NPCs schaltet die Automatik für dieses eine Mal ab.")
            y = heading(p, y, "Automatik")
            y = checkbox(p, y, "Quests automatisch annehmen",
                function() return qh.autoAccept ~= false end, function(v) qh.autoAccept = v and true or false end)
            y = checkbox(p, y, "Quests automatisch abgeben (gibt es Belohnungen zur Wahl, wählst du selbst)",
                function() return qh.autoTurnIn ~= false end, function(v) qh.autoTurnIn = v and true or false end)
            y = y - 4
            y = heading(p, y, "Questpunkte auf den Karten (Daten: Questie)")
            ns.db.questMap = ns.db.questMap or {}
            local qm = ns.db.questMap
            local function qmSet(k) return function(v) qm[k] = v and true or false; if ns.QuestMap and ns.QuestMap.Apply then ns.QuestMap:Apply() end end end
            y = checkbox(p, y, "Questpunkte anzeigen (braucht Questie)", function() return qm.enabled ~= false end, qmSet("enabled"))
            y = checkbox(p, y, "      auf der Weltkarte", function() return qm.worldmap ~= false end, qmSet("worldmap"))
            y = checkbox(p, y, "      auf der Minimap", function() return qm.minimap ~= false end, qmSet("minimap"))
            y = checkbox(p, y, "      Gebiete, in denen die Ziele stehen", function() return qm.areas ~= false end, qmSet("areas"))
            y = checkbox(p, y, "      einzelne Spawnpunkte", function() return qm.spawns == true end, qmSet("spawns"))
            y = checkbox(p, y, "      Questgeber (! annehmen, ? abgeben)", function() return qm.givers ~= false end, qmSet("givers"))
            y = checkbox(p, y, "      Questies eigene Kartensymbole ausblenden", function() return qm.hideQuestie ~= false end, qmSet("hideQuestie"))
            y = checkbox(p, y, "      Quests im Tooltip am NPC (gibt / nimmt an / Questziel)", function() return qm.tooltip ~= false end,
                function(v) qm.tooltip = v and true or false end)
            y = checkbox(p, y, "      Auch niedrigstufige Quests zeigen (grau, Karte + Tooltip)", function() return qm.lowLevel ~= false end,
                function(v) qm.lowLevel = v and true or false; if ns.QuestMap and ns.QuestMap.Apply then ns.QuestMap:Apply() end end)
            y = y - 6
            local H = ns.HTQ()
            if H then
                y = heading(p, y, "How to Quest (Rundreise & Levelplan)")
                local tdb = H:DB()
                y = checkbox(p, y, "Richtungspfeil zeigen (wie TomTom)",
                    function() return tdb.arrow ~= false end,
                    function(v) tdb.arrow = v and true or false; H:UpdateArrow() end)
                y = button(p, y, "Fenster und Pfeil an den Standardplatz", function()
                    if SlashCmdList.HOWTOQUEST then SlashCmdList.HOWTOQUEST("reset") end
                end)
                y = y - 6
            end
            y = heading(p, y, "Quests melden")
            y = checkbox(p, y, "Meldungen an",
                function() return qh.announce ~= false end, function(v) qh.announce = v and true or false end)
            y = checkbox(p, y, "      Quest angenommen (nur der Titel)",
                function() return qh.announceAccept ~= false end, function(v) qh.announceAccept = v and true or false end)
            y = checkbox(p, y, "      Zwischenstände (z. B. 3/8 getötet)",
                function() return qh.announceProgress == true end, function(v) qh.announceProgress = v and true or false end)
            y = checkbox(p, y, "      Quest fertig (erst wenn alle Ziele erfüllt sind)",
                function() return qh.announceDone ~= false end, function(v) qh.announceDone = v and true or false end)
            y = y - 4
            y = checkbox(p, y, "      an mich (nur im eigenen Chat, z. B. allein unterwegs)",
                function() return qh.announceSelf == true end, function(v) qh.announceSelf = v and true or false end)
            y = checkbox(p, y, "      an die Gruppe",
                function() return qh.announceParty ~= false end, function(v) qh.announceParty = v and true or false end)
            y = checkbox(p, y, "      an den Schlachtzug",
                function() return qh.announceRaid == true end, function(v) qh.announceRaid = v and true or false end)
            y = y - 4
            y = heading(p, y, "Im Questlog")
            y = checkbox(p, y, "Beste Belohnung (Verkaufswert) mit Münze markieren",
                function() return qh.bestReward ~= false end, function(v) qh.bestReward = v and true or false end)
            y = checkbox(p, y, "Zeigen, wer aus der Gruppe die Quest auch hat",
                function() return qh.party ~= false end, function(v) qh.party = v and true or false end)
            return y
        end,
    },
    {
        key = "watch", title = "Aura-Wächter", icon = "Interface\\Icons\\Spell_Nature_Thorns",
        short = "Buffs, DoTs, Laufzeiten, Abklingzeiten",
        build = function(p)
            -- Ben 28.11.: wie WeakAuras/Blizzards Abklingzeiten-Manager – links die
            -- Liste, rechts die Einstellungen des gewählten Eintrags
            local w = ns.db.tracker
            local T = ns.Tracker
            local y = pageHeader(p, "Interface\\Icons\\Spell_Nature_Thorns", "Aura-Wächter",
                "Links auswählen, rechts einstellen. Verschieben: „Symbole verschieben“ – dort haften Symbole magnetisch aneinander, Mausrad = Größe.")
            local LIST_X, LIST_W, H = 30, 236, 430
            local DX = LIST_X + LIST_W + 22
            local DW = W - DX - 30
            local top = y - 4

            -- Rahmen der Liste
            local box = CreateFrame("Frame", nil, p, "BackdropTemplate")
            box:SetPoint("TOPLEFT", LIST_X, top)
            box:SetSize(LIST_W, H)
            box:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
            box:SetBackdropColor(0, 0, 0, 0.35)
            box:SetBackdropBorderColor(1, 0.49, 0.04, 0.35)
            local sf = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
            sf:SetPoint("TOPLEFT", 4, -4)
            sf:SetPoint("BOTTOMRIGHT", -26, 4)
            local content = CreateFrame("Frame", nil, sf)
            content:SetSize(LIST_W - 30, 10)
            sf:SetScrollChild(content)

            -- rechte Seite
            local det = CreateFrame("Frame", nil, p)
            det:SetPoint("TOPLEFT", DX, top)
            det:SetSize(DW, H)

            local sel = "general"          -- "general", "new" oder Eintrag
            local rows = {}
            local refreshList, showDetail

            -- Bausteine rechts (werden je Ansicht ein-/ausgeblendet)
            local views = { general = {}, new = {}, item = {} }
            local function add(view, obj) table.insert(views[view], obj) return obj end
            local function dcheck(view, yy, label, get, set)
                local c = add(view, CreateFrame("CheckButton", nil, det, "UICheckButtonTemplate"))
                c:SetSize(26, 26)
                c:SetPoint("TOPLEFT", 0, yy)
                local t = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")   -- hängt am Kästchen
                t:SetPoint("LEFT", c, "RIGHT", 4, 0)
                t:SetText(label)
                c.label = t
                c:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); refreshList() end)
                c.refresh = function() c:SetChecked(get() and true or false) end
                return c
            end
            local function dbutton(view, x, yy, wid, label, fn)
                local b = add(view, CreateFrame("Button", nil, det, "UIPanelButtonTemplate"))
                b:SetSize(wid, 24)
                b:SetPoint("TOPLEFT", x, yy)
                b:SetText(label)
                b:SetScript("OnClick", fn)
                return b
            end
            local function dtext(view, x, yy, tmpl)
                local t = add(view, det:CreateFontString(nil, "OVERLAY", tmpl or "GameFontHighlight"))
                t:SetPoint("TOPLEFT", x, yy)
                t:SetWidth(DW - x)
                t:SetJustifyH("LEFT")
                return t
            end

            -- Ansicht „Allgemein“
            local g = dtext("general", 0, 0, "GameFontNormalLarge"); g:SetText("Allgemein")
            dcheck("general", -30, "Aura-Wächter an" .. RELOAD, function() return w.enabled ~= false end, function(v) w.enabled = v end)
            dcheck("general", -58, "Sprachausgabe (eigene Aufnahme, sonst Systemstimme)", function() return w.voice ~= false end, function(v) w.voice = v end)
            dcheck("general", -86, "Nachbuffen in Städten/Gasthäusern ausblenden", function() return w.hideResting ~= false end, function(v) w.hideResting = v end)
            dcheck("general", -114, "Vorwarnung 30 s vor dem Auslaufen (ohne Kampf)", function() return (w.warnBefore or 30) > 0 end, function(v) w.warnBefore = v and 30 or 0 end)
            dcheck("general", -286, "Ohne Aufnahme: Systemstimme statt Warnton", function() return w.fallback == "tts" end, function(v) w.fallback = v and "tts" or nil end)
            dcheck("general", -352, "Schlafsack-Uhr (3 min bis „Gut erholt“ voll)" .. RELOAD,
                function() return not (ns.db.restTimer and ns.db.restTimer.enabled == false) end,
                function(v) ns.db.restTimer = ns.db.restTimer or {}; ns.db.restTimer.enabled = v end)
            local LOUD = { "normal", "laut", "sehr laut" }
            dbutton("general", 2, -318, 300, "Lautstärke der Ansagen: " .. LOUD[w.loud or 1], function(self)
                w.loud = ((w.loud or 1) % 3) + 1
                self:SetText("Lautstärke der Ansagen: " .. LOUD[w.loud])
                if T then T:Speak({ id = "thorns", name = "Probe" }, true) end
            end)
            local voiceB = dbutton("general", 2, -150, 300, "Stimme: " .. (w.voiceName or "automatisch (männlich)"), function(self)
                local list = T and T:Voices() or {}
                if #list == 0 then ns.Print("Keine Systemstimmen gefunden – eigene Aufnahmen gehen trotzdem.") return end
                local idx = 0
                for i, n in ipairs(list) do if n == w.voiceName then idx = i end end
                idx = idx % #list + 1
                w.voiceName = list[idx]
                self:SetText("Stimme: " .. w.voiceName)
            end)
            dbutton("general", 2, -184, 300, "Symbole verschieben & anordnen", function() mod:Hide(); ns.SetUnlocked(true) end)
            dbutton("general", 2, -218, 300, "Probe zeigen (8 Sekunden)", function() if T then T:Test() end end)
            dbutton("general", 2, -252, 300, "Entfernte Standard-Symbole zurückholen", function()
                if T then T:RestoreDefaults() end; refreshList(); showDetail()
            end)

            -- Ansicht „Neu“
            local n1 = dtext("new", 0, 0, "GameFontNormalLarge"); n1:SetText("Neues Symbol")
            local n2 = dtext("new", 0, -30); n2:SetText("Zauber- oder Gegenstandsname (Umschalt+Klick auf einen Gegenstand geht auch):")
            n2:SetTextColor(0.78, 0.76, 0.70)
            local eb = add("new", CreateFrame("EditBox", nil, det, "InputBoxTemplate"))
            eb:SetSize(DW - 20, 24)
            eb:SetPoint("TOPLEFT", 8, -66)
            eb:SetAutoFocus(false)
            eb:SetScript("OnEscapePressed", eb.ClearFocus)
            mod.trackerBox = eb
            if not mod.linkHooked and ChatEdit_InsertLink then
                mod.linkHooked = true
                hooksecurefunc("ChatEdit_InsertLink", ns.Timed("Options Hook ChatEdit_InsertLink Z.1480", function(link)
                    if mod.trackerBox and mod.trackerBox:IsVisible() and mod.trackerBox:HasFocus() and type(link) == "string" then
                        local n = link:match("%[(.-)%]")
                        mod.trackerBox:SetText(link:find("item:") and link or (n or link))
                    end
                end))
            end
            local n3 = dtext("new", 0, -104); n3:SetText("Was soll es zeigen?")
            local KINDS = {
                { "buff", "Buff fehlt", "erscheint, wenn der Buff auf dir FEHLT\n|cff888888z. B. Dornen, Mal der Wildnis|r" },
                { "dauer", "Buff aktiv / Proc", "erscheint, solange der Buff auf dir DRAUF ist\n|cff888888z. B. Freizaubern, Rasende Regeneration|r" },
                { "debuff", "DoT am Gegner", "dein Effekt auf dem Ziel mit Restzeit, grau = fehlt\n|cff888888z. B. Krallenhieb, Feenfeuer|r" },
                { "cd", "Zauber bereit", "Abklingzeit: grau mit Zeit, leuchtet wenn wieder bereit\n|cff888888z. B. Anregen, Schmuckstück|r" },
            }
            for i, k in ipairs(KINDS) do
                local yy = -128 - (i - 1) * 44
                dbutton("new", 2, yy, 150, "+ " .. k[2], function()
                    local t = T and T:Add(eb:GetText(), k[1])
                    if t then eb:SetText(""); eb:ClearFocus(); sel = t; refreshList(); showDetail() end
                end)
                local d = dtext("new", 162, yy + 2, "GameFontHighlightSmall"); d:SetText(k[3]); d:SetTextColor(0.85, 0.85, 0.85)
            end

            -- Ansicht „Eintrag“
            local ic = add("item", det:CreateTexture(nil, "ARTWORK"))
            ic:SetSize(44, 44)
            ic:SetPoint("TOPLEFT", 0, 0)
            ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local iname = dtext("item", 54, -2, "GameFontNormalLarge")
            local ikind = dtext("item", 54, -26, "GameFontHighlightSmall"); ikind:SetTextColor(0.56, 0.66, 0.77)
            local function cur() return type(sel) == "table" and sel or {} end
            local iOn = dcheck("item", -58, "Anzeigen", function() return cur().on end, function(v) cur().on = v end)
            dcheck("item", -86, "Ansage (Ton/Stimme)", function() return cur().sound end, function(v) cur().sound = v end)
            dcheck("item", -114, "Leuchten & Blinken", function() return cur().glow end, function(v) cur().glow = v end)
            dcheck("item", -142, "Nur im Kampf zeigen", function() return cur().combatOnly end, function(v) cur().combatOnly = v end)
            local iActive = dcheck("item", -170, "Auch zeigen, wenn der Buff drauf ist", function() return cur().showActive end, function(v) cur().showActive = v end)
            local iStart = dcheck("item", -170, "Ansage beim Auftauchen", function() return cur().soundStart end, function(v) cur().soundStart = v end)
            local iEnd = dcheck("item", -170, "Ansage beim Ablaufen", function() return cur().soundEnd end, function(v) cur().soundEnd = v end)
            iEnd:ClearAllPoints()
            iEnd:SetPoint("TOPLEFT", 200, -170)
            local isize = dtext("item", 4, -210)
            dbutton("item", 150, -205, 30, "-", function() T:SetScale(cur(), (cur().scale or 1) - 0.1); showDetail() end)
            dbutton("item", 184, -205, 30, "+", function() T:SetScale(cur(), (cur().scale or 1) + 0.1); showDetail() end)
            local ivoice = dtext("item", 4, -276, "GameFontHighlightSmall")
            local function voiceInfo(how)
                local t = cur()
                local files = "stimme\\" .. t.id .. ".ogg" .. (t.spellID and (" oder stimme\\" .. t.spellID .. ".ogg") or "")
                if how == "file" then ivoice:SetText("|cff7fff7fEigene Aufnahme|r")
                elseif how == "tts" then ivoice:SetText("|cffffd100Systemstimme|r – keine Aufnahme (" .. files .. ")")
                elseif how == "warn" then ivoice:SetText("|cffffd100Warnton|r – keine Aufnahme hinterlegt (" .. files .. ")")
                else ivoice:SetText("|cffff5555Kein Ton verfügbar|r") end
            end
            dbutton("item", 2, -244, 100, "Testen", function() voiceInfo(T:TestOne(cur())) end)
            dbutton("item", 106, -244, 100, "Anhören", function()
                local how = T:Speak(cur(), true)
                voiceInfo(how)
            end)
            dbutton("item", 210, -244, 100, "Verschieben", function() mod:Hide(); ns.SetUnlocked(true) end)
            local delB = dbutton("item", 2, -300, 308, "Entfernen", function()
                T:Remove(cur()); sel = "general"; refreshList(); showDetail()
            end)

            function showDetail()
                for name, list in pairs(views) do
                    local on = (name == "general" and sel == "general") or (name == "new" and sel == "new")
                        or (name == "item" and type(sel) == "table")
                    for _, o in ipairs(list) do
                        o:SetShown(on)
                        if on and o.refresh then o.refresh() end
                    end
                end
                if type(sel) == "table" then
                    ic:SetTexture(sel.icon)
                    iname:SetText(sel.name or sel.text or sel.id)
                    ikind:SetText((T.KIND_LABEL[sel.kind] or "") .. (sel.custom and "  ·  eigenes Symbol" or "  ·  Standard"))
                    iActive:SetShown(sel.kind == "buff")
                    iStart:SetShown(sel.kind == "dauer")
                    iEnd:SetShown(sel.kind == "dauer")
                    isize:SetText(("Größe: %d %%"):format(math.floor((sel.scale or 1) * 100 + 0.5)))
                    delB:SetText(sel.custom and "Entfernen" or "Aus der Liste nehmen")
                    ivoice:SetText("")
                end
            end

            -- Liste links
            local function row(i)
                local r = rows[i]
                if r then return r end
                r = CreateFrame("Button", nil, content)
                r:SetSize(LIST_W - 30, 26)
                r.bg = r:CreateTexture(nil, "BACKGROUND")
                r.bg:SetAllPoints()
                r.bg:SetColorTexture(1, 0.49, 0.04, 0.25)
                r.ic = r:CreateTexture(nil, "ARTWORK")
                r.ic:SetSize(20, 20)
                r.ic:SetPoint("LEFT", 4, 0)
                r.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                r.tx = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                r.tx:SetPoint("LEFT", r.ic, "RIGHT", 6, 0)
                r.tx:SetPoint("RIGHT", -4, 0)
                r.tx:SetJustifyH("LEFT")
                r.tx:SetWordWrap(false)
                r:SetHighlightTexture(WHITE)
                r:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.08)
                r:SetScript("OnClick", function(self)
                    if self.target then sel = self.target; refreshList(); showDetail() end
                end)
                rows[i] = r
                return r
            end
            function refreshList()
                local items = {
                    { target = "general", text = "|cffffd100Allgemein|r", icon = "Interface\\Icons\\INV_Misc_Gear_01" },
                    { target = "new", text = "|cff7fff7f+ Neues Symbol|r", icon = "Interface\\PaperDollInfoFrame\\Character-Plus" },
                }
                local ORDER = { "buff", "dauer", "debuff", "cd" }
                for _, kind in ipairs(ORDER) do
                    local first = true
                    for _, t in ipairs(T and T:List() or {}) do
                        if t.kind == kind and not t.removed then
                            if first then
                                items[#items + 1] = { head = T.KIND_LABEL[kind] }
                                first = false
                            end
                            local name = t.name or t.text or t.id
                            items[#items + 1] = { target = t, icon = t.icon,
                                text = t.on and name or ("|cff777777" .. name .. "|r"), off = not t.on }
                        end
                    end
                end
                local yy = 0
                for i, it in ipairs(items) do
                    local r = row(i)
                    r:ClearAllPoints()
                    r:SetPoint("TOPLEFT", 0, yy)
                    r.target = it.target
                    if it.head then
                        r.ic:Hide()
                        r.tx:SetText("|cffff7c0a" .. it.head .. "|r")
                        r.bg:Hide()
                        r:EnableMouse(false)
                        r:SetHeight(22)
                        yy = yy - 22
                    else
                        r:EnableMouse(true)
                        r.ic:Show()
                        r.ic:SetTexture(it.icon)
                        r.ic:SetDesaturated(it.off and true or false)
                        r.tx:SetText(it.text)
                        r.bg:SetShown(sel == it.target)
                        r:SetHeight(26)
                        yy = yy - 27
                    end
                    r:Show()
                end
                for i = #items + 1, #rows do rows[i]:Hide() end
                content:SetHeight(-yy + 4)
            end
            p.refreshers[#p.refreshers + 1] = function() if T then T:Refresh() end; refreshList(); showDetail() end
            return top - H - 10
        end,
    },
    {
        key = "keys", title = "Tasten belegen", icon = "Interface\\Icons\\INV_Misc_Key_03",
        short = "Maus auf eine Taste, Taste drücken",
        action = function()
            panel:Hide()
            if ns.KeyBind then ns.KeyBind:SetActive(true) end
        end,
    },
}

---------------------------------------------------------------------------
-- Baum: 7 Bereiche mit neutralen Namen
---------------------------------------------------------------------------
local AREA = {}
for _, a in ipairs(AREAS) do AREA[a.key] = a end
local TREE = {
    { "Allgemein",      { "general" } },
    { "Skin",           { "branch", "root", "center" } },
    { "Layout",         { "layout" } },
    { "Leisten",        { "bars", "forms", "items", "keys" } },
    { "Einheiten",      { "units", "group", "auras" } },
    { "Kampf",          { "combat", "watch" } },
    { "Welt & Komfort", { "map", "chat", "questtracker", "questauto", "loot" } },
}
local CAT_OF = {}
for _, c in ipairs(TREE) do for _, k in ipairs(c[2]) do CAT_OF[k] = c[1] end end
-- alte Schlüssel (Schablonen, andere Module) weiter annehmen
local ALIAS = { quests = "questtracker", anordnung = "layout", ast = "branch", wurzel = "root", mitte = "center" }

---------------------------------------------------------------------------
-- Einfach: 8 Kacheln, je höchstens 5–6 Einstellungen, ohne Fachbegriffe
---------------------------------------------------------------------------
local SIMPLE = {
    { key = "s_skin", full = "branch", title = "Aussehen", icon = "Interface\\Icons\\INV_Chest_Cloth_17",
      short = "Skin, Farbe, Verzierungen",
      build = function(p, y)
          local b = ns.db.branch
          local sb = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
          sb:SetSize(300, 26)
          sb:SetPoint("TOPLEFT", PAGE_X + 4, y)
          local function txt() sb:SetText("Skin und Farbe: " .. skinLabel() .. "  ▾") end
          sb:SetScript("OnClick", function(self) skinMenu(self, txt) end)
          p.refreshers[#p.refreshers + 1] = txt
          y = y - 34
          y = checkbox(p, y, "Verzierungen (Blätter, Lichter, Schnörkel)",
              function() return b.leaves ~= false and b.wisps ~= false and b.tendrils ~= false end,
              function(v)
                  v = v and true or false
                  b.leaves, b.wisps, b.tendrils = v, v, v
                  if ns.Branch and ns.Branch.Refresh then ns.Branch:Refresh() end
              end)
          y = checkbox(p, y, "Holzrahmen um die Fenster", function() return ns.db.woodFrames ~= false end,
              function(v) ns.db.woodFrames = v and true or false; ns.SetWoodShown(ns.db.woodFrames) end)
          return y
      end },
    { key = "s_layout", full = "layout", title = "Größe", icon = "Interface\\Icons\\INV_Misc_Spyglass_03",
      short = "Alles größer oder kleiner, fertige Vorgaben",
      build = function(p, y)
          y = stepper(p, y, "Größe von allem (%)", function() return math.floor((ns.db.uiScale or 1) * 100 + 0.5) end,
              function(n) mod.SetUIScale(n / 100) end, 50, 150, 1, 100)
          y = heading(p, y, "Fertige Vorgaben")
          y = presetRow(p, y)
          y = button(p, y, "Layout bearbeiten", function() panel:Hide(); ns.SetUnlocked(true) end,
              "Alles mit der Maus verschieben, Mausrad = Größe.")
          return y
      end },
    { key = "s_bars", full = "bars", title = "Leisten", icon = "Interface\\Icons\\Ability_Druid_Ravage",
      short = "Tasten: Anzahl, Größe, Kürzel",
      build = function(p, y)
          local adb, bars = ns.db.actionBars, ns.ActionBars
          y = stepper(p, y, "Tasten auf der Hauptleiste", function() return adb.counts.bar1 end, function(n)
              if adb.enabled and bars then bars:SetCount("bar1", n) else adb.counts.bar1 = n end
          end, 1, 12, 1, "actionBars.counts.bar1")
          y = sizeRow(p, y, "Aktionsleisten", "Größe der Tasten (%)")
          y = checkbox(p, y, "Tastenkürzel auf den Tasten zeigen" .. RELOAD,
              function() return adb.hotkeys ~= false end, function(v) adb.hotkeys = v and true or false end)
          y = checkbox(p, y, "Zauber rot, wenn das Ziel außer Reichweite ist",
              function() return adb.rangeTint ~= false end, function(v)
                  adb.rangeTint = v and true or false
                  if bars and adb.enabled then bars.RefreshRange() end
              end)
          y = button(p, y, "Tasten belegen", function() panel:Hide(); if ns.KeyBind then ns.KeyBind:SetActive(true) end end,
              "Maus auf eine Taste, dann die gewünschte Taste drücken.")
          return y
      end },
    { key = "s_units", full = "units", title = "Spieler & Ziel", icon = "Interface\\Icons\\Ability_Hunter_SniperShot",
      short = "Größe, Schrift, Bild",
      build = function(p, y)
          local u = ns.db.unitFrames
          y = sizeRow(p, y, "Spieler", "Größe Spieler (%)")
          y = sizeRow(p, y, "Ziel", "Größe Ziel (%)")
          y = stepper(p, y, "Schriftgröße", function() return u.look.fontSize end,
              function(n) u.look.fontSize = n; if ns.UnitFrames then ns.UnitFrames:ApplyLook() end end, 9, 18, 1, "unitFrames.look.fontSize")
          y = checkbox(p, y, "Bild beim Spieler" .. RELOAD,
              function() return u.player.portrait end, function(v) u.player.portrait = v and true or false end)
          y = checkbox(p, y, "Bild beim Ziel" .. RELOAD,
              function() return u.target.portrait end, function(v) u.target.portrait = v and true or false end)
          return y
      end },
    { key = "s_group", full = "group", title = "Gruppe", icon = "Interface\\Icons\\Spell_Nature_Rejuvenation",
      short = "An/aus, Größe, Test",
      build = function(p, y)
          local g, G = ns.db.groupFrames, ns.GroupFrames
          y = checkbox(p, y, "Mondhain-Gruppenfenster" .. RELOAD,
              function() return g.enabled end, function(v) g.enabled = v and true or false end)
          y = sizeRow(p, y, "Gruppe", "Größe (%)")
          if G then
              local tb = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
              tb:SetSize(260, 26)
              tb:SetPoint("TOPLEFT", PAGE_X + 4, y)
              local function txt() tb:SetText(G:IsTest("party") and "Test aus" or "Test: Gruppe zeigen") end
              tb:SetScript("OnClick", function()
                  if InCombatLockdown() then return end
                  G:SetTest("party", not G:IsTest("party"))
                  txt()
              end)
              p.refreshers[#p.refreshers + 1] = txt
              y = y - 34
          end
          return y
      end },
    { key = "s_world", full = "map", title = "Karte & Chat", icon = "Interface\\Icons\\INV_Misc_Map_01",
      short = "Kartengröße, Chatgröße",
      build = function(p, y)
          local cdb = ns.db.chat
          y = stepper(p, y, "Größe der Karte", function() return ns.db.minimapFrame.size end, function(n)
              if ns.Minimap then ns.Minimap:SetSize(n) else ns.db.minimapFrame.size = n end
          end, 120, 320, 1, "minimapFrame.size")
          y = stepper(p, y, "Breite des Chats", function() return cdb.width end,
              function(n) if ns.Chat then ns.Chat:SetSize(n, nil) else cdb.width = n end end, 200, 800, 1, "chat.width")
          y = stepper(p, y, "Höhe des Chats", function() return cdb.height end,
              function(n) if ns.Chat then ns.Chat:SetSize(nil, n) else cdb.height = n end end, 80, 500, 1, "chat.height")
          return y
      end },
    { key = "s_comfort", full = "loot", title = "Komfort", icon = "Interface\\Icons\\INV_Misc_Bag_10_Green",
      short = "Plündern, Quests, Händler",
      build = function(p, y)
          local L, qh = ns.db.loot, ns.db.questHelp
          y = checkbox(p, y, "Automatisch plündern", function() return L.autoLoot end,
              function(v) if ns.Loot then ns.Loot:SetAutoLoot(v) else L.autoLoot = v and true or false end end)
          y = checkbox(p, y, "Quests automatisch annehmen",
              function() return qh.autoAccept ~= false end, function(v) qh.autoAccept = v and true or false end)
          y = checkbox(p, y, "Quests automatisch abgeben",
              function() return qh.autoTurnIn ~= false end, function(v) qh.autoTurnIn = v and true or false end)
          y = checkbox(p, y, "Händlerliste mit Suche" .. RELOAD,
              function() return ns.db.merchant.enabled end, function(v) ns.db.merchant.enabled = v and true or false end)
          return y
      end },
    { key = "s_arrange", full = "layout", title = "Anordnung", icon = "Interface\\Icons\\INV_Misc_Wrench_01",
      short = "Verschieben, Grundaufstellung",
      build = function(p, y)
          y = button(p, y, "Layout bearbeiten", function() panel:Hide(); ns.SetUnlocked(true) end,
              "Ziehen: verschieben · Mausrad: Größe · Anklicken: genaue Werte.")
          y = button(p, y, "Grundaufstellung (lädt neu)", function()
              if InCombatLockdown() then ns.Print("Im Kampf nicht möglich.") return end
              ns.ApplyDefaultLayout()
              ReloadUI()
          end, "Alles zurück an den Mondhain-Platz.")
          return y
      end },
}

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local tree, treeRows, modeBtns, rbar, results, searchBox, verText
local function mode() return (ns.db and ns.db.optionsMode) or "einfach" end

local function placeScroll(l, r)
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", l, -52)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", r, 46)
end

local function showFrame(p)
    if current and current ~= p then current:Hide() end
    current = p
    p:SetHeight(math.max(p.height or 10, 10))
    scroll:SetScrollChild(p)
    p:Show()
    for _, r in ipairs(p.refreshers or {}) do r() end
    applyMaster(p)
    scroll:SetVerticalScroll(0)
end

local function buildPage(area)
    local p = pages[area.key]
    if p then return p end
    p = newPage()
    building = area.key
    local ok, y = pcall(area.build, p)
    building = nil
    if not ok then
        ns.Print("Optionen „" .. area.title .. "“: " .. tostring(y))
        y = -120
    end
    p.height = -y + 24
    pages[area.key] = p
    return p
end

local function buildAll()
    for _, a in ipairs(AREAS) do if a.build then buildPage(a) end end
end

local function updateTree(sel)
    if not treeRows then return end
    local y = 0
    for _, r in ipairs(treeRows) do
        local open = not (ns.db.optionsTree and ns.db.optionsTree[r.cat] == false)
        if r.isCat then
            r:SetShown(true)
            r:ClearAllPoints(); r:SetPoint("TOPLEFT", tree, "TOPLEFT", 0, y)
            r.arrow:SetText(open and "–" or "+")
            y = y - 24
        else
            r:SetShown(open)
            if open then
                r:ClearAllPoints(); r:SetPoint("TOPLEFT", tree, "TOPLEFT", 12, y)
                y = y - 21
            end
            r.bg:SetShown(r.key == sel)
            r.label:SetTextColor(r.key == sel and 1 or 0.85, r.key == sel and 0.82 or 0.82, r.key == sel and 0.3 or 0.72)
        end
    end
end

local function setModeButtons()
    for k, b in pairs(modeBtns) do
        local on = mode() == k
        b:SetBackdropColor(on and 0.32 or 0.08, on and 0.17 or 0.07, on and 0.04 or 0.06, 0.95)
        b.text:SetTextColor(on and 1 or 0.7, on and 0.82 or 0.68, on and 0.3 or 0.62)
    end
end

function mod:ShowHome()
    ns.db.optionsMode = "einfach"
    setModeButtons()
    tree:Hide()
    placeScroll(12, -36)
    showFrame(home)
end

local function showSimple(s)
    local p = pages[s.key]
    if not p then
        p = newPage()
        p.simple = true
        p:SetWidth(660)
        local back = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
        back:SetSize(90, 24)
        back:SetPoint("TOPRIGHT", -12, -14)
        back:SetText("< Zurück")
        back:SetScript("OnClick", function() mod:ShowHome() end)
        local y = pageHeader(p, s.icon, s.title, s.short)
        y = s.build(p, y)
        y = y - 10
        local more = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
        more:SetSize(200, 26)
        more:SetPoint("TOPLEFT", PAGE_X + 4, y)
        more:SetText("Alle Optionen  →")
        more:SetScript("OnClick", function() mod:ShowArea(s.full) end)
        p.height = -y + 50
        pages[s.key] = p
    end
    placeScroll(120, -120)
    showFrame(p)
end

-- Bereich in der erweiterten Ansicht zeigen; y: Zeile kurz hervorheben
function mod:ShowArea(key, y)
    key = ALIAS[key] or key
    local area = AREA[key] or AREA.general
    if area.action then area.action() return end
    ns.db.optionsMode = "erweitert"
    ns.db.optionsLast = area.key
    setModeButtons()
    tree:Show()
    placeScroll(TREE_W + 24, -36)
    local cat = CAT_OF[area.key]
    if cat and ns.db.optionsTree then ns.db.optionsTree[cat] = nil end
    local p = buildPage(area)
    showFrame(p)
    updateTree(area.key)
    if y then
        if not p.hl then
            p.hl = p:CreateTexture(nil, "BACKGROUND")
            p.hl:SetTexture(WHITE)
            p.hl:SetVertexColor(1, 0.49, 0.04, 0.28)
        end
        p.hl:ClearAllPoints()
        p.hl:SetPoint("TOPLEFT", PAGE_X - 8, y + 4)
        p.hl:SetSize(COL_W + 16, 30)
        p.hl:Show()
        local token = {}
        p.hlToken = token
        C_Timer.After(0, function()
            local range = scroll:GetVerticalScrollRange() or 0
            scroll:SetVerticalScroll(math.max(0, math.min(-y - 120, range)))
        end)
        C_Timer.After(1.8, function() if p.hlToken == token then p.hl:Hide() end end)
    end
end

-- Seite neu bauen (z. B. nach dem Laden eines Skins)
function mod:RebuildPage(key)
    key = ALIAS[key] or key
    local p = pages[key]
    if p then
        p:Hide()
        pages[key] = nil
        for i = #index, 1, -1 do if index[i].area == key then table.remove(index, i) end end
    end
    if panel and panel:IsShown() and mode() == "erweitert" then self:ShowArea(key) end
end

function mod:Hide() if panel then panel:Hide() end end

-- Reload-Balken
function updateReloadBar()
    if not rbar then return end
    local n = 0
    for _ in pairs(reloadNeed) do n = n + 1 end
    rbar:SetShown(n > 0)
    rbar.text:SetText(n == 1 and "1 Änderung braucht Neuladen" or (n .. " Änderungen brauchen Neuladen"))
end

-- Suche
local function runSearch(q)
    q = (q or ""):lower()
    if #q < 2 then results:Hide() return end
    buildAll()
    local hits = {}
    for _, a in ipairs(AREAS) do
        if a.title:lower():find(q, 1, true) then
            hits[#hits + 1] = { text = (CAT_OF[a.key] or "") .. " › " .. a.title, area = a.key }
        end
    end
    for _, e in ipairs(index) do
        if #hits >= 14 then break end
        if e.label:lower():find(q, 1, true) then
            local a = AREA[e.area]
            hits[#hits + 1] = { text = (CAT_OF[e.area] or "") .. " › " .. (a and a.title or "") .. " › " .. e.label,
                area = e.area, y = e.y }
        end
    end
    for i, b in ipairs(results.rows) do
        local h = hits[i]
        b.hit = h
        if h then b.text:SetText(h.text); b:Show() else b:Hide() end
    end
    results.empty:SetShown(#hits == 0)
    results:SetHeight(math.max(1, math.min(#hits, #results.rows)) * 22 + 10)
    results:Show()
end

local function buildHome()
    home = newPage()
    home:SetWidth(WIN_W - 48)
    local TW, TH, GAP, COLS = 196, 128, 14, 4
    local x0 = math.floor((WIN_W - 48 - (COLS * TW + (COLS - 1) * GAP)) / 2)
    local s = home:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    s:SetPoint("TOP", 0, -10)
    s:SetText("Wohin willst du?  |cff888888Mehr Einstellungen: „Erweitert“ oben rechts.|r")
    s:SetTextColor(0.78, 0.76, 0.70)
    for i, a in ipairs(SIMPLE) do
        local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
        local t = CreateFrame("Button", nil, home, "BackdropTemplate")
        t:SetSize(TW, TH)
        t:SetPoint("TOPLEFT", x0 + col * (TW + GAP), -40 - row * (TH + GAP))
        t:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        t:SetBackdropColor(0.09, 0.08, 0.06, 0.9)
        t:SetBackdropBorderColor(unpack(ns.colors.border))
        local ic = t:CreateTexture(nil, "ARTWORK")
        ic:SetSize(48, 48)
        ic:SetPoint("TOP", 0, -14)
        ic:SetTexture(a.icon)
        ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local ti = t:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        ti:SetPoint("TOP", ic, "BOTTOM", 0, -8)
        ti:SetText(a.title)
        ti:SetTextColor(unpack(ORANGE))
        local d = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        d:SetPoint("TOP", ti, "BOTTOM", 0, -4)
        d:SetWidth(TW - 16)
        d:SetText(a.short)
        d:SetTextColor(0.7, 0.68, 0.62)
        t:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(1, 0.49, 0.04, 1)
            self:SetBackdropColor(0.16, 0.11, 0.06, 0.95)
        end)
        t:SetScript("OnLeave", function(self)
            self:SetBackdropBorderColor(unpack(ns.colors.border))
            self:SetBackdropColor(0.09, 0.08, 0.06, 0.9)
        end)
        t:SetScript("OnClick", function() showSimple(a) end)
    end
    local bottom = 40 + 2 * (TH + GAP)
    local move = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    move:SetSize(280, 34)
    move:SetPoint("TOP", home, "TOP", 0, -bottom - 8)
    move:SetText(ns.IconText(18) .. "  Layout bearbeiten")
    move:SetScript("OnClick", function() panel:Hide(); ns.SetUnlocked(true) end)
    tooltip(move, "Layout bearbeiten", "Ziehen: verschieben · Mausrad: Größe (Umschalt: 5 %) · Anklicken: genaue Werte · Rechtsklick: Einstellungen")
    home.height = bottom + 60
end

local function buildTree()
    tree = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    tree:SetPoint("TOPLEFT", 12, -52)
    tree:SetPoint("BOTTOMLEFT", 12, 46)
    tree:SetWidth(TREE_W)
    tree:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    tree:SetBackdropColor(0, 0, 0, 0.3)
    tree:SetBackdropBorderColor(1, 0.49, 0.04, 0.25)
    ns.db.optionsTree = ns.db.optionsTree or {}
    treeRows = {}
    for _, c in ipairs(TREE) do
        local h = CreateFrame("Button", nil, tree)
        h:SetSize(TREE_W - 8, 22)
        h.isCat, h.cat = true, c[1]
        h.arrow = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        h.arrow:SetPoint("LEFT", 6, 0)
        h.arrow:SetWidth(12)
        h.label = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        h.label:SetPoint("LEFT", 22, 0)
        h.label:SetText(c[1])
        h.label:SetTextColor(unpack(ORANGE))
        h:SetHighlightTexture(WHITE)
        h:GetHighlightTexture():SetVertexColor(1, 0.49, 0.04, 0.10)
        h:SetScript("OnClick", function(self)
            local t = ns.db.optionsTree
            -- („x and nil or false“ ergibt in Lua immer false – Ben 08.12.: ließ sich nicht mehr aufklappen)
            if t[self.cat] == false then t[self.cat] = nil else t[self.cat] = false end
            updateTree(ns.db.optionsLast)
        end)
        treeRows[#treeRows + 1] = h
        for _, k in ipairs(c[2]) do
            local a = AREA[k]
            if a then
                local r = CreateFrame("Button", nil, tree)
                r:SetSize(TREE_W - 20, 20)
                r.key, r.cat = k, c[1]
                r.bg = r:CreateTexture(nil, "BACKGROUND")
                r.bg:SetAllPoints()
                r.bg:SetColorTexture(1, 0.49, 0.04, 0.22)
                r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                r.label:SetPoint("LEFT", 8, 0)
                r.label:SetText(a.title)
                r:SetHighlightTexture(WHITE)
                r:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.07)
                r:SetScript("OnClick", function(self) mod:ShowArea(self.key) end)
                treeRows[#treeRows + 1] = r
            end
        end
    end
end

local function build()
    panel = CreateFrame("Frame", "MondhainOptions", UIParent, "BackdropTemplate")
    panel:SetFrameStrata("FULLSCREEN_DIALOG") -- über den Verschiebe-Schablonen
    panel:SetToplevel(true)
    panel:SetPoint("CENTER")
    panel:SetSize(WIN_W, WIN_H)
    panel:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2 })
    panel:SetBackdropColor(0.04, 0.05, 0.05, 0.96)
    panel:SetBackdropBorderColor(0, 0, 0, 0)
    ns.WoodFrame(panel, 30)
    panel:EnableMouse(true)
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    -- passt auf jeden Bildschirm (16:9 wie Breitbild)
    panel:HookScript("OnShow", ns.Timed("Options Hook OnShow Z.2112", function(self)
        self:Raise()
        local h = UIParent:GetHeight() or WIN_H
        self:SetScale(math.min(1, (h - 40) / WIN_H))
        if verText then verText:SetText(ns.VersionText and ns.VersionText() or "") end
    end))
    panel:HookScript("OnHide", function() if results then results:Hide() end end)
    tinsert(UISpecialFrames, "MondhainOptions")

    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    close:SetFrameLevel(panel:GetFrameLevel() + 20)

    -- Kopf: Name, Suche, Version, Einfach | Erweitert
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 20, -18)
    title:SetText("Mondhain")
    title:SetTextColor(unpack(ORANGE))

    searchBox = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    searchBox:SetSize(TREE_W + 60, 22)
    searchBox:SetPoint("TOPLEFT", 130, -16)
    searchBox:SetAutoFocus(false)
    local hint = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", 4, 0)
    hint:SetText("Einstellung suchen …")
    searchBox:SetScript("OnTextChanged", function(self)
        local t = self:GetText() or ""
        hint:SetShown(t == "")
        runSearch(t)
    end)
    searchBox:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    searchBox:SetScript("OnEnterPressed", function(self)
        local b = results.rows[1]
        if results:IsShown() and b and b.hit then b:Click() end
        self:ClearFocus()
    end)

    verText = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    verText:SetPoint("TOPRIGHT", -214, -22)
    verText:SetJustifyH("RIGHT")

    modeBtns = {}
    local function modeButton(key, label, x)
        local b = CreateFrame("Button", nil, panel, "BackdropTemplate")
        b:SetSize(86, 24)
        b:SetPoint("TOPRIGHT", x, -14)
        b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        b:SetBackdropBorderColor(1, 0.49, 0.04, 0.5)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        b.text:SetPoint("CENTER")
        b.text:SetText(label)
        b:SetScript("OnClick", function()
            if key == "einfach" then mod:ShowHome() else mod:ShowArea(ns.db.optionsLast or "general") end
        end)
        modeBtns[key] = b
    end
    modeButton("einfach", "Einfach", -124)
    modeButton("erweitert", "Erweitert", -36)

    buildTree()

    scroll = CreateFrame("ScrollFrame", "MondhainOptionsScroll", panel, "UIPanelScrollFrameTemplate")
    placeScroll(TREE_W + 24, -36)

    -- Balken: Änderungen, die ein Neuladen brauchen
    rbar = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    rbar:SetPoint("BOTTOMLEFT", 12, 10)
    rbar:SetPoint("BOTTOMRIGHT", -12, 10)
    rbar:SetHeight(30)
    rbar:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    rbar:SetBackdropColor(0.35, 0.14, 0.02, 0.85)
    rbar:SetBackdropBorderColor(1, 0.49, 0.04, 0.8)
    rbar.text = rbar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    rbar.text:SetPoint("LEFT", 12, 0)
    local rl = CreateFrame("Button", nil, rbar, "UIPanelButtonTemplate")
    rl:SetSize(160, 22)
    rl:SetPoint("RIGHT", -6, 0)
    rl:SetText("Jetzt neu laden")
    rl:SetScript("OnClick", function()
        if InCombatLockdown() then ns.Print("Im Kampf nicht möglich.") return end
        ReloadUI()
    end)
    rbar:Hide()
    updateReloadBar()

    -- Suchergebnisse
    results = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    results:SetPoint("TOPLEFT", searchBox, "BOTTOMLEFT", -6, -2)
    results:SetWidth(560)
    results:SetFrameLevel(panel:GetFrameLevel() + 40)
    results:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    results:SetBackdropColor(0.05, 0.045, 0.04, 0.98)
    results:SetBackdropBorderColor(1, 0.49, 0.04, 0.7)
    results.rows = {}
    for i = 1, 14 do
        local b = CreateFrame("Button", nil, results)
        b:SetSize(548, 22)
        b:SetPoint("TOPLEFT", 6, -5 - (i - 1) * 22)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        b.text:SetPoint("LEFT", 4, 0)
        b.text:SetWidth(540)
        b.text:SetJustifyH("LEFT")
        b.text:SetWordWrap(false)
        b:SetHighlightTexture(WHITE)
        b:GetHighlightTexture():SetVertexColor(1, 0.49, 0.04, 0.2)
        b:SetScript("OnClick", function(self)
            local h = self.hit
            results:Hide()
            searchBox:ClearFocus()
            if h then mod:ShowArea(h.area, h.y) end
        end)
        results.rows[i] = b
    end
    results.empty = results:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    results.empty:SetPoint("TOPLEFT", 10, -8)
    results.empty:SetText("Nichts gefunden.")
    results:Hide()

    buildHome()
    panel:Hide()
end

-- Optionen direkt auf einer Seite öffnen, z. B. ns.OpenOptions("chat")
function ns.OpenOptions(key)
    if not panel then build() end
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    panel:Show()
    if key and (AREA[ALIAS[key] or key]) then mod:ShowArea(key) return end
    if mode() == "erweitert" then mod:ShowArea(ns.db.optionsLast or "general") else mod:ShowHome() end
end

-- Ben 14.12.: Rechtsklick auf eine Schablone → genau diese Seite, und die
-- passende Zeile (term) kurz hervorgehoben
function ns.OpenOptionsAt(key, term)
    if not panel then build() end
    key = ALIAS[key] or key
    if not AREA[key] then return ns.OpenOptions() end
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    panel:Show()
    mod:ShowArea(key)
    if not term then return end
    term = term:lower()
    for _, e in ipairs(index) do
        if e.area == key and e.y and e.label:lower():find(term, 1, true) then
            mod:ShowArea(key, e.y)
            return
        end
    end
end

function ns.OptionsAreaTitle(key)
    local a = AREA[ALIAS[key] or key]
    return a and a.title
end

function ns.ToggleOptions()
    if panel and panel:IsShown() then panel:Hide() return end
    ns.OpenOptions()
end

---------------------------------------------------------------------------
-- Bearbeitungsmodus: angeklickte Schablone → kleine Leiste mit Größenregler
-- (1 %) und genauer Position (X/Y)
---------------------------------------------------------------------------
local mbar, mcur
function ns.ShowMoverBar(m)
    if not m or not (ns.db and ns.db.locked == false) then
        if mbar then mbar:Hide() end
        mcur = nil
        return
    end
    mcur = m
    if not mbar then
        mbar = CreateFrame("Frame", "MondhainMoverBar", UIParent, "BackdropTemplate")
        mbar:SetSize(640, 92)
        mbar:SetPoint("TOP", 0, -192)
        mbar:SetFrameStrata("FULLSCREEN_DIALOG")
        mbar:EnableMouse(true)
        mbar.refreshers, mbar.items = {}, {}
        if ns.SkinPanel then ns.SkinPanel(mbar, 0) end
        mbar.title = mbar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        mbar.title:SetPoint("TOPLEFT", PAGE_X, -10)
        mbar.title:SetTextColor(unpack(ORANGE))
        stepper(mbar, -30, "Größe (%)",
            function() return mcur and math.floor((mcur.db.scale or 1) * 100 + 0.5) or 100 end,
            function(n) if mcur and mcur.setScale then mcur.setScale(n / 100) end end, 40, 250, 1, 100)
        local function pos()
            local f = mcur and mcur.frame
            local l, b = f and f:GetLeft(), f and f:GetBottom()
            if not (l and b) then return 0, 0 end
            local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
            return math.floor(l * k + 0.5), math.floor(b * k + 0.5)
        end
        local boxes = {}
        local function box(lbl, x)
            local t = mbar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            t:SetPoint("TOPLEFT", PAGE_X + 6 + x, -64)
            t:SetText(lbl)
            local e = CreateFrame("EditBox", nil, mbar, "InputBoxTemplate")
            e:SetSize(60, 20)
            e:SetPoint("LEFT", t, "RIGHT", 10, 0)
            e:SetAutoFocus(false)
            e:SetScript("OnEscapePressed", e.ClearFocus)
            boxes[#boxes + 1] = e
            return e
        end
        local bx, by = box("X", 0), box("Y", 110)
        local function setPos()
            local x, y = tonumber(bx:GetText()), tonumber(by:GetText())
            bx:ClearFocus(); by:ClearFocus()
            if not (x and y and mcur and mcur.nudge) then return end
            local cx, cy = pos()
            mcur.nudge(x - cx, y - cy)
        end
        bx:SetScript("OnEnterPressed", setPos)
        by:SetScript("OnEnterPressed", setPos)
        local go = CreateFrame("Button", nil, mbar, "UIPanelButtonTemplate")
        go:SetSize(90, 22)
        go:SetPoint("TOPLEFT", PAGE_X + 236, -62)
        go:SetText("Setzen")
        go:SetScript("OnClick", setPos)
        mbar.refreshers[#mbar.refreshers + 1] = function()
            local x, y = pos()
            bx:SetText(tostring(x)); by:SetText(tostring(y))
        end
        local hint = mbar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        hint:SetPoint("TOPRIGHT", -14, -12)
        hint:SetText("Pfeiltasten: 1 px (Umschalt 10) · Mausrad: 1 % (Umschalt 5 %)")
    end
    mbar.title:SetText(m.label or "")
    for _, r in ipairs(mbar.refreshers) do r() end
    mbar:Show()
end

function mod:OnEnable()
    if C_Timer and C_Timer.After then C_Timer.After(0.5, applyUIScale) else applyUIScale() end
end

-- für Tests außerhalb des Spiels
mod._test = { runSearch = runSearch, showSimple = showSimple, SIMPLE = SIMPLE, index = index, pages = pages }
