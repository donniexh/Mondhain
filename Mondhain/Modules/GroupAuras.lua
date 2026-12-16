-- Mondhain – Gruppen-Auren über Blizzards AuraContainer (wie ElvUI in Forever)
-- Ben 01.12.: „HoTs wie bei ElvUI“ und „im Kampf aktualisiert sich nichts“.
-- Forever hat einen eigenen Baustein (CreateFrame "AuraContainer"): man sagt ihm,
-- welche Zauber/Filter wo erscheinen sollen – suchen, zählen und aktualisieren
-- macht das Spiel selbst, auch im Kampf mit geheimen Werten. Drei Teile je
-- Gruppenrahmen:
--   1. HoT-/Stärkungs-Kästchen (ElvUI-Forever-Liste): farbige 8-px-Quadrate an
--      festen Plätzen am Lebensbalken, ablaufende Zeit als Uhr
--   2. Schwächungen: bis zu 3 Symbole unten rechts mit Uhr, Stapel, Typ-Rand
--   3. „von mir bannbar“: farbiger Rand + Schleier über dem Lebensbalken
-- Gibt es den Baustein nicht, bleibt alles beim alten Auslesen (GroupFrames.lua).

local _, ns = ...
local mod = {}
ns.GroupAuras = mod

local WHITE = "Interface\\Buttons\\WHITE8x8"

-- ElvUI Game/Forever/Filters/Filters.lua – aurawatch (Punkt, Farbe, von allen?)
-- missing = true: Kästchen erscheint, wenn die Stärkung FEHLT (und du sie wirken kannst)
local function A(id, inc, point, color, anyUnit, missing)
    return { id = id, inc = inc, point = point, color = color, any = anyUnit, missing = missing }
end
local WATCH = {
    WARRIOR = { A(6673, { 5242, 6192, 11549, 11550, 11551, 25289 }, "TOPLEFT", { 0.2, 0.2, 1 }, true) },
    PRIEST = {
        A(1243, { 1244, 1245, 2791, 10937, 10938 }, "TOPLEFT", { 1, 1, 0.66 }, true),
        A(21562, { 21564 }, "TOPLEFT", { 1, 1, 0.66 }, true),
        A(14752, { 14818, 14819, 27841 }, "TOPRIGHT", { 0.2, 0.7, 0.2 }, true),
        A(27681, nil, "TOPRIGHT", { 0.2, 0.7, 0.2 }, true),
        A(976, { 10957, 10958 }, "BOTTOMLEFT", { 0.7, 0.7, 0.7 }, true),
        A(27683, nil, "BOTTOMLEFT", { 0.7, 0.7, 0.7 }, true),
        A(17, { 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 }, "BOTTOM", { 0, 0, 1 }),
        A(139, { 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 }, "BOTTOMRIGHT", { 0.33, 0.73, 0.75 }),
    },
    DRUID = {
        -- Ben 01.12.: Mal der Wildnis nur zeigen, wenn es FEHLT; Dornen gar nicht
        A(1126, { 5232, 6756, 5234, 8907, 9884, 9885, 21849, 21850 }, "TOPLEFT", { 0.2, 0.8, 0.8 }, true, true),
        A(774, { 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299 }, "BOTTOMLEFT", { 0.83, 1, 0.25 }),
        A(8936, { 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 }, "BOTTOMRIGHT", { 0.33, 0.73, 0.75 }),
        A(29166, nil, "CENTER", { 0.49, 0.6, 0.55 }, true),
        -- Ben 15.12.: Wildwuchs fehlte (Forever-Lehrerzauber, ID per Name nachgeschlagen)
        -- Ben 16.12.: im Gruppenfenster fehlte er trotzdem – die Gruppenrahmen entstehen
        -- beim Einloggen, bevor das Zauberbuch den Namen auflöst. Forever-Ränge 2/3
        -- (Lehrer, Stufe 50/60) darum fest eintragen.
        A(408120, { 1238214, 1238215, 48438, 53248, 53249, 53251 }, "TOPRIGHT", { 0.8, 0.4, 0 }),
    },
    PALADIN = {
        A(1044, nil, "CENTER", { 0.89, 0.45, 0 }),
        A(1038, nil, "TOPLEFT", { 0.11, 1, 0.45 }, true),
        A(25895, nil, "TOPLEFT", { 0.11, 1, 0.45 }, true),
        A(6940, { 20729 }, "CENTER", { 0.89, 0.1, 0.1 }),
        A(20217, nil, "TOPLEFT", { 0.89, 0.45, 0 }, true),
        A(25898, nil, "TOPLEFT", { 0.89, 0.45, 0 }, true),
        A(19740, { 19834, 19835, 19836, 19837, 19838, 25291 }, "TOPLEFT", { 0.2, 0.8, 0.2 }, true),
        A(19742, { 19850, 19852, 19853, 19854, 25290 }, "TOPLEFT", { 0.2, 0.8, 0.2 }, true),
        A(25782, { 25916 }, "TOPLEFT", { 0.2, 0.8, 0.2 }, true),
        A(25894, { 25918 }, "TOPLEFT", { 0.2, 0.8, 0.2 }, true),
        A(465, { 10290, 643, 10291, 1032, 10292, 10293 }, "BOTTOMLEFT", { 0.58, 1, 0.5 }),
        A(19977, { 19978, 19979 }, "BOTTOMRIGHT", { 0.17, 1, 0.75 }, true),
        A(1022, { 5599, 10278 }, "TOPRIGHT", { 0.17, 1, 0.75 }, true),
        A(19746, nil, "BOTTOMLEFT", { 0.83, 1, 0.07 }),
    },
    SHAMAN = {
        A(29203, nil, "LEFT", { 0.7, 0.3, 0.7 }), A(16237, nil, "RIGHT", { 0.2, 0.2, 1 }),
        A(8182, { 10476, 10477 }, "TOPLEFT", { 0.58, 0.23, 0.1 }),
        A(8072, { 8156, 8157, 10403, 10404, 10405 }, "TOPRIGHT", { 0.23, 0.45, 0.13 }),
        A(8076, { 8162, 8163, 10441, 25362 }, "TOPRIGHT", { 0.23, 0.45, 0.13 }),
        A(15108, { 15109, 15110 }, "BOTTOMLEFT", { 0.42, 0.18, 0.74 }),
        A(10596, { 10598, 10599 }, "BOTTOMLEFT", { 0.42, 0.18, 0.74 }),
        A(8178, nil, "BOTTOMLEFT", { 0.42, 0.18, 0.74 }), A(25909, nil, "BOTTOMLEFT", { 0.42, 0.18, 0.74 }),
        A(8836, { 10626, 25360 }, "BOTTOMLEFT", { 0.42, 0.18, 0.74 }), A(6495, nil, "BOTTOMLEFT", { 0.42, 0.18, 0.74 }),
        A(16191, { 17355, 17360 }, "BOTTOMRIGHT", { 0.19, 0.48, 0.6 }),
        A(8185, { 10534, 10535 }, "BOTTOMRIGHT", { 0.19, 0.48, 0.6 }),
        A(5677, { 10491, 10493, 10494 }, "BOTTOMRIGHT", { 0.19, 0.48, 0.6 }),
        A(5672, { 6371, 6372, 10460, 10461 }, "BOTTOMRIGHT", { 0.19, 0.48, 0.6 }),
    },
    MAGE = {
        A(1459, { 1460, 1461, 10156, 10157 }, "TOPLEFT", { 0.89, 0.09, 0.05 }, true),
        A(23028, nil, "TOPLEFT", { 0.89, 0.09, 0.05 }, true),
        A(604, { 8450, 8451, 10173, 10174 }, "TOPRIGHT", { 0.2, 0.8, 0.2 }, true),
        A(1008, { 8455, 10169, 10170 }, "TOPRIGHT", { 0.2, 0.8, 0.2 }, true),
        A(130, nil, "CENTER", { 0, 0, 0.5 }, true),
    },
    HUNTER = {
        A(19506, { 20905, 20906 }, "TOPLEFT", { 0.89, 0.09, 0.05 }),
        A(13159, nil, "TOP", { 0, 0, 0.85 }, true),
        A(20043, { 20190 }, "TOP", { 0.33, 0.93, 0.79 }),
    },
    WARLOCK = {
        A(5697, nil, "TOPLEFT", { 0.89, 0.09, 0.05 }, true),
        A(132, { 2970, 11743 }, "TOPRIGHT", { 0.2, 0.8, 0.2 }, true),
    },
    ROGUE = {},
}
mod.WATCH = WATCH
WATCH.DRUID[#WATCH.DRUID].names = { "Wildwuchs", "Wild Growth" }

-- Zauber-ID über den Namen holen (nur bekannte Zauber liefern eine ID) und in
-- d.inc eintragen – so finden sie beide Wege (AuraContainer und altes Auslesen)
local function addInc(d, sid)
    if type(sid) ~= "number" or sid == d.id then return false end
    d.inc = d.inc or {}
    for _, x in ipairs(d.inc) do if x == sid then return false end end
    d.inc[#d.inc + 1] = sid
    return true
end
-- gibt true zurück, wenn eine neue ID dazukam
function mod.ResolveNames(list)
    local new = false
    for _, d in ipairs(list or {}) do
        for _, n in ipairs(d.names or {}) do
            local ok, _, _, _, _, _, _, sid = pcall(GetSpellInfo, n)
            if ok and addInc(d, sid) then new = true end
            if C_Spell and C_Spell.GetSpellInfo then
                local ok2, info = pcall(C_Spell.GetSpellInfo, n)
                if ok2 and type(info) == "table" and addInc(d, info.spellID) then new = true end
            end
        end
    end
    return new
end

-- Nie zeigen/markieren: Lagerfeuer-„Bonus-EP“ (Forever), Stinky (ElvUI-Blacklist)
local IGNORE = { [1229451] = true, [446720] = true }
mod.IGNORE = IGNORE

local DISPEL_COLORS = {
    Magic = { 0.20, 0.60, 1.00 }, Curse = { 0.60, 0.00, 1.00 },
    Disease = { 0.60, 0.40, 0.00 }, Poison = { 0.00, 0.60, 0.00 },
}
local dispelStyle
local function styleTable()
    if dispelStyle then return dispelStyle end
    local map = {}
    if CreateColor then
        for k, c in pairs(DISPEL_COLORS) do map[k] = CreateColor(c[1], c[2], c[3], 1) end
    end
    local E = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
    dispelStyle = { style = E and E.PreserveAsset or nil, showWhenHarmful = true, showWhenHelpful = false,
        showWithoutDispelType = true, customDispelColorMap = map }
    return dispelStyle
end

local function supported()
    if mod.ok ~= nil then return mod.ok end
    local ok, f = pcall(CreateFrame, "AuraContainer", nil, UIParent, "CustomAuraContainerTemplate")
    mod.ok = ok and f ~= nil and f.AddAuraSlot ~= nil
    mod.why = (not ok and ("CreateFrame: " .. tostring(f))) or (not f and "kein Rahmen")
        or (not f.AddAuraSlot and "AddAuraSlot fehlt") or "ok"
    if ok and f and f.Hide then f:Hide() end
    return mod.ok
end

-- /mh auren: Zustand für Bens Rückmeldung
function mod.Diag()
    supported()
    local built, w, d, h, sd = 0, 0, 0, 0, 0
    for _, b in ipairs(mod.frames or {}) do
        built = built + 1
        if b.acWatch then w = w + 1 end
        if b.acDebuff then d = d + 1 end
        if b.acHigh then h = h + 1 end
        if b.acDef then sd = sd + 1 end
    end
    ns.Print(("AuraContainer: %s (%s) · Rahmen %d · HoT-Kästchen %d · Schwächungen %d · Bannrand %d · Schutz %d%s"):format(
        mod.ok and "|cff55ff55da|r" or "|cffff5555nein|r", tostring(mod.why), built, w, d, h, sd,
        mod.err and (" · Fehler: " .. mod.err) or ""))
end
mod.Supported = supported

-- /mh auren ziel: Stärkungen des Ziels mit Zauber-ID (außerhalb des Kampfes lesbar),
-- um fehlende Schutz-Zauber (z. B. Templerbollwerk) nachzutragen
function mod.DiagTarget()
    local u = UnitExists("target") and "target" or "player"
    local out = {}
    ns.ForEachAura(u, "HELPFUL", function(d)
        local id, nm = d.spellId, d.name
        if ns.isSecret(id) or ns.isSecret(nm) then out[#out + 1] = "?" return end
        out[#out + 1] = ("%s %s%s"):format(tostring(nm), tostring(id), (mod.DEFENSIVE or {})[id] and " |cffffd100(Schutz)|r" or "")
    end)
    ns.Print(("Stärkungen auf %s: %s"):format(UnitName(u) or u, #out > 0 and table.concat(out, " · ") or "keine"))
end

local function newContainer(parent)
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, parent,
        "CustomAuraContainerTemplate, DisableUntrustedLayoutScriptsTemplate")
    if not ok or not c then
        ok, c = pcall(CreateFrame, "AuraContainer", nil, parent, "CustomAuraContainerTemplate")
    end
    if ok and c then c:Hide() return c end
end

local SORT_M = _G.AuraContainerSortMethod
local SORT_D = _G.AuraContainerSortDirection

---------------------------------------------------------------------------
-- 1. HoT-/Stärkungs-Kästchen
---------------------------------------------------------------------------
local function buildWatch(b, size)
    local _, class = UnitClass("player")
    local list = WATCH[class or ""]
    if not list or #list == 0 then return end
    mod.ResolveNames(list)
    local c = newContainer(b.health)
    if not c then return end
    c:SetAllPoints(b.health)
    c:SetFrameLevel(b.health:GetFrameLevel() + 6)
    local any = false
    for _, d in ipairs(list) do if not d.missing then any = true end end
    if not any then return end
    for i, d in ipairs(list) do
      if not d.missing then
        local ids = { [d.id] = true }
        for _, x in ipairs(d.inc or {}) do ids[x] = true end
        local slot = {
            candidateFilters = { includeSpellIDs = ids },
            sortMethod = SORT_M and SORT_M.Default or nil,
            sortDirection = SORT_D and SORT_D.Normal or nil,
            initializeFrame = function(btn)
                btn:ClearAllPoints()
                btn:SetPoint(d.point, c, d.point, 0, 0)
                btn:SetSize(size, size)
                if btn.SetMouseMotionEnabled then btn:SetMouseMotionEnabled(false) end
                local edge = btn:CreateTexture(nil, "BACKGROUND")
                edge:SetPoint("TOPLEFT", -1, 1); edge:SetPoint("BOTTOMRIGHT", 1, -1)
                edge:SetColorTexture(0, 0, 0, 1)
                local t = btn:CreateTexture(nil, "ARTWORK")
                t:SetAllPoints()
                t:SetTexture(WHITE)
                t:SetVertexColor(d.color[1], d.color[2], d.color[3])
                local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
                cd:SetAllPoints(t)
                cd:SetDrawEdge(false)
                cd:SetReverse(true)
                if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
                pcall(btn.SetDurationCooldown, btn, cd)
                pcall(btn.ClearIcon, btn)
            end,
        }
        local ok, err = pcall(c.AddAuraSlot, c, "w" .. i, d.any and "HELPFUL" or "HELPFUL|PLAYER", slot)
        if not ok then mod.err = "Slot: " .. tostring(err) return nil end
      end
    end
    return c
end

---------------------------------------------------------------------------
-- 2. Schwächungen (alle), bis zu 3 Symbole unten rechts
---------------------------------------------------------------------------
local function buildDebuffs(b, parent, size, yOff, xOff, outside)
    local c = newContainer(parent)
    if not c then return end
    c:SetSize(size * 3 + 2, size)
    c:SetFrameLevel(parent:GetFrameLevel() + 6)
    local AU = AnchorUtil
    if outside then
        -- Gruppenfenster: wie ElvUI rechts neben dem Rahmen, nichts wird verdeckt
        c:SetPoint("LEFT", parent, "RIGHT", 3, 0)
        pcall(function()
            c:SetFlowLayoutAnchorPoint("LEFT")
            c:SetFlowLayoutGrowthDirection(AU.FlowDirection.Right, AU.FlowDirection.Down)
            if c.SetFlowLayoutAxis then c:SetFlowLayoutAxis(AU.FlowLayoutAxis.Horizontal) end
            c:SetFlowLayoutMaximumLineSize(size * 3 + 2)
        end)
    else
        -- Schlachtzug: innen unten rechts, links neben dem Kästchen (Nachwachsen)
        c:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -2 - (xOff or 0), yOff)
        pcall(function()
            c:SetFlowLayoutAnchorPoint("BOTTOMRIGHT")
            c:SetFlowLayoutGrowthDirection(AU.FlowDirection.Left, AU.FlowDirection.Up)
            if c.SetFlowLayoutAxis then c:SetFlowLayoutAxis(AU.FlowLayoutAxis.Horizontal) end
            c:SetFlowLayoutMaximumLineSize(size * 3 + 2)
        end)
    end
    local group = {
        maxFrameCount = 3,
        candidateFilters = { excludeSpellIDs = IGNORE },
        sortMethod = SORT_M and SORT_M.Default or nil,
        sortDirection = SORT_D and SORT_D.Normal or nil,
        layout = { elementSpacing = 1, elementWidth = size, elementHeight = size },
        initializeFrame = function(btn)
            btn:SetSize(size, size)
            if btn.SetMouseMotionEnabled then btn:SetMouseMotionEnabled(false) end
            local edge = btn:CreateTexture(nil, "BACKGROUND", nil, -1)
            edge:SetAllPoints()
            edge:SetTexture(WHITE)
            edge:SetVertexColor(0.8, 0, 0)
            local t = btn:CreateTexture(nil, "ARTWORK")
            t:SetPoint("TOPLEFT", 1, -1); t:SetPoint("BOTTOMRIGHT", -1, 1)
            t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
            cd:SetAllPoints(t)
            cd:SetDrawEdge(false)
            cd:SetReverse(true)
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
            local n = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
            n:SetPoint("BOTTOMRIGHT", 2, -2)
            pcall(btn.SetIcon, btn, t)
            pcall(btn.SetDurationCooldown, btn, cd)
            pcall(btn.SetApplicationCount, btn, n)
            pcall(btn.ClearDispelTypeTextures, btn)
            pcall(btn.AddDispelTypeTexture, btn, edge, styleTable())
        end,
    }
    local okG, errG = pcall(c.AddAuraGroup, c, "harm", "HARMFUL", group)
    if not okG then mod.err = "Gruppe: " .. tostring(errG) return end
    return c
end

---------------------------------------------------------------------------
-- 2b. Verteidigungs-Cooldowns (Ben 01.12.: „meine Baumrinde, Paladin-Bubble“)
--     Liste wie ElvUI „TurtleBuffs“ (Classic-Zauber); Gruppe: links neben dem
--     Rahmen, Schlachtzug: ein Symbol mittig
---------------------------------------------------------------------------
local DEFENSIVE = {
    22812,                                   -- Baumrinde
    19263,                                   -- Abschreckung
    11958, 45438,                            -- Eisblock
    498, 5573, 642, 1020, 1022, 5599, 10278, -- Göttl. Schutz, Gottesschild, Segen des Schutzes
    19753,                                   -- Göttliches Eingreifen
    5277,                                    -- Entrinnen
    12975, 871, 20230,                       -- Letztes Gefecht, Schildwall, Gegenschlag
    3169,                                    -- Trank der begrenzten Unverwundbarkeit
    20594,                                   -- Steingestalt
}
local DEF_IDS = {}
for _, id in ipairs(DEFENSIVE) do DEF_IDS[id] = true end
mod.DEFENSIVE = DEF_IDS

local function buildDefensives(b, parent, size, outside)
    local c = newContainer(parent)
    if not c then return end
    local n = outside and 2 or 1
    c:SetSize(size * n + (n - 1), size)
    c:SetFrameLevel(parent:GetFrameLevel() + 8)
    local AU = AnchorUtil
    if outside then
        c:SetPoint("RIGHT", parent, "LEFT", -3, 0)
    else
        c:SetPoint("CENTER", b.health, "CENTER", 0, 0)
    end
    pcall(function()
        c:SetFlowLayoutAnchorPoint("RIGHT")
        c:SetFlowLayoutGrowthDirection(AU.FlowDirection.Left, AU.FlowDirection.Down)
        if c.SetFlowLayoutAxis then c:SetFlowLayoutAxis(AU.FlowLayoutAxis.Horizontal) end
        c:SetFlowLayoutMaximumLineSize(size * n + (n - 1))
    end)
    local group = {
        maxFrameCount = n,
        candidateFilters = { includeSpellIDs = DEF_IDS },
        sortMethod = SORT_M and SORT_M.Default or nil,
        sortDirection = SORT_D and SORT_D.Normal or nil,
        layout = { elementSpacing = 1, elementWidth = size, elementHeight = size },
        initializeFrame = function(btn)
            btn:SetSize(size, size)
            if btn.SetMouseMotionEnabled then btn:SetMouseMotionEnabled(false) end
            local edge = btn:CreateTexture(nil, "BACKGROUND", nil, -1)
            edge:SetAllPoints()
            edge:SetColorTexture(1, 0.82, 0.2, 1) -- goldener Rand = Schutz
            local t = btn:CreateTexture(nil, "ARTWORK")
            t:SetPoint("TOPLEFT", 1, -1); t:SetPoint("BOTTOMRIGHT", -1, 1)
            t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
            cd:SetAllPoints(t)
            cd:SetDrawEdge(false)
            cd:SetReverse(true)
            pcall(btn.SetIcon, btn, t)
            pcall(btn.SetDurationCooldown, btn, cd)
        end,
    }
    local ok, err = pcall(c.AddAuraGroup, c, "def", "HELPFUL", group)
    if not ok then mod.err = "Schutz: " .. tostring(err) return end
    return c
end

---------------------------------------------------------------------------
-- 3. „von mir bannbar“: Rand + Schleier über dem Lebensbalken
---------------------------------------------------------------------------
local function buildHighlight(b, frame, can)
    local types = {}
    for k, v in pairs(can or {}) do if v then types[k] = true end end
    if not next(types) then return end
    local c = newContainer(frame)
    if not c then return end
    c:SetAllPoints(frame)
    c:SetFrameLevel(frame:GetFrameLevel() + 7)
    local slot = {
        candidateFilters = { includeDispelTypes = types, excludeSpellIDs = IGNORE },
        initializeFrame = function(btn)
            btn:ClearAllPoints()
            btn:SetAllPoints(c)
            if btn.EnableMouse then btn:EnableMouse(false) end
            local veil = btn:CreateTexture(nil, "ARTWORK")
            veil:SetAllPoints(b.health)
            veil:SetTexture(WHITE)
            veil:SetBlendMode("ADD")
            veil:SetAlpha(0.12) -- Ben 01.12.: „ein bisschen doll“ – nur noch ein Hauch, der Rand zeigt es
            pcall(btn.ClearDispelTypeTextures, btn)
            pcall(btn.AddDispelTypeTexture, btn, veil, styleTable())
            for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, 2 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, 2 },
                { "TOPLEFT", "BOTTOMLEFT", 2, 0 }, { "TOPRIGHT", "BOTTOMRIGHT", 2, 0 } }) do
                local e = btn:CreateTexture(nil, "OVERLAY")
                e:SetTexture(WHITE)
                e:SetPoint(side[1], c, side[1], 0, 0)
                e:SetPoint(side[2], c, side[2], 0, 0)
                if side[3] > 0 then e:SetWidth(side[3]) else e:SetHeight(side[4]) end
                pcall(btn.AddDispelTypeTexture, btn, e, styleTable())
            end
        end,
    }
    if not pcall(c.AddAuraSlot, c, "bad", "HARMFUL", slot) then return end
    return c
end

---------------------------------------------------------------------------
-- Einbau je Rahmen, Einheit setzen
---------------------------------------------------------------------------
function mod.Build(b, content, big, can)
    mod.frames = mod.frames or {}
    mod.frames[#mod.frames + 1] = b
    if not supported() or b.mhAC then return end
    b.mhAC = true
    local ds, ws = big and 22 or 14, big and 9 or 8
    b.acWatch = buildWatch(b, ws)
    b.acDebuff = buildDebuffs(b, content, ds, big and 7 or 5, b.acWatch and (ws + 2) or 0, big)
    -- Name nicht unter dem Kästchen oben links verstecken
    if b.acWatch and b.name and big then
        b.name:SetPoint("LEFT", ws + 4, 0)
    end
    b.acDef = buildDefensives(b, content, big and 22 or 14, big)
    b.acParent, b.acCan = content, can
    b.acHigh = buildHighlight(b, content, can)
end

---------------------------------------------------------------------------
local setUnit
-- Spielerfenster (Ben 08.12.: „Schwächungen im Kampf auch am Unitframe“):
-- Symbol-Reihe über dem Rahmen + Bannrand – beides über den AuraContainer,
-- weil Forever das eigene Auslesen im Kampf sperrt
---------------------------------------------------------------------------
local function buildPlayerDebuffs(f, size, per, maxN)
    local c = newContainer(f)
    if not c then return end
    local w = per * (size + 2) - 2
    c:SetSize(w, size)
    c:SetFrameLevel(f:GetFrameLevel() + 6)
    -- links über dem Rahmen, rechts neben dem Wappen; Kombopunkte sitzen rechts
    c:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 24, 6)
    local AU = AnchorUtil
    pcall(function()
        c:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
        c:SetFlowLayoutGrowthDirection(AU.FlowDirection.Right, AU.FlowDirection.Up)
        if c.SetFlowLayoutAxis then c:SetFlowLayoutAxis(AU.FlowLayoutAxis.Horizontal) end
        c:SetFlowLayoutMaximumLineSize(w)
    end)
    local group = {
        maxFrameCount = maxN,
        candidateFilters = { excludeSpellIDs = IGNORE },
        sortMethod = SORT_M and SORT_M.Default or nil,
        sortDirection = SORT_D and SORT_D.Normal or nil,
        layout = { elementSpacing = 2, elementWidth = size, elementHeight = size },
        initializeFrame = function(btn)
            btn:SetSize(size, size)
            if btn.SetMouseMotionEnabled then btn:SetMouseMotionEnabled(false) end
            local edge = btn:CreateTexture(nil, "BACKGROUND", nil, -1)
            edge:SetAllPoints()
            edge:SetTexture(WHITE)
            edge:SetVertexColor(0.8, 0, 0)
            local t = btn:CreateTexture(nil, "ARTWORK")
            t:SetPoint("TOPLEFT", 1, -1); t:SetPoint("BOTTOMRIGHT", -1, 1)
            t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
            cd:SetAllPoints(t)
            cd:SetDrawEdge(false)
            cd:SetReverse(true)
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
            local n = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
            n:SetPoint("BOTTOMRIGHT", 2, -2)
            pcall(btn.SetIcon, btn, t)
            pcall(btn.SetDurationCooldown, btn, cd)
            pcall(btn.SetApplicationCount, btn, n)
            pcall(btn.ClearDispelTypeTextures, btn)
            pcall(btn.AddDispelTypeTexture, btn, edge, styleTable())
        end,
    }
    local okG, errG = pcall(c.AddAuraGroup, c, "harm", "HARMFUL", group)
    if not okG then mod.err = "Spieler: " .. tostring(errG) return end
    return c
end

-- gibt true zurück, wenn der AuraContainer am Spielerfenster läuft
function mod.BuildPlayer(f, can)
    if not supported() then return false end
    if not f.acDebuff then
        f.acDebuff = buildPlayerDebuffs(f, 22, 5, 10)
        if f.acDebuff then setUnit(f.acDebuff, "player") end
    end
    f.acCan = can
    if not f.acHigh and can and next(can) and not InCombatLockdown() then
        f.acHigh = buildHighlight(f, f, can)
        if f.acHigh then setUnit(f.acHigh, "player") end
    end
    return f.acDebuff ~= nil
end

---------------------------------------------------------------------------
-- Zielfenster (Ben 14.12.): Blizzards Zielfenster liefert keine Symbole mehr und
-- das eigene Auslesen ist im Kampf/Schlachtfeld gesperrt → Stärkungen (und auf
-- Wunsch Schwächungen) über den AuraContainer, der läuft auch mit geheimen Werten.
---------------------------------------------------------------------------
local function targetGroup(box, key, filter, size, per, maxN, harm, anchorTo)
    local c = newContainer(box)
    if not c then return end
    local w = per * (size + 3) - 3
    c:SetSize(w, size)
    c:SetFrameLevel(box:GetFrameLevel() + 2)
    if anchorTo then
        c:SetPoint("BOTTOMLEFT", anchorTo, "TOPLEFT", 0, 3)
    else
        c:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 0, 0)
    end
    local AU = AnchorUtil
    pcall(function()
        c:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
        c:SetFlowLayoutGrowthDirection(AU.FlowDirection.Right, AU.FlowDirection.Up)
        if c.SetFlowLayoutAxis then c:SetFlowLayoutAxis(AU.FlowLayoutAxis.Horizontal) end
        c:SetFlowLayoutMaximumLineSize(w)
    end)
    local bc = ns.colors and ns.colors.border or { 0, 0, 0, 1 }
    local group = {
        maxFrameCount = maxN,
        candidateFilters = { excludeSpellIDs = IGNORE },
        sortMethod = SORT_M and SORT_M.Default or nil,
        sortDirection = SORT_D and SORT_D.Normal or nil,
        layout = { elementSpacing = 3, elementWidth = size, elementHeight = size },
        initializeFrame = function(btn)
            btn:SetSize(size, size)
            -- Ben 14.12.: Tooltips am Zielfenster. Bringt der Baustein selbst einen mit,
            -- nimmt er den; sonst fragen wir das Spiel nach der Aura-Nummer.
            -- Ben 15.12.: In Forever sind die Symbole geschützt – HookScript schlug fehl
            -- und brach den Aufbau jedes Symbols ab (Ziel-Auren unsichtbar). Darum nur
            -- versuchen; klappt es nicht, bleibt das Symbol einfach ohne Tooltip.
            local hooked = pcall(btn.HookScript, btn, "OnEnter", ns.Timed("GroupAuras Hook OnEnter Z.510", function(self)
                if GameTooltip:IsOwned(self) and GameTooltip:IsShown() then return end
                local id
                for _, k in ipairs({ "GetAuraInstanceID", "GetAuraInstanceId" }) do
                    if not id and type(self[k]) == "function" then
                        local ok, v = pcall(self[k], self); if ok then id = v end
                    end
                end
                id = id or self.auraInstanceID or (type(self.auraData) == "table" and self.auraData.auraInstanceID)
                if id == nil then return end
                GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
                local fn = harm and GameTooltip.SetUnitDebuffByAuraInstanceID or GameTooltip.SetUnitBuffByAuraInstanceID
                local ok = fn and pcall(fn, GameTooltip, "target", id, harm and "HARMFUL" or "HELPFUL")
                if ok then GameTooltip:Show() else GameTooltip:Hide() end
            end))
            if hooked then
                pcall(btn.HookScript, btn, "OnLeave", function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
            end
            if btn.SetMouseMotionEnabled then pcall(btn.SetMouseMotionEnabled, btn, hooked and true or false) end
            local edge = btn:CreateTexture(nil, "BACKGROUND", nil, -1)
            edge:SetAllPoints()
            edge:SetTexture(WHITE)
            if harm then edge:SetVertexColor(0.75, 0.15, 0.10) else edge:SetVertexColor(bc[1], bc[2], bc[3]) end
            local t = btn:CreateTexture(nil, "ARTWORK")
            t:SetPoint("TOPLEFT", 1, -1); t:SetPoint("BOTTOMRIGHT", -1, 1)
            t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
            cd:SetAllPoints(t)
            cd:SetDrawEdge(false)
            cd:SetReverse(true)
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
            if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, 0.65) end
            local n = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
            n:SetPoint("BOTTOMRIGHT", 2, -2)
            pcall(btn.SetIcon, btn, t)
            pcall(btn.SetDurationCooldown, btn, cd)
            pcall(btn.SetApplicationCount, btn, n)
            if harm then
                pcall(btn.ClearDispelTypeTextures, btn)
                pcall(btn.AddDispelTypeTexture, btn, edge, styleTable())
            end
        end,
    }
    local ok, err = pcall(c.AddAuraGroup, c, key, filter, group)
    if not ok then mod.err = "Ziel: " .. tostring(err) return end
    return c
end

-- gibt eine Liste von Containern zurück (oder nil, wenn es den Baustein nicht gibt)
function mod.BuildTarget(box, size, per, maxN, buffs, debuffs, onlyMine)
    if not supported() then return nil end
    local list = {}
    local help
    if buffs then
        help = targetGroup(box, "help", "HELPFUL", size, per, maxN, false)
        list[#list + 1] = help
    end
    if debuffs then
        list[#list + 1] = targetGroup(box, "harm", onlyMine and "HARMFUL|PLAYER" or "HARMFUL", size, per, maxN, true, help)
    end
    if #list == 0 then return nil end
    return list
end
function mod.SetTargetUnit(list, u)
    for _, c in ipairs(list or {}) do setUnit(c, u) end
end

setUnit = function(c, u)
    if not c then return end
    pcall(c.SetUnit, c, u or "")
    local on = u and UnitExists(u) and true or false
    pcall(c.SetEnabled, c, on)
    if on then
        if not c:IsShown() then pcall(c.Show, c) else pcall(c.UpdateAllAuras, c) end
    else
        pcall(c.Hide, c)
    end
end
function mod.SetUnit(b, u)
    -- Bannzauber erst später gelernt (oder beim Bau noch unbekannt): Rand nachrüsten
    if not b.acHigh and b.acCan and next(b.acCan) and not InCombatLockdown() then
        b.acHigh = buildHighlight(b, b.acParent, b.acCan)
        b.acUnit = nil
    end
    if b.acUnit == u and u then return end
    b.acUnit = u
    setUnit(b.acWatch, u)
    setUnit(b.acDebuff, u)
    setUnit(b.acDef, u)
    setUnit(b.acHigh, u)
end

-- Zauberbuch geladen/neuer Rang gelernt: liefert ein Name (Wildwuchs) jetzt eine
-- neue ID, die HoT-Kästchen aller Rahmen neu aufbauen (nur außerhalb des Kampfes).
-- Gibt true zurück, wenn sich die Liste geändert hat.
function mod.RefreshWatch()
    local _, class = UnitClass("player")
    if mod.ResolveNames(WATCH[class or ""]) then mod.watchDirty = true end
    if not mod.watchDirty or InCombatLockdown() then return false end
    mod.watchDirty = nil
    for _, b in ipairs(mod.frames or {}) do
        if b.mhAC and b.acWatch then
            local old = b.acWatch
            pcall(old.SetEnabled, old, false)
            pcall(old.Hide, old)
            b.acWatch = buildWatch(b, b.big and 9 or 8)
            setUnit(b.acWatch, b.acUnit)
        end
    end
    return true
end

-- Bannzauber gelernt/verlernt → Rand-Slot neu aufbauen (beim nächsten Rahmenbau)
function mod.Active(b) return b.acDebuff ~= nil end
