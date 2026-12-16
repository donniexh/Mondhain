-- Mondhain – Buff-Knopf (Ben 04.12.: eigenständig in Mondhain, nicht mehr an die Multibox gekoppelt)
--
-- Ein einzelner Knopf (wie PallyPower), frei verschiebbar im Mondhain-Bearbeitungsmodus.
-- Linksklick = nächsten fälligen Buff wirken: wer seinen festgelegten Buff nicht (mehr) hat
-- oder unter 30 s, fehlend zuerst, sonst der kürzeste Rest. Rechtsklick = wer bekommt was.
-- Eigene Taste/Maustaste möglich. An/aus nur im Mondhain-Menü (Stärkungen) – der Knopf darf
-- nie von selbst oder aus Versehen verschwinden.
-- Einstellungen je Charakter (ns.db.buffButton). Beim ersten Start werden die alten
-- Einstellungen aus der Multibox übernommen. Die Multibox-Taste 4 holt sich ihr Ziel hier.

local _, ns = ...
local mod = ns.NewModule("BuffButton")
ns.BuffButton = mod

local ICON_DONE = "Interface\\RaidFrame\\ReadyCheck-Ready"
local REBUFF = 30                -- Sekunden Rest, ab dann gilt der Buff als „fällig“
local PARTY = { "player", "party1", "party2", "party3", "party4" }
-- Ben 13.12.: bis 10 Spieler. Größe 10 (Standard) = im Schlachtzug Gruppe 1 und 2,
-- Größe 5 = nur die eigene Gruppe. In einer normalen Gruppe ist beides gleich.
local function groupSize(db) return (db and db.size == 5) and 5 or 10 end
local function currentUnits(db)
    if not (IsInRaid and IsInRaid()) or groupSize(db) == 5 then return PARTY end
    local out, me = {}, nil
    for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
        local u = "raid" .. i
        local ok, _, _, sub = pcall(GetRaidRosterInfo, i)
        if ok and type(sub) == "number" and sub <= 2 then
            if UnitIsUnit(u, "player") then me = u else out[#out + 1] = u end
        end
    end
    table.insert(out, 1, me or "player")
    while #out > 10 do table.remove(out) end
    return out
end
-- Auswahl im Fenster: nur, was der Char kennt
local BUFF_CANDIDATES = {
    "Segen der Macht", "Segen der Weisheit", "Segen der Könige", "Segen des Refugiums",
    "Segen des Lichts", "Segen der Rettung",
    "Mal der Wildnis", "Gabe der Wildnis", "Dornen",
    "Machtwort: Seelenstärke", "Gebet der Seelenstärke", "Göttlicher Willen", "Schattenschutz",
    "Arkane Intelligenz", "Arkane Brillanz", "Magie dämpfen", "Magie verstärken",
}
-- Gruppen-Version zählt auch für den Einzelbuff und umgekehrt (Ben 02.12.)
local SAME = {
    ["Mal der Wildnis"] = "Gabe der Wildnis", ["Gabe der Wildnis"] = "Mal der Wildnis",
    ["Machtwort: Seelenstärke"] = "Gebet der Seelenstärke", ["Gebet der Seelenstärke"] = "Machtwort: Seelenstärke",
    ["Arkane Intelligenz"] = "Arkane Brillanz", ["Arkane Brillanz"] = "Arkane Intelligenz",
}

local db, btn, holder, panel, lastKey
local function isSecret(v) return issecretvalue and issecretvalue(v) end

local function spellIcon(name)
    if not name then return nil end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, t = pcall(C_Spell.GetSpellTexture, name)
        if ok and t then return t end
    end
    if GetSpellTexture then
        local ok, t = pcall(GetSpellTexture, name)
        if ok and t then return t end
    end
    return nil
end

---------------------------------------------------------------------------
-- Wer braucht was?
---------------------------------------------------------------------------
local function auraLeft(unit, spell)
    for _, n in ipairs({ spell, "Großer " .. spell, SAME[spell] or spell }) do
        local exp
        if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
            local ok, a = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, n, "HELPFUL")
            if ok and type(a) == "table" then
                exp = a.expirationTime
                if type(exp) ~= "number" or isSecret(exp) then return 9999 end   -- geschützt/unbekannt: als da werten
            end
        elseif AuraUtil and AuraUtil.FindAuraByName then
            local ok, name, _, _, _, _, e = pcall(AuraUtil.FindAuraByName, n, unit, "HELPFUL")
            if ok and name then exp = (type(e) == "number" and not isSecret(e)) and e or 0 end
        end
        if exp then
            if exp == 0 then return 9999 end
            return exp - GetTime()
        end
    end
    return nil
end

-- außer Reichweite → nicht umspringen (sonst bufft man sich selbst). Im Zweifel „nicht in Reichweite“.
local function inRange(spell, unit)
    if unit == "player" or UnitIsUnit(unit, "player") then return true end
    if UnitIsVisible and not UnitIsVisible(unit) then return false end
    local f = (C_Spell and C_Spell.IsSpellInRange) or IsSpellInRange
    if f then
        local ok, r = pcall(f, spell, unit)
        -- erst auf „geheim“ prüfen, dann testen (Forever: geheimer Wert im Test wirft)
        if ok and not isSecret(r) and r ~= nil then return r == true or r == 1 end
    end
    if UnitInRange then
        local ok, r, checked = pcall(UnitInRange, unit)
        if ok and not (isSecret(r) or isSecret(checked)) and checked then return r and true or false end
    end
    if CheckInteractDistance and not InCombatLockdown() then
        local ok, near = pcall(CheckInteractDistance, unit, 4)   -- ~28 m
        if ok and not isSecret(near) and near ~= nil then return near and true or false end
    end
    return false
end

-- db.default gilt für alle; je Char: nil = wie Gruppe, "none" = keiner
local function buffFor(name)
    local v = db.buffs[name]
    if v == "none" then return nil end
    return v or db.default
end
local function buffFor2(name)
    local v = db.buffs2[name]
    if v == "none" then return nil end
    return v or db.default2
end
local function buffsFor(name)
    local a, b = buffFor(name), buffFor2(name)
    if a and b and a ~= b then return { a, b } end
    return { a or b }
end

local function unitName(u)
    local n = UnitName(u)
    if not n or isSecret(n) then return "" end
    return n
end

local recent = {}   -- gerade gebufft → 3 s überspringen (Aura kommt verzögert)
local lastTarget

local function buffTarget()
    if not db then return nil end
    local best, bestLeft
    for _, u in ipairs(currentUnits(db)) do
        if UnitExists(u) and UnitIsConnected(u) and not UnitIsDeadOrGhost(u) then
            local nm = unitName(u)
            for _, spell in ipairs(buffsFor(nm)) do
                local rk = spell and (nm .. "|" .. spell)
                if rk and recent[rk] and GetTime() - recent[rk] < 3 then spell = nil end
                if spell and inRange(spell, u) then
                    local left = auraLeft(u, spell) or -1
                    if left < REBUFF and (not bestLeft or left < bestLeft) then
                        best, bestLeft = { unit = u, spell = spell, name = nm }, left
                    end
                end
            end
        end
    end
    return best
end

local function nextMacro()
    local t = buffTarget()
    lastTarget = t
    if t then return ("/cast [@%s] %s"):format(t.unit, t.spell), t end
    return "", nil
end

local function dueCount()
    local n = 0
    for _, u in ipairs(currentUnits(db)) do
        if UnitExists(u) and UnitIsConnected(u) and not UnitIsDeadOrGhost(u) then
            for _, spell in ipairs(buffsFor(unitName(u))) do
                if spell and (auraLeft(u, spell) or -1) < REBUFF and inRange(spell, u) then n = n + 1 end
            end
        end
    end
    return n
end

---------------------------------------------------------------------------
-- Knopf aktuell halten
---------------------------------------------------------------------------
local function update(force)
    if not btn or InCombatLockdown() then return end
    if ns.Restricted() then lastKey = nil return end   -- Boss-Pull: Auren gesperrt, Stand halten (Ben 05.12.)
    local show = db.show ~= false
    btn:SetShown(show)
    holder:SetShown(show)
    local m, t = nextMacro()
    local n = dueCount()
    local key = m .. "|" .. n
    if key == lastKey and not force then return end
    lastKey = key
    btn:SetAttribute("macrotext", m)
    btn.icon:SetTexture(t and spellIcon(t.spell) or ICON_DONE)
    btn.icon:SetDesaturated(false)
    if btn.icon.SetTexCoord then
        if t then btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) else btn.icon:SetTexCoord(0, 1, 0, 1) end
    end
    if type(btn.Count) == "table" then btn.Count:SetText(n > 0 and n or "") end
    btn.target = t
end

-- Taste oder Maustaste (z. B. Maustaste 4)
local bindOwner, bindPending
local function applyKey()
    if InCombatLockdown() then bindPending = true return end
    bindPending = nil
    bindOwner = bindOwner or CreateFrame("Frame")
    ClearOverrideBindings(bindOwner)
    local key = db.key
    if key and key ~= "" and btn then
        SetOverrideBindingClick(bindOwner, true, key, "MondhainSegenKnopf", "LeftButton")
    end
end
local KEYNAME = { BUTTON3 = "Mitte", BUTTON4 = "Maus 4", BUTTON5 = "Maus 5", MOUSEWHEELUP = "Rad hoch", MOUSEWHEELDOWN = "Rad runter" }
local function keyLabel(k)
    if not k or k == "" then return "keine" end
    local mods, base = k:match("^(.-)([^%-]+)$")
    mods = (mods or ""):gsub("CTRL%-", "Strg+"):gsub("ALT%-", "Alt+"):gsub("SHIFT%-", "Umschalt+")
    return mods .. (KEYNAME[base] or (base:match("^BUTTON(%d+)$") and ("Maus " .. base:match("%d+"))) or base)
end
local function withMods(k)
    local m = ""
    if IsAltKeyDown() then m = m .. "ALT-" end
    if IsControlKeyDown() then m = m .. "CTRL-" end
    if IsShiftKeyDown() then m = m .. "SHIFT-" end
    return m .. k
end

---------------------------------------------------------------------------
-- Fenster „Buffs verteilen“ (Rechtsklick auf den Knopf)
---------------------------------------------------------------------------
local function buildPanel()
    local f = CreateFrame("Frame", "MondhainSegenFenster", UIParent, "BackdropTemplate")
    panel = f
    f:SetSize(500, 292)
    f:SetPoint("CENTER", 0, 80)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    f:SetBackdropColor(0.06, 0.05, 0.04, 0.96)
    f:SetBackdropBorderColor(0.95, 0.70, 0.25, 1)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    tinsert(UISpecialFrames, "MondhainSegenFenster")
    f:Hide()
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("Buffs verteilen")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 14, -36)
    hint:SetText("Knopf drücken = wer seinen Buff nicht (mehr) hat oder unter 30 s, bekommt ihn.")
    local h1 = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h1:SetPoint("TOPLEFT", 168, -54); h1:SetText("Buff 1")
    local h2 = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h2:SetPoint("TOPLEFT", 330, -54); h2:SetText("Buff 2 (z. B. Dornen)")

    local menu = CreateFrame("Frame", nil, f, "BackdropTemplate")
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    menu:SetBackdropColor(0.06, 0.05, 0.04, 0.98)
    menu:SetBackdropBorderColor(0.55, 0.40, 0.15, 1)
    menu:EnableMouse(true)
    menu:Hide()
    menu.items = {}
    local function openMenu(anchor, who, onPick)
        local list = (who == "*") and { "none" } or { "group", "none" }
        local base = #list
        for _, n in ipairs(BUFF_CANDIDATES) do if spellIcon(n) then list[#list + 1] = n end end
        if #list == base then for _, n in ipairs(BUFF_CANDIDATES) do list[#list + 1] = n end end
        for _, it in ipairs(menu.items) do it:Hide() end
        for k, n in ipairs(list) do
            local it = menu.items[k]
            if not it then
                it = CreateFrame("Button", nil, menu)
                it:SetSize(200, 18)
                it.ic = it:CreateTexture(nil, "ARTWORK")
                it.ic:SetSize(14, 14)
                it.ic:SetPoint("LEFT", 4, 0)
                it.t = it:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                it.t:SetPoint("LEFT", 22, 0)
                it:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight", "ADD")
                menu.items[k] = it
            end
            it:SetPoint("TOPLEFT", 4, -4 - (k - 1) * 18)
            it.ic:SetTexture(spellIcon(n))
            it.t:SetText(n == "group" and "|cff999999– wie Gruppe –|r" or n == "none" and "|cff999999– kein Buff –|r" or n)
            it:SetScript("OnClick", function() menu:Hide(); onPick(n) end)
            it:Show()
        end
        menu:SetSize(208, 8 + #list * 18)
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
        menu:Show()
    end

    local y = -70
    local gl = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    gl:SetPoint("TOPLEFT", 16, y - 5)
    gl:SetText("Ganze Gruppe")
    local function picker(x, onClick)
        local p = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        p:SetSize(156, 22)
        p:SetPoint("TOPLEFT", x, y)
        p:SetScript("OnClick", function(self)
            if menu:IsShown() then menu:Hide() return end
            onClick(self)
        end)
        return p
    end
    local gpick = picker(164, function(self)
        openMenu(self, "*", function(n) db.default = (n ~= "none") and n or nil; f.refresh() end)
    end)
    local gpick2 = picker(326, function(self)
        openMenu(self, "*", function(n) db.default2 = (n ~= "none") and n or nil; f.refresh() end)
    end)
    y = y - 30
    -- Größe umschalten: 5 (eigene Gruppe) oder 10 (Schlachtzug Gruppe 1–2)
    local sz = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    sz:SetSize(150, 22)
    sz:SetPoint("TOPRIGHT", -30, -8)
    sz:SetScript("OnClick", function()
        db.size = (groupSize(db) == 10) and 5 or 10
        f.refresh()
    end)
    sz:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Für wie viele Spieler?", 1, 0.82, 0.25)
        GameTooltip:AddLine("10: im Schlachtzug Gruppe 1 und 2", 1, 1, 1)
        GameTooltip:AddLine("5: nur deine eigene Gruppe", 1, 1, 1)
        GameTooltip:Show()
    end)
    sz:SetScript("OnLeave", GameTooltip_Hide)

    local rows = {}
    for r = 1, 10 do
        local row = {}
        row.name = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.name:SetPoint("TOPLEFT", 16, y - 5)
        row.name:SetWidth(148)
        row.name:SetJustifyH("LEFT")
        row.pick = picker(164, function(self)
            if not row.who then return end
            openMenu(self, row.who, function(n) db.buffs[row.who] = (n ~= "group") and n or nil; f.refresh() end)
        end)
        row.pick2 = picker(326, function(self)
            if not row.who then return end
            openMenu(self, row.who, function(n) db.buffs2[row.who] = (n ~= "group") and n or nil; f.refresh() end)
        end)
        rows[r] = row
        y = y - 26
    end
    local st = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    st:SetPoint("BOTTOMLEFT", 16, 40)
    st:SetText("Verschieben: Mondhain-Bearbeitungsmodus · An/aus: Mondhain-Menü › Stärkungen")

    -- Taste festlegen: Knopf drücken, dann gewünschte Taste/Maustaste
    local kb = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    kb:SetSize(220, 22)
    kb:SetPoint("BOTTOMLEFT", 16, 8)
    local kt = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    kt:SetPoint("LEFT", kb, "RIGHT", 8, 0)
    kt:SetText("Rechtsklick: Taste löschen")
    local catcher = CreateFrame("Button", nil, kb)
    catcher:SetAllPoints(kb)
    catcher:SetFrameLevel((kb:GetFrameLevel() or 0) + 2)
    catcher:Hide()
    local function stopCatch()
        catcher:Hide()
        catcher:EnableKeyboard(false)
        kb:SetText("Taste: " .. keyLabel(db.key))
    end
    local function setKey(k)
        db.key = k
        applyKey()
        stopCatch()
        ns.Print("Buff-Knopf liegt jetzt auf: " .. keyLabel(k))
    end
    catcher:RegisterForClicks("AnyUp")
    catcher:SetScript("OnClick", function(_, mouse)
        local map = { LeftButton = "BUTTON1", RightButton = "BUTTON2", MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }
        local k = map[mouse] or mouse:upper()
        if (k == "BUTTON1" or k == "BUTTON2") and not (IsAltKeyDown() or IsControlKeyDown() or IsShiftKeyDown()) then
            ns.Print("Links-/Rechtsklick nur mit Alt, Strg oder Umschalt.")
            return
        end
        setKey(withMods(k))
    end)
    catcher:SetScript("OnMouseWheel", function(_, d) setKey(withMods(d > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")) end)
    catcher:SetScript("OnKeyDown", function(_, key)
        if key == "ESCAPE" then stopCatch() return end
        if key:match("^[LR]?SHIFT$") or key:match("^[LR]?CTRL$") or key:match("^[LR]?ALT$") then return end
        setKey(withMods(key))
    end)
    kb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    kb:SetScript("OnClick", function(_, mouse)
        if InCombatLockdown() then ns.Print("Im Kampf nicht möglich.") return end
        if mouse == "RightButton" then setKey(nil) return end
        kb:SetText("|cffffd100Taste drücken … (Esc = abbrechen)|r")
        catcher:Show()
        catcher:EnableKeyboard(true)
        catcher:EnableMouseWheel(true)
    end)
    kb:SetText("Taste: " .. keyLabel(db.key))

    f.refresh = function()
        gpick:SetText(db.default or "|cff999999– kein Buff –|r")
        gpick2:SetText(db.default2 or "|cff999999– kein Buff –|r")
        local size = groupSize(db)
        sz:SetText(size == 10 and "Für 10 Spieler" or "Für 5 Spieler")
        f:SetHeight(292 + (size - 5) * 26)
        local units = currentUnits(db)
        for r = 1, 10 do
            local u = units[r]
            local row = rows[r]
            local nm = (r <= size and u and UnitExists(u)) and unitName(u) or nil
            if nm == "" then nm = nil end
            row.who = nm
            row.name:SetShown(r <= size)
            if nm then
                row.name:SetText((UnitIsUnit(u, "player") and "|cffd8b26eDu|r  " or "") .. nm)
                local v = db.buffs[nm]
                row.pick:SetText(v == "none" and "|cff999999– kein Buff –|r" or v or "|cff999999wie Gruppe|r")
                local v2 = db.buffs2[nm]
                row.pick2:SetText(v2 == "none" and "|cff999999– kein Buff –|r" or v2 or "|cff999999wie Gruppe|r")
                row.pick:Show(); row.pick2:Show()
            else
                row.name:SetText(r == 2 and "|cff777777(niemand in der Gruppe)|r" or "")
                row.pick:Hide(); row.pick2:Hide()
            end
        end
        update(true)
        if MondhainMultiboxRefresh then pcall(MondhainMultiboxRefresh) end   -- Multibox-Taste 4 nachziehen
    end
    f:SetScript("OnShow", f.refresh)
    f:SetScript("OnHide", function() menu:Hide(); stopCatch() end)
end

local function togglePanel()
    if not panel then buildPanel() end
    panel:SetShown(not panel:IsShown())
end

---------------------------------------------------------------------------
-- Knopf bauen
---------------------------------------------------------------------------
local function build()
    local b = CreateFrame("Button", "MondhainSegenKnopf", UIParent, "SecureActionButtonTemplate")
    btn = b
    b:SetSize(48, 48)
    b:SetFrameStrata("MEDIUM")
    ns.SkinButton(b, 48)
    if not b.icon then
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
    end
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("useOnKeyDown", GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false)
    b:SetAttribute("type", "macro")
    b:SetAttribute("macrotext", "")
    b:SetAttribute("type2", "mhnone")              -- Rechtsklick wirkt nichts, öffnet nur das Fenster
    ns.NoSelfCast(b)
    b:HookScript("OnClick", ns.Timed("BuffButton Hook OnClick Z.465", function(_, mouse, down)
        if mouse == "RightButton" and not down then togglePanel() end
    end))
    -- über einen leeren Halter verschieben (der Knopf selbst ist geschützt)
    local h = CreateFrame("Frame", "MondhainSegenHalter", UIParent)
    holder = h
    h:SetSize(48, 48)
    h:SetFrameStrata("MEDIUM")
    h.IsProtected = function() return true end
    local p = db.point
    h:SetPoint(p[1], UIParent, p[3], p[4], p[5])
    b:SetPoint("CENTER", h, "CENTER", 0, 0)
    hooksecurefunc(h, "SetScale", function(_, sc) if not InCombatLockdown() then b:SetScale(sc or 1) end end)
    ns.MakeMovable(h, db, "Buff-Knopf")
    h.mhRightClick = togglePanel
    h.mhRightClickText = "Buffs verteilen …"
    if db.scale then b:SetScale(db.scale) end
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Buff-Knopf", 1, 0.82, 0.25)
        local t = self.target
        if t then GameTooltip:AddLine(("Nächster: %s – %s"):format(t.name or "?", t.spell), 1, 1, 1)
        else GameTooltip:AddLine("Alle haben ihre Buffs.", 0.6, 1, 0.6) end
        GameTooltip:AddLine("Linksklick: Buff wirken", 0.7, 0.7, 0.7)
        GameTooltip:AddLine("Rechtsklick: wer bekommt was", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    update(true)
    pcall(applyKey)
end

---------------------------------------------------------------------------
-- Schalter fürs Menü und für andere Addons
---------------------------------------------------------------------------
function mod:IsShown() return db and db.show ~= false or false end
function mod:SetShown(v)
    if not db then return false end
    if InCombatLockdown() then ns.Print("Im Kampf nicht möglich.") return false end
    db.show = v and true or false
    if not btn then build() end
    update(true)
    return true
end
function mod:Center()
    if not db then return false end
    if InCombatLockdown() then ns.Print("Im Kampf nicht möglich.") return false end
    db.show = true
    db.point = { "CENTER", "UIParent", "CENTER", 0, -60 }
    db.scale = nil
    if not btn then build() end
    holder:ClearAllPoints()
    holder:SetPoint("CENTER", UIParent, "CENTER", 0, -60)
    holder:SetScale(1)
    update(true)
    ns.Print("Buff-Knopf steht in der Bildmitte.")
    return true
end
function mod:TogglePanel() togglePanel() end
function mod:GetSize() return groupSize(db) end
function mod:SetSize(n)
    if not db then return false end
    db.size = (n == 5) and 5 or 10
    if panel and panel:IsShown() then panel.refresh() else update(true) end
    return true
end
-- nächster fälliger Buff als Makro (die Multibox-Taste 4 nutzt dieselbe Liste)
function mod:NextMacro() return nextMacro() end

MondhainAPI = MondhainAPI or {}
MondhainAPI.BuffNext = function() if db then return nextMacro() end return "", nil end
MondhainAPI.BuffPanel = function() togglePanel() end
MondhainAPI.BuffCenter = function() return mod:Center() end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
-- einmalig: Einstellungen aus der Multibox übernehmen (dort lagen sie bis Paket v1.57)
local function migrate()
    if db.migrated then return end
    db.migrated = true
    local m = rawget(_G, "MondhainMultiboxDB")
    if type(m) ~= "table" then return end
    if type(m.buffs) == "table" then for k, v in pairs(m.buffs) do db.buffs[k] = v end end
    if type(m.buffs2) == "table" then for k, v in pairs(m.buffs2) do db.buffs2[k] = v end end
    db.default = db.default or m.buffDefault
    db.default2 = db.default2 or m.buffDefault2
    local bb = m.blessBtn
    if type(bb) == "table" then
        if type(bb.point) == "table" and bb.point[1] then db.point = { bb.point[1], "UIParent", bb.point[3], bb.point[4], bb.point[5] } end
        db.scale = bb.scale
        db.key = bb.key
    end
end

function mod:OnEnable()
    ns.db.buffButton = ns.db.buffButton or {}
    db = ns.db.buffButton
    db.buffs = db.buffs or {}
    db.buffs2 = db.buffs2 or {}
    db.point = db.point or { "CENTER", "UIParent", "CENTER", 220, -120 }
    pcall(migrate)
    local function start()
        local ok, err = pcall(build)
        if not ok then ns.Print("|cffff5555Fehler (Buff-Knopf):|r " .. tostring(err)) end
    end
    if InCombatLockdown() then self.startLater = start else start() end
    if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(1, function() update() end) end
end

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if mod.startLater then local s = mod.startLater; mod.startLater = nil; s() end
    if bindPending then applyKey() end
    update(true)
end)
local rosterPending = false
ns.RegisterEvent("GROUP_ROSTER_UPDATE", function()
    if rosterPending then return end
    rosterPending = true
    C_Timer.After(0.5, function()
        rosterPending = false
        if panel and panel:IsShown() then panel.refresh() end
        update(true)
    end)
end)
-- gerade gewirkt → dieses Ziel kurz auslassen, bis die Aura da ist
ns.RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player", function(_, unit, _, spellID)
    if unit ~= "player" or not lastTarget or not spellID then return end
    local n
    if C_Spell and C_Spell.GetSpellName then
        local ok, v = pcall(C_Spell.GetSpellName, spellID); if ok then n = v end
    elseif GetSpellInfo then
        n = GetSpellInfo(spellID)
    end
    if n and n == lastTarget.spell then
        recent[(lastTarget.name or "") .. "|" .. n] = GetTime()
        update(true)
        if MondhainMultiboxRefresh then pcall(MondhainMultiboxRefresh) end
    end
end)
-- Ben 14.12.: im Schlachtfeld (40 Leute) kommen hunderte Auren-Ereignisse pro
-- Sekunde – nicht jedes Mal neu rechnen, sondern höchstens alle 0,5 s
local soonPending, soonForce = false, false
local function soon(force)
    if force then soonForce = true end
    if soonPending then return end
    soonPending = true
    C_Timer.After(0.5, function()
        soonPending = false
        local f = soonForce
        soonForce = false
        update(f)
    end)
end
ns.RegisterEvent("UNIT_AURA", function(_, unit)
    if unit == "player" or (unit and (unit:find("^party%d") or unit:find("^raid%d"))) then soon() end
end)
