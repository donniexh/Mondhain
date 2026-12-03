-- Saurier-Alarm: Karte, Respawn-Messung, Einstellungsfenster (Ben 03.12.)
--
-- Karte (Weltkarte, Krater von Un'Goro):
--   · die sieben Gebiete, in denen Saurier gesichtet werden (Quelle: Farm-Guide
--     für WoW Forever), dazu der Rundweg im Uhrzeigersinn um den Vulkan
--   · deine eigenen Sichtungen der letzten 30 Minuten als Punkte
--     (frisch = rot, älter = blasser)
-- Respawn: Für WoW Forever gibt es keine bestätigten Zeiten. Das Addon misst
--   selbst: Wird in einem Gebiet ein Saurier getötet und taucht dort später
--   wieder einer auf, zählt die Zeit dazwischen als Respawn-Messung.

local UNGORO = 1449
-- Name, x1, x2, y1, y2 (in Prozent der Zonenkarte)
local AREAS = {
    { "West", 33, 36, 29, 43 },
    { "Südwest", 39, 41, 59, 61 },
    { "Süd", 46, 58, 59, 72 },
    { "Südost", 61, 70, 53, 62 },
    { "Ost", 74, 75, 39, 47 },
    { "Nordost", 62, 70, 25, 32 },
    { "Mitte", 56, 57, 30, 54 },
}
-- Rundweg im Uhrzeigersinn (Mittelpunkte): West → Nordost → Mitte → Ost → Südost → Süd → Südwest → West
local LOOP = { 1, 6, 7, 5, 4, 3, 2, 1 }
local KINDS = { [6498] = "Teufelssaurier", [6499] = "Eisenhaut-Teufelssaurier",
    [6500] = "Tyrannischer Teufelssaurier", [6584] = "König Mosh" }

local function db()
    SaurierAlarmDB = SaurierAlarmDB or {}
    local d = SaurierAlarmDB
    d.sight = d.sight or {}
    d.resp = d.resp or {}          -- [Gebiet] = { Messungen in Sekunden }
    d.lastKill = d.lastKill or {}  -- [Gebiet] = Zeitpunkt (time())
    return d
end

local function playerXY()
    local m = C_Map.GetBestMapForUnit("player")
    if m ~= UNGORO then return end
    local p = C_Map.GetPlayerMapPosition(UNGORO, "player")
    if not p then return end
    local x, y = p:GetXY()
    return x * 100, y * 100
end

local function areaOf(x, y)
    local best, bd
    for i, a in ipairs(AREAS) do
        local cx, cy = (a[2] + a[3]) / 2, (a[4] + a[5]) / 2
        local d = (x - cx) ^ 2 + (y - cy) ^ 2
        if not bd or d < bd then best, bd = i, d end
    end
    return best
end

-- vom Alarm aufgerufen: "seen" oder "kill"
function SaurierAlarm_Note(what, id)
    local x, y = playerXY()
    if not x then return end
    local d = db()
    local a = areaOf(x, y)
    local now = time()
    if what == "seen" then
        table.insert(d.sight, { t = now, x = x, y = y, id = id, a = a })
        while #d.sight > 300 do table.remove(d.sight, 1) end
        local k = d.lastKill[a]
        if k and now - k > 60 and now - k < 3 * 3600 then
            d.resp[a] = d.resp[a] or {}
            table.insert(d.resp[a], now - k)
            while #d.resp[a] > 20 do table.remove(d.resp[a], 1) end
            d.lastKill[a] = nil
        end
    elseif what == "kill" then
        d.lastKill[a] = now
        d.kills = (d.kills or 0) + 1
    end
    if SaurierAlarm_Refresh then pcall(SaurierAlarm_Refresh) end
end

local function avg(t)
    if not t or #t == 0 then return end
    local s = 0
    for _, v in ipairs(t) do s = s + v end
    return s / #t
end

---------------------------------------------------------------------------
-- Weltkarte
---------------------------------------------------------------------------
local overlay
local function canvas()
    return WorldMapFrame and WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
end

local function drawMap()
    local cv = canvas()
    if not cv then return end
    if not overlay then
        overlay = CreateFrame("Frame", nil, cv)
        overlay:SetAllPoints()
        overlay:SetFrameLevel(cv:GetFrameLevel() + 50)
        overlay.areas, overlay.dots, overlay.lines = {}, {}, {}
    end
    local show = WorldMapFrame:IsShown() and WorldMapFrame:GetMapID() == UNGORO
    overlay:SetShown(show)
    if not show then return end
    local W, H = cv:GetWidth(), cv:GetHeight()
    local d = db()
    -- Gebiete
    for i, a in ipairs(AREAS) do
        local f = overlay.areas[i]
        if not f then
            f = CreateFrame("Frame", nil, overlay, "BackdropTemplate")
            f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
            f:SetBackdropColor(1, 0.3, 0.15, 0.12)
            f:SetBackdropBorderColor(1, 0.4, 0.2, 0.8)
            f.label = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            f.label:SetPoint("BOTTOM", f, "TOP", 0, 2)
            overlay.areas[i] = f
        end
        local pad = 1.5
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", overlay, "TOPLEFT", (a[2] - pad) / 100 * W, -(a[4] - pad) / 100 * H)
        f:SetSize(math.max(0.03 * W, (a[3] - a[2] + 2 * pad) / 100 * W), math.max(0.03 * H, (a[5] - a[4] + 2 * pad) / 100 * H))
        local r = avg(d.resp[i])
        local last
        for j = #d.sight, 1, -1 do if d.sight[j].a == i then last = d.sight[j].t break end end
        local parts = { a[1] }
        if last then parts[#parts + 1] = ("vor %d Min."):format(math.floor((time() - last) / 60)) end
        if r then parts[#parts + 1] = ("Respawn ~%d Min."):format(math.floor(r / 60 + 0.5)) end
        f.label:SetText("|cffff8855" .. table.concat(parts, " · ") .. "|r")
        f:Show()
    end
    -- Rundweg
    for k = 1, #LOOP - 1 do
        local l = overlay.lines[k]
        if not l then
            l = overlay:CreateLine(nil, "ARTWORK")
            l:SetThickness(3)
            l:SetColorTexture(1, 0.85, 0.3, 0.55)
            overlay.lines[k] = l
        end
        local a, b = AREAS[LOOP[k]], AREAS[LOOP[k + 1]]
        l:SetStartPoint("TOPLEFT", overlay, (a[2] + a[3]) / 200 * W, -(a[4] + a[5]) / 200 * H)
        l:SetEndPoint("TOPLEFT", overlay, (b[2] + b[3]) / 200 * W, -(b[4] + b[5]) / 200 * H)
        l:Show()
    end
    -- eigene Sichtungen (letzte 30 Min.)
    local n = 0
    local now = time()
    for j = #d.sight, 1, -1 do
        local sg = d.sight[j]
        local age = now - sg.t
        if age > 1800 then break end
        n = n + 1
        local t = overlay.dots[n]
        if not t then
            t = overlay:CreateTexture(nil, "OVERLAY")
            t:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
            t:SetSize(12, 12)
            overlay.dots[n] = t
        end
        t:ClearAllPoints()
        t:SetPoint("CENTER", overlay, "TOPLEFT", sg.x / 100 * W, -sg.y / 100 * H)
        t:SetVertexColor(1, 0.15, 0.1, 1 - math.min(0.8, age / 1800))
        t:Show()
    end
    for j = n + 1, #overlay.dots do overlay.dots[j]:Hide() end
end

function SaurierAlarm_OpenMap()
    if not WorldMapFrame then return end
    if not WorldMapFrame:IsShown() then ToggleWorldMap() end
    WorldMapFrame:SetMapID(UNGORO)
    C_Timer.After(0.1, drawMap)
end

---------------------------------------------------------------------------
-- Laufroute über Shortest Path (Ben 03.12.)
-- Rundweg im Uhrzeigersinn, beginnt am nächstgelegenen Gebiet. Gebiete, in
-- denen gerade erst ein Saurier fiel (kürzer als der gemessene Respawn, sonst
-- 10 Min.), kommen ans Ende – dort ist vermutlich noch keiner zurück.
---------------------------------------------------------------------------
local RING = { 1, 6, 7, 5, 4, 3, 2 }   -- West, Nordost, Mitte, Ost, Südost, Süd, Südwest
function SaurierAlarm_Route()
    local g = rawget(_G, "ShortestPathForever")
    local api = type(g) == "table" and g.API
    if not (type(api) == "table" and type(api.NavigateRoute) == "function") then
        print("|cffff5533Saurier-Alarm|r: Shortest Path ist nicht geladen – Route geht nur damit.")
        return
    end
    local d = db()
    local x, y = playerXY()
    local start = x and areaOf(x, y) or 1
    local si = 1
    for i, a in ipairs(RING) do if a == start then si = i end end
    local now = time()
    local fresh, later = {}, {}
    for k = 0, #RING - 1 do
        local a = RING[(si - 1 + k) % #RING + 1]
        local wait = avg(d.resp[a]) or 600
        if d.lastKill[a] and now - d.lastKill[a] < wait then later[#later + 1] = a else fresh[#fresh + 1] = a end
    end
    for _, a in ipairs(later) do fresh[#fresh + 1] = a end
    local list = {}
    for i, a in ipairs(fresh) do
        local ar = AREAS[a]
        list[i] = { map = UNGORO, x = (ar[2] + ar[3]) / 200, y = (ar[4] + ar[5]) / 200,
            title = "Saurier: " .. ar[1], tooltip = "Teufelssaurier-Gebiet " .. ar[1] }
    end
    local ok, started = pcall(api.NavigateRoute, "SaurierAlarm", list)
    if ok and started then
        print(("|cffff5533Saurier-Alarm|r: Route gestartet – %d Gebiete im Uhrzeigersinn ab %s."):format(#list, AREAS[fresh[1]][1]))
    else
        print("|cffff5533Saurier-Alarm|r: Shortest Path hat die Route nicht angenommen (im Kampf?).")
    end
end

---------------------------------------------------------------------------
-- Einstellungsfenster (/saurier oder Addon-Liste an der Minimap)
---------------------------------------------------------------------------
local win
local function check(parent, y, label, get, set)
    local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    c:SetPoint("TOPLEFT", 14, y)
    c.text = c.text or c.Text
    if c.text then c.text:SetText(label) end
    c:SetScript("OnClick", function(self) set(self:GetChecked()) end)
    c.get = get
    return c
end

local function build()
    win = CreateFrame("Frame", "SaurierAlarmFenster", UIParent, "BackdropTemplate")
    win:SetSize(330, 300)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
    win:SetBackdropColor(0.08, 0.04, 0.03, 0.95)
    win:SetBackdropBorderColor(1, 0.35, 0.2, 1)
    win:SetMovable(true); win:EnableMouse(true); win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing)
    local t = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", 14, -12); t:SetText("Saurier-Alarm"); t:SetTextColor(1, 0.4, 0.25)
    local x = CreateFrame("Button", nil, win, "UIPanelCloseButton"); x:SetPoint("TOPRIGHT", -4, -4)
    local d = db()
    win.checks = {
        check(win, -40, "Alarm an (nur im Krater von Un'Goro)", function() return d.on ~= false end, function(v) d.on = v end),
        check(win, -66, "Warnton", function() return d.sound ~= false end, function(v) d.sound = v end),
        check(win, -92, "Totenkopf auf den Saurier setzen", function() return d.mark ~= false end, function(v) d.mark = v end),
    }
    win.stats = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    win.stats:SetPoint("TOPLEFT", 16, -128); win.stats:SetWidth(300); win.stats:SetJustifyH("LEFT")
    local function btn(text, xo, fn)
        local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
        b:SetSize(74, 24); b:SetPoint("BOTTOMLEFT", xo, 14); b:SetText(text); b:SetScript("OnClick", fn)
    end
    btn("Route", 12, function() SaurierAlarm_Route() end)
    btn("Karte", 90, function() SaurierAlarm_OpenMap() end)
    btn("Probe", 168, function() SaurierAlarm_Test() end)
    btn("Löschen", 246, function() d.sight, d.resp, d.lastKill, d.kills = {}, {}, {}, 0; SaurierAlarm_Refresh() end)
    win:Hide()
end

function SaurierAlarm_Refresh()
    if overlay and overlay:IsShown() then drawMap() end
    if not (win and win:IsShown()) then return end
    local d = db()
    for _, c in ipairs(win.checks) do c:SetChecked(c.get()) end
    local lines = { ("Sichtungen gesamt: %d · Kills: %d"):format(#d.sight, d.kills or 0), " ", "Respawn je Gebiet (eigene Messungen):" }
    for i, a in ipairs(AREAS) do
        local r = avg(d.resp[i])
        lines[#lines + 1] = ("  %s: %s"):format(a[1], r and ("~%d Min. (%d×)"):format(math.floor(r / 60 + 0.5), #d.resp[i]) or "noch keine Messung")
    end
    lines[#lines + 1] = " "
    lines[#lines + 1] = "|cff999999Respawn ist für Forever nicht bestätigt – das Addon misst mit.|r"
    win.stats:SetText(table.concat(lines, "\n"))
end

function SaurierAlarm_Toggle()
    if not win then build() end
    win:SetShown(not win:IsShown())
    SaurierAlarm_Refresh()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    db()
    if WorldMapFrame then
        WorldMapFrame:HookScript("OnShow", function() C_Timer.After(0.05, drawMap) end)
        if WorldMapFrame.OnMapChanged then hooksecurefunc(WorldMapFrame, "OnMapChanged", function() C_Timer.After(0.05, drawMap) end) end
    end
    C_Timer.NewTicker(5, function() if WorldMapFrame and WorldMapFrame:IsShown() then pcall(drawMap) end end)
    if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon then
        AddonCompartmentFrame:RegisterAddon({
            text = "Saurier-Alarm",
            icon = "Interface\\Icons\\Ability_Hunter_Pet_Raptor",
            notCheckable = true,
            func = function() SaurierAlarm_Toggle() end,
        })
    end
end)
