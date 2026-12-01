-- How to Quest – Quest-Abzeichen auf der Kontinentkarte (Ben 01.12.)
--
-- Auf der Kontinentkarte (Kalimdor, Östliche Königreiche) sitzt auf jeder Zone
-- ein „!“ mit der Zahl der Quests, die es dort für dich gibt: annehmbar, nicht
-- grau, nicht zu hoch – in der Gruppe nach dem Niedrigsten (wie der Levelplan).
-- Gelb = passt, orange = schon etwas hoch. Maus drüber: Liste. Klick: Zone öffnen.
-- Daten: Questies Datenbank (über QuestData.lua). Aus: Menü oder /htq abzeichen.

local _, ns = ...
local mod = ns.NewModule("ZoneBadges")
ns.ZoneBadges = mod

local ICON = "Interface\\GossipFrame\\AvailableQuestIcon"
local RED = 4            -- wie im Levelplan: mehr als 4 Stufen über dem Niedrigsten = später
local HIGH = 2           -- mehr als 2 Stufen drüber: orange

local overlay, badges = nil, {}
local cache, cacheAt, cacheLvl = nil, 0, nil

local function greyLevel(pl)
    if pl <= 5 then return 0 end
    if pl <= 39 then return pl - 5 - math.floor(pl / 10) end
    if pl <= 59 then return pl - 1 - math.floor(pl / 5) end
    return pl - 9
end

local function lowestLevel()
    local pl = UnitLevel("player") or 1
    local low = pl
    if ns.db.groupLevel ~= false and IsInGroup and IsInGroup() then
        for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
            local u = IsInRaid() and ("raid" .. i) or ("party" .. i)
            local l = UnitExists(u) and UnitLevel(u)
            if l and l > 0 and l < low then low = l end
        end
    end
    return pl, low
end

-- Stadt/Instanz/Unterkarte → die Zone darüber (Darnassus → Teldrassil)
local zoneCache = {}
local function zoneOf(map)
    if zoneCache[map] ~= nil then return zoneCache[map] or nil end
    local m, guard = map, 0
    while m and guard < 6 do
        local info = C_Map.GetMapInfo(m)
        if not info then break end
        if info.mapType == Enum.UIMapType.Zone then zoneCache[map] = m return m end
        if info.mapType and info.mapType <= Enum.UIMapType.Continent then break end
        m, guard = info.parentMapID, guard + 1
    end
    zoneCache[map] = false
    return nil
end

-- { [UiMapID der Zone] = { n, high, list = { {title, level}, … } } }
local function perZone()
    local pl, low = lowestLevel()
    local key = pl .. ":" .. low
    if cache and cacheLvl == key and GetTime() - cacheAt < 15 then return cache end
    local avail = ns.QuestMap and ns.QuestMap.AvailableQuests and ns.QuestMap.AvailableQuests()
    if not avail then return nil end
    local grey = greyLevel(pl)
    local out = {}
    for _, a in ipairs(avail) do
        local lvl = tonumber(a.level) or pl
        local req = tonumber(a.reqLevel) or 0
        if lvl > grey and lvl <= low + RED and req <= low then
            local seen = {}
            for _, sp in ipairs(a.spots or {}) do
                local zm = sp.map and zoneOf(sp.map)
                if zm and not seen[zm] then
                    seen[zm] = true
                    local z = out[zm] or { n = 0, high = 0, list = {} }
                    out[zm] = z
                    z.n = z.n + 1
                    if lvl > low + HIGH then z.high = z.high + 1 end
                    z.list[#z.list + 1] = { a.title, lvl }
                end
            end
        end
    end
    cache, cacheAt, cacheLvl = out, GetTime(), key
    return out
end
function mod.Invalidate() cache = nil end

---------------------------------------------------------------------------
-- Anzeige
---------------------------------------------------------------------------
local function badge(i)
    local b = badges[i]
    if b then return b end
    b = CreateFrame("Button", nil, overlay)
    b:SetSize(46, 24)
    b:SetFrameLevel(overlay:GetFrameLevel() + 5)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetColorTexture(0.05, 0.04, 0.03, 0.75)
    b.edge = b:CreateTexture(nil, "BORDER")
    b.edge:SetPoint("TOPLEFT", -1, 1); b.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    b.edge:SetColorTexture(0, 0, 0, 0.9)
    b.edge:SetDrawLayer("BACKGROUND", -1)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(18, 18)
    b.icon:SetPoint("LEFT", 3, 0)
    b.icon:SetTexture(ICON)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.text:SetPoint("LEFT", b.icon, "RIGHT", 2, 0)
    b.text:SetShadowOffset(1, -1)
    b:RegisterForClicks("LeftButtonUp")
    b:SetScript("OnClick", function(self)
        if self.map and WorldMapFrame and WorldMapFrame.SetMapID then WorldMapFrame:SetMapID(self.map) end
    end)
    b:SetScript("OnEnter", function(self)
        local z = self.data
        if not z then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self.zone or "?", 1, 0.82, 0)
        GameTooltip:AddLine(("%d Quests für dich%s"):format(z.n, z.high > 0 and (" (" .. z.high .. " etwas hoch)") or ""), 1, 1, 1)
        table.sort(z.list, function(x, y) return (x[2] or 0) < (y[2] or 0) end)
        local _, low = lowestLevel()
        for i, q in ipairs(z.list) do
            if i > 15 then GameTooltip:AddLine(("… und %d weitere"):format(#z.list - 15), 0.6, 0.6, 0.6) break end
            local hi = (q[2] or 0) > low + HIGH
            GameTooltip:AddDoubleLine(q[1], "[" .. (q[2] or "?") .. "]", hi and 1 or 0.9, hi and 0.6 or 0.9, hi and 0.2 or 0.9, 0.7, 0.7, 0.7)
        end
        GameTooltip:AddLine("Klick: Zone öffnen", 0.5, 0.5, 0.5)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    badges[i] = b
    return b
end

local function hideAll() for _, b in ipairs(badges) do b:Hide() end end

local function refresh()
    if not overlay then return end
    hideAll()
    if ns.db.mapBadges == false or not (WorldMapFrame and WorldMapFrame:IsShown()) then return end
    local cont = WorldMapFrame:GetMapID()
    local info = cont and C_Map.GetMapInfo(cont)
    if not (info and Enum and Enum.UIMapType and info.mapType == Enum.UIMapType.Continent) then return end
    local zones = perZone()
    if not zones then return end
    local child = WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
    if not child then return end
    local w, h = child:GetWidth(), child:GetHeight()
    if not (w and h and w > 0) then return end
    -- gleich groß bleiben, egal wie weit die Karte gezoomt ist
    local k = (WorldMapFrame:GetEffectiveScale() or 1) / (child:GetEffectiveScale() or 1)
    local i = 0
    for map, z in pairs(zones) do
        local ok, l, r, t, bt = pcall(C_Map.GetMapRectOnMap, map, cont)
        local zi = C_Map.GetMapInfo(map)
        -- nur echte Zonen dieses Kontinents (Städte/Instanzen fallen in ihre Zone)
        if ok and l and r and t and bt and (r - l) > 0.01 and (r - l) < 0.6
            and zi and zi.mapType == Enum.UIMapType.Zone then
            i = i + 1
            local b = badge(i)
            b.map, b.data, b.zone = map, z, zi.name
            b.text:SetText(tostring(z.n))
            if z.high == z.n then b.text:SetTextColor(1, 0.55, 0.15)
            else b.text:SetTextColor(1, 0.85, 0.1) end
            b:SetWidth(30 + b.text:GetStringWidth())
            b:SetScale(k)
            b:ClearAllPoints()
            b:SetPoint("CENTER", child, "TOPLEFT", ((l + r) / 2) * w / k, -((t + bt) / 2) * h / k)
            b:Show()
        end
    end
end
mod.Refresh = refresh

function mod:OnEnable()
    if not WorldMapFrame then return end
    local child = WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
    if not child then return end
    overlay = CreateFrame("Frame", nil, child)
    overlay:SetAllPoints()
    overlay:SetFrameLevel(child:GetFrameLevel() + 50)
    WorldMapFrame:HookScript("OnShow", function() C_Timer.After(0, refresh) end)
    if WorldMapFrame.OnMapChanged then
        hooksecurefunc(WorldMapFrame, "OnMapChanged", function() C_Timer.After(0, refresh) end)
    end
    child:HookScript("OnSizeChanged", function() if WorldMapFrame:IsShown() then refresh() end end)
    for _, e in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "PLAYER_LEVEL_UP", "GROUP_ROSTER_UPDATE" }) do
        ns.RegisterEvent(e, function()
            cache = nil
            if WorldMapFrame:IsShown() then C_Timer.After(0.5, refresh) end
        end)
    end
end
