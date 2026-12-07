-- Mondhain – Schwächungen über dem Zielrahmen (Ben 04./05.12.)
-- „Über meinem Zielframe die Debuff-Icons sehen, auch im Fight.“
-- Wie bei den Gruppenrahmen über Forevers AuraContainer: das Spiel sucht und
-- aktualisiert selbst, auch im Kampf und beim Boss (geheime Werte).
--   Reihe 1 (direkt über dem Rahmen): EIGENE Schwächungen, groß, goldener Rand
--     (Krallenhieb, Zerfetzen, Feenfeuer, Mondfeuer …), mit Uhr
--   Reihe 2 darüber: alle anderen Schwächungen, kleiner, Rand in Bann-Farbe
-- Die alte Auren-Leiste zeigt dann nur noch Stärkungen und rückt darüber.
-- Aus: /mh zieldebuffs (wirkt nach /reload).

local _, ns = ...
local mod = ns.NewModule("TargetDebuffs")

local WHITE = "Interface\\Buttons\\WHITE8x8"
local MAX_MINE, MAX_OTHER = 7, 9
local MINE, OTHER                        -- Größen aus den Optionen (Einheiten → Auren am Ziel)

-- eigene Schwächungen je Klasse: kommen in Reihe 1 und nicht doppelt in Reihe 2
local OWN = {
    DRUID = { 1822, 1823, 1824, 9904, 27003,                      -- Krallenhieb
        1079, 9492, 9493, 9752, 9894, 9896, 27008,                -- Zerfetzen
        9007, 9824, 9826, 27007,                                  -- Anspringen (Blutung)
        770, 778, 9749, 9907, 26993, 16857, 17390, 17391, 17392, 27011, -- Feenfeuer
        8921, 8924, 8925, 8926, 8927, 8928, 8929, 9833, 9834, 9835, 26987, 26988, -- Mondfeuer
        5570, 24974, 24975, 24976, 24977, 27013,                  -- Insektenschwarm
        99, 1735, 9490, 9747, 9898, 26998,                        -- Demoralisierendes Gebrüll
        339, 1062, 5195, 5196, 9852, 9853, 26989,                 -- Wucherwurzeln
        2637, 18657, 18658,                                       -- Winterschlaf
        5211, 6798, 8983, 19675 },                                -- Hieb, Wilde Attacke
    WARRIOR = { 772, 6546, 6547, 6548, 11572, 11573, 11574, 7386, 7405, 8380, 11596, 11597,
        1160, 6190, 11554, 11555, 11556, 6343, 8198, 8204, 8205, 11580, 11581, 1715, 7372, 7373, 12294, 21551, 21552, 21553 },
    PALADIN = { 21183, 20185, 20186, 20188, 20300, 20301, 20302, 20303, 20344, 20345, 20346, 20355, 20356, 20357, 853, 5588, 5589, 10308 },
}

local mine, other, tframe

local function newContainer(parent)
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, parent,
        "CustomAuraContainerTemplate, DisableUntrustedLayoutScriptsTemplate")
    if not ok or not c then ok, c = pcall(CreateFrame, "AuraContainer", nil, parent, "CustomAuraContainerTemplate") end
    if ok and c then
        -- Ben 05.12.: nie Klicks schlucken (Markier-Knöpfe am Ziel waren tot)
        pcall(c.EnableMouse, c, false)
        if c.SetMouseClickEnabled then pcall(c.SetMouseClickEnabled, c, false) end
        if c.SetMouseMotionEnabled then pcall(c.SetMouseMotionEnabled, c, false) end
        c:Hide()
        return c
    end
end

local dispelStyle
local function styleTable()
    if dispelStyle then return dispelStyle end
    local map = {}
    if CreateColor then
        map.Magic = CreateColor(0.2, 0.6, 1, 1); map.Curse = CreateColor(0.6, 0, 1, 1)
        map.Disease = CreateColor(0.6, 0.4, 0, 1); map.Poison = CreateColor(0, 0.6, 0, 1)
    end
    local E = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
    dispelStyle = { style = E and E.PreserveAsset or nil, showWhenHarmful = true, showWhenHelpful = false,
        showWithoutDispelType = true, customDispelColorMap = map }
    return dispelStyle
end

local function row(parent, size, maxN, filter, candidates, gold)
    local c = newContainer(parent)
    if not c then return nil end
    local w = maxN * (size + 2)
    c:SetSize(w, size)
    c:SetFrameLevel(parent:GetFrameLevel() + 8)
    local AU = AnchorUtil
    pcall(function()
        c:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
        c:SetFlowLayoutGrowthDirection(AU.FlowDirection.Right, AU.FlowDirection.Up)
        if c.SetFlowLayoutAxis then c:SetFlowLayoutAxis(AU.FlowLayoutAxis.Horizontal) end
        c:SetFlowLayoutMaximumLineSize(w)
    end)
    local SM, SD = _G.AuraContainerSortMethod, _G.AuraContainerSortDirection
    local group = {
        maxFrameCount = maxN,
        candidateFilters = candidates,
        sortMethod = SM and SM.Default or nil,
        sortDirection = SD and SD.Normal or nil,
        layout = { elementSpacing = 2, elementWidth = size, elementHeight = size },
        initializeFrame = function(btn)
            btn:SetSize(size, size)
            if btn.SetMouseMotionEnabled then btn:SetMouseMotionEnabled(false) end
            if btn.SetMouseClickEnabled then pcall(btn.SetMouseClickEnabled, btn, false) end
            pcall(btn.EnableMouse, btn, false)
            local edge = btn:CreateTexture(nil, "BACKGROUND", nil, -1)
            edge:SetAllPoints()
            edge:SetTexture(WHITE)
            local t = btn:CreateTexture(nil, "ARTWORK")
            local inset = gold and 2 or 1
            t:SetPoint("TOPLEFT", inset, -inset); t:SetPoint("BOTTOMRIGHT", -inset, inset)
            t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
            cd:SetAllPoints(t)
            cd:SetDrawEdge(false)
            cd:SetReverse(true)
            -- eigene: Restzeit als Zahl (Blizzard-Uhr), fremde nur als Uhr
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(not gold) end
            local n = btn:CreateFontString(nil, "OVERLAY", gold and "NumberFontNormal" or "NumberFontNormalSmall")
            n:SetPoint("BOTTOMRIGHT", 2, -2)
            pcall(btn.SetIcon, btn, t)
            pcall(btn.SetDurationCooldown, btn, cd)
            pcall(btn.SetApplicationCount, btn, n)
            if gold then
                edge:SetVertexColor(1, 0.82, 0.2)
            else
                edge:SetVertexColor(0.75, 0.15, 0.1)
                pcall(btn.ClearDispelTypeTextures, btn)
                pcall(btn.AddDispelTypeTexture, btn, edge, styleTable())
            end
        end,
    }
    local ok = pcall(c.AddAuraGroup, c, gold and "mine" or "other", filter, group)
    if not ok then return nil end
    return c
end

local function setUnit(c)
    if not c then return end
    local on = UnitExists("target") and true or false
    pcall(c.SetUnit, c, "target")
    pcall(c.SetEnabled, c, on)
    if on then
        if not c:IsShown() then pcall(c.Show, c) else pcall(c.UpdateAllAuras, c) end
    else
        pcall(c.Hide, c)
    end
end

local function build()
    tframe = _G.MondhainUnit_target
    if not tframe or mine then return end
    local GA = ns.GroupAuras
    if not (GA and GA.Supported and GA.Supported()) then return end
    local tc = ns.db.unitFrames and ns.db.unitFrames.targetAuras or {}
    MINE, OTHER = tc.mineSize or 30, tc.otherSize or 22
    local _, class = UnitClass("player")
    local ownIDs = {}
    for _, id in ipairs(OWN[class or ""] or {}) do ownIDs[id] = true end
    local exclude = {}
    for id in pairs(ownIDs) do exclude[id] = true end
    for id in pairs(GA.IGNORE or {}) do exclude[id] = true end
    mine = row(tframe, MINE, MAX_MINE, "HARMFUL|PLAYER", { excludeSpellIDs = GA.IGNORE }, true)
    other = row(tframe, OTHER, MAX_OTHER, "HARMFUL", { excludeSpellIDs = exclude }, false)
    if not mine and not other then return end
    -- Ben 07.12.: Stärkungen direkt am Rahmen, eigene Schwächungen darauf,
    -- fremde ganz oben – die Leiste schrumpft ohne Stärkungen auf 1 Pixel
    local base = tframe.auras
    if base then
        base:ClearAllPoints()
        base:SetPoint("BOTTOMLEFT", tframe, "TOPLEFT", 22, 6)
    end
    local below, gap = base or tframe, base and 3 or 6
    local function stack(c)
        c:ClearAllPoints()
        if below == tframe then c:SetPoint("BOTTOMLEFT", tframe, "TOPLEFT", 22, gap)
        else c:SetPoint("BOTTOMLEFT", below, "TOPLEFT", 0, gap) end
        below, gap = c, 3
    end
    if mine then stack(mine) end
    if other then stack(other) end
    ns.TargetDebuffs = true
    setUnit(mine)
    setUnit(other)
    if ns.UnitFrames and ns.UnitFrames.RefreshAuras then pcall(ns.UnitFrames.RefreshAuras, ns.UnitFrames) end
end

function mod:OnEnable()
    if ns.db.targetDebuffs == false then return end
    local function try() local ok, err = pcall(build) if not ok then ns.Print("Ziel-Schwächungen: " .. tostring(err)) end end
    if C_Timer and C_Timer.After then C_Timer.After(1, try) else try() end
end

-- im Kampf zurückgestellte Größe der Stärkungsleiste nachholen
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
    local a = tframe and tframe.auras
    if a and a.mhPending and ns.UnitFrames and ns.UnitFrames.RefreshAuras then
        pcall(ns.UnitFrames.RefreshAuras, ns.UnitFrames)
    end
end)

ns.RegisterEvent("PLAYER_TARGET_CHANGED", function()
    setUnit(mine)
    setUnit(other)
end)

function mod.Toggle()
    ns.db.targetDebuffs = ns.db.targetDebuffs == false
    ns.Print("Schwächungen über dem Ziel: " .. (ns.db.targetDebuffs ~= false and "an" or "aus") .. " – wirkt nach /reload.")
end
ns.TargetDebuffsModule = mod
