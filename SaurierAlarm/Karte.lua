-- Saurier-Alarm: Spawn-Karte, Respawn-Messung, Einstellungsfenster (Ben 03.12.)
--
-- Sichtungen: Jeder Saurier zählt genau einmal (Kennung = GUID, bleibt bis zum
--   Respawn gleich). Gespeichert werden Zone, Koordinaten, erste und letzte
--   Uhrzeit und die Art. Die Position ist deine eigene im Moment der Sichtung
--   (die eines Gegners gibt das Spiel nicht heraus) – kommst du ihm später
--   näher (Maus drüber, Ziel, Nahkampf), rückt der Punkt an die genauere Stelle.
-- Weltkarte (Krater von Un'Goro):
--   · die sieben Gebiete aus dem Farm-Guide und der Rundweg im Uhrzeigersinn
--   · Spawn-Punkte: nahe Sichtungen werden zu einem Punkt zusammengefasst –
--     je größer, desto öfter; Zahl = Anzahl Tiere; Tooltip mit den Zeiten
--   · Zeitraum umschaltbar: 30 Min. / Heute / Alles
-- Minikarte: dieselben Punkte klein (rund und eckig, auch drehend).
-- Fremdkills: Graue Leiche, die nicht deine ist = jemand anderes jagt dort.
-- Respawn: Für WoW Forever gibt es keine bestätigten Zeiten. Das Addon misst
--   selbst: Kill (eigener oder fremder) in einem Gebiet → nächstes neues Tier
--   dort = eine Messung.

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
-- Trockenroute (Ben 03.12.): Rundweg im Uhrzeigersinn, der nirgends durchs
-- Wasser geht (kein Absitzen). Berechnet aus Shortest Paths eigenen Navigations-
-- daten: alle Reihenfolgen der sieben Gebiete durchprobiert, zuerst möglichst
-- wenig Wasser, dann Abstand zum Ufer, dann kurz. Die Zwischenpunkte stehen
-- nur dort, wo Shortest Path sonst durchs Wasser abkürzen würde – geprüft auch
-- mit um 8 m versetzten Start- und Zielpunkten. Der alte Ring ging an vier
-- Stellen durchs Wasser, dieser an keiner (rund 5,7 km statt 7,7 km).
local DRY = {
    order = { 1, 6, 5, 4, 7, 3, 2 },   -- West → Nordost → Ost → Südost → Mitte → Süd → Südwest
    -- trockener Haltepunkt je Gebiet (nahe der Gebietsmitte)
    anchor = {
        [1] = { 34.5, 36.1 }, [2] = { 39.9, 60.0 }, [3] = { 51.9, 65.5 }, [4] = { 65.9, 57.4 },
        [5] = { 74.5, 42.9 }, [6] = { 65.9, 28.4 }, [7] = { 56.5, 41.9 },
    },
    -- Zwischenpunkte von Gebiet a nach b (ohne b selbst)
    via = {
        ["1-6"] = { { 32.4, 24.2 } },
        ["6-1"] = { { 48.5, 21.9 }, { 31.1, 24.5 } },
        ["6-5"] = {},
        ["5-6"] = {},
        ["5-4"] = { { 73.7, 62.9 } },
        ["4-5"] = { { 70.0, 59.4 }, { 72.2, 61.6 }, { 73.5, 63.6 }, { 74.3, 62.3 } },
        ["4-7"] = { { 63.1, 57.7 }, { 60.1, 50.6 } },
        ["7-4"] = { { 66.4, 59.0 } },
        ["7-3"] = {}, ["3-7"] = {}, ["3-2"] = {}, ["2-3"] = {}, ["2-1"] = {}, ["1-2"] = {},
    },
}
-- Linienzug des Rundwegs für die Karte (Gebiet, Zwischenpunkte, nächstes Gebiet …)
local LOOPLINE = {}
for k = 1, #DRY.order do
    local a, b = DRY.order[k], DRY.order[k % #DRY.order + 1]
    LOOPLINE[#LOOPLINE + 1] = DRY.anchor[a]
    for _, v in ipairs(DRY.via[a .. "-" .. b] or {}) do LOOPLINE[#LOOPLINE + 1] = v end
end
LOOPLINE[#LOOPLINE + 1] = DRY.anchor[DRY.order[1]]
local KINDS = { [6498] = "Teufelssaurier", [6499] = "Eisenhaut-Teufelssaurier",
    [6500] = "Tyrannischer Teufelssaurier", [6584] = "König Mosh" }
local MAXENTRIES = 2000
local CLUSTER = 2.5          -- Sichtungen näher als 2,5 % der Karte = eine Stelle
local ZEITEN = { { "30m", "30 Min." }, { "heute", "Heute" }, { "alle", "Alles" } }

local byGuid = {}            -- [guid] = Eintrag (wird beim Laden aufgebaut)
local migrated

local function db()
    SaurierAlarmDB = SaurierAlarmDB or {}
    local d = SaurierAlarmDB
    d.spawns = d.spawns or {}      -- { g, m, x, y, p, t1, t2, id, a, k, f }
    d.resp = d.resp or {}          -- [Gebiet] = { Messungen in Sekunden }
    d.lastKill = d.lastKill or {}  -- [Gebiet] = Zeitpunkt (time())
    d.zeit = d.zeit or "alle"
    if not migrated then
        migrated = true
        -- alte Sichtungen (0.2.0) übernehmen: ohne Kennung, ungenau
        if d.sight then
            for _, s in ipairs(d.sight) do
                table.insert(d.spawns, { m = UNGORO, x = s.x, y = s.y, p = 45, t1 = s.t, t2 = s.t, id = s.id, a = s.a })
            end
            table.sort(d.spawns, function(a, b) return (a.t1 or 0) < (b.t1 or 0) end)
            d.sight = nil
        end
        wipe(byGuid)
        for _, e in ipairs(d.spawns) do if e.g then byGuid[e.g] = e end end
    end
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

-- wie weit ist der Saurier ungefähr weg (Meter)? kleiner = genauer
local function precision(unit)
    if unit then
        local ok, r = pcall(CheckInteractDistance, unit, 3)
        if ok and r then return 10 end
        ok, r = pcall(CheckInteractDistance, unit, 4)
        if ok and r then return 28 end
        if unit == "target" or unit == "mouseover" then return 35 end
    end
    return 45
end

local function zeitLabel(z)
    for _, v in ipairs(ZEITEN) do if v[1] == z then return v[2] end end
    return "Alles"
end

-- Beginn des gewählten Zeitraums (time())
local function cutoff(z)
    local now = time()
    if z == "30m" then return now - 1800 end
    if z == "heute" then
        local t = date("*t", now)
        return now - (t.hour * 3600 + t.min * 60 + t.sec)
    end
    return 0
end

-- ohne GUID: dasselbe Tier, wenn gleiche Art in der Nähe und eben erst gesehen
local function findNear(id, x, y, now)
    local d = db()
    for j = #d.spawns, 1, -1 do
        local e = d.spawns[j]
        if now - (e.t2 or 0) > 120 then break end
        if e.id == id and (e.x - x) ^ 2 + (e.y - y) ^ 2 < 9 then return e end
    end
end

local function measureRespawn(d, a, now)
    local k = d.lastKill[a]
    if k and now - k > 60 and now - k < 3 * 3600 then
        d.resp[a] = d.resp[a] or {}
        table.insert(d.resp[a], now - k)
        while #d.resp[a] > 20 do table.remove(d.resp[a], 1) end
        d.lastKill[a] = nil
    end
end

local function addEntry(d, e)
    table.insert(d.spawns, e)
    if e.g then byGuid[e.g] = e end
    while #d.spawns > MAXENTRIES do
        local old = table.remove(d.spawns, 1)
        if old.g and byGuid[old.g] == old then byGuid[old.g] = nil end
    end
end

-- vom Alarm aufgerufen: "seen", "kill" (eigener) oder "fremd" (Leiche eines anderen)
function SaurierAlarm_Note(what, id, guid, unit)
    local x, y = playerXY()
    if not x then return end
    local d = db()
    local now = time()
    local e = (guid and byGuid[guid]) or (not guid and findNear(id, x, y, now)) or nil
    local changed = false
    if what == "seen" then
        local p = precision(unit)
        if e then
            e.t2 = now
            if p < (e.p or 99) then
                e.x, e.y, e.p, e.a = x, y, p, areaOf(x, y)
                changed = true
            end
        else
            local a = areaOf(x, y)
            addEntry(d, { g = guid, m = UNGORO, x = x, y = y, p = p, t1 = now, t2 = now, id = id, a = a })
            measureRespawn(d, a, now)
            changed = true
        end
    elseif what == "kill" or what == "fremd" then
        if not e then
            local a = areaOf(x, y)
            e = { g = guid, m = UNGORO, x = x, y = y, p = precision(unit), t1 = now, t2 = now, id = id, a = a }
            addEntry(d, e)
        end
        e.k = now
        e.f = (what == "fremd") or nil
        -- Kill-Zeit: bei Fremdkills nur ungefähr (Leiche gefunden), nie eine neuere überschreiben
        if not d.lastKill[e.a] or d.lastKill[e.a] < now then d.lastKill[e.a] = now end
        if what == "kill" then d.kills = (d.kills or 0) + 1 else d.fremd = (d.fremd or 0) + 1 end
        changed = true
    end
    if changed and SaurierAlarm_Refresh then pcall(SaurierAlarm_Refresh) end
end

local function avg(t)
    if not t or #t == 0 then return end
    local s = 0
    for _, v in ipairs(t) do s = s + v end
    return s / #t
end

local function ago(t)
    local m = math.floor((time() - t) / 60)
    if m < 1 then return "gerade eben" end
    if m < 120 then return ("vor %d Min."):format(m) end
    if m < 48 * 60 then return ("vor %d Std."):format(math.floor(m / 60)) end
    return date("%d.%m. %H:%M", t)
end

-- Sichtungen des Zeitraums zu Stellen zusammenfassen
local cache, cacheAt
local function clusters()
    if cache and cacheAt and GetTime() - cacheAt < 5 then return cache end
    local d = db()
    local from = cutoff(d.zeit)
    local list = {}
    local r2 = CLUSTER * CLUSTER
    for _, e in ipairs(d.spawns) do
        if (e.t2 or 0) >= from and (e.m or UNGORO) == UNGORO then
            local c
            for _, cc in ipairs(list) do
                if (cc.x - e.x) ^ 2 + (cc.y - e.y) ^ 2 < r2 then c = cc break end
            end
            if c then
                c.n = c.n + 1
                c.sx, c.sy = c.sx + e.x, c.sy + e.y
                c.x, c.y = c.sx / c.n, c.sy / c.n
                if e.t2 > c.last then c.last = e.t2 end
                if e.f then c.fremd = c.fremd + 1 end
                table.insert(c.items, e)
            else
                list[#list + 1] = { x = e.x, y = e.y, sx = e.x, sy = e.y, n = 1, last = e.t2,
                    fremd = e.f and 1 or 0, items = { e } }
            end
        end
    end
    table.sort(list, function(a, b) return a.n > b.n end)
    cache, cacheAt = list, GetTime()
    return list
end

local function pinTooltip(owner, c)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local a = AREAS[areaOf(c.x, c.y)]
    GameTooltip:AddLine(("Saurier-Stelle (%s)"):format(a and a[1] or "?"), 1, 0.45, 0.3)
    GameTooltip:AddLine(("%d Tier%s · zuletzt %s"):format(c.n, c.n == 1 and "" or "e", ago(c.last)), 1, 1, 1)
    if c.fremd > 0 then GameTooltip:AddLine(("davon %d von anderen erlegt"):format(c.fremd), 1, 0.6, 0.6) end
    local shown = 0
    for j = #c.items, 1, -1 do
        local e = c.items[j]
        shown = shown + 1
        if shown > 8 then GameTooltip:AddLine(("… und %d weitere"):format(#c.items - 8), 0.6, 0.6, 0.6) break end
        local kind = KINDS[e.id] or "Teufelssaurier"
        local tag = e.f and " |cffff7777(Fremdkill)|r" or (e.k and " |cff88ff88(erlegt)|r" or "")
        GameTooltip:AddDoubleLine(date("%d.%m. %H:%M", e.t1), kind .. tag, 0.8, 0.8, 0.8, 0.9, 0.9, 0.9)
    end
    GameTooltip:AddLine(("%.1f, %.1f"):format(c.x, c.y), 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

-- Farbe nach Alter des letzten Tiers: frisch = kräftig rot, alt = blass orange
local function pinColor(c)
    local age = time() - c.last
    if age < 1800 then return 1, 0.15, 0.1, 1 end
    if age < 6 * 3600 then return 1, 0.4, 0.15, 0.85 end
    return 1, 0.65, 0.3, 0.6
end

local function makePin(parent, big)
    local f = CreateFrame("Frame", nil, parent)
    f.tex = f:CreateTexture(nil, "OVERLAY")
    f.tex:SetAllPoints()
    f.tex:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
    f.ring = f:CreateTexture(nil, "OVERLAY", nil, 1)
    f.ring:SetPoint("TOPLEFT", -1, 1); f.ring:SetPoint("BOTTOMRIGHT", 1, -1)
    f.ring:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
    f.ring:SetVertexColor(0, 0, 0, 0.6)
    f.ring:SetDrawLayer("OVERLAY", -1)
    if big then
        f.num = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        f.num:SetPoint("CENTER")
    end
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(self) if self.c then pinTooltip(self, self.c) end end)
    f:SetScript("OnLeave", GameTooltip_Hide)
    return f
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
        overlay.areas, overlay.pins, overlay.lines = {}, {}, {}
        overlay.info = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        overlay.info:SetPoint("TOPLEFT", 16, -16)
    end
    local show = WorldMapFrame:IsShown() and WorldMapFrame:GetMapID() == UNGORO
    overlay:SetShown(show)
    if not show then return end
    local W, H = cv:GetWidth(), cv:GetHeight()
    local d = db()
    local list = clusters()
    -- Gebiete
    for i, a in ipairs(AREAS) do
        local f = overlay.areas[i]
        if not f then
            f = CreateFrame("Frame", nil, overlay, "BackdropTemplate")
            f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
            f:SetBackdropColor(1, 0.3, 0.15, 0.08)
            f:SetBackdropBorderColor(1, 0.4, 0.2, 0.5)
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
        for j = #d.spawns, 1, -1 do if d.spawns[j].a == i then last = d.spawns[j].t2 break end end
        local parts = { a[1] }
        if last then parts[#parts + 1] = ago(last) end
        if r then parts[#parts + 1] = ("Respawn ~%d Min."):format(math.floor(r / 60 + 0.5)) end
        f.label:SetText("|cffff8855" .. table.concat(parts, " · ") .. "|r")
        f:Show()
    end
    -- Rundweg (Trockenroute)
    for k = 1, #LOOPLINE - 1 do
        local l = overlay.lines[k]
        if not l then
            l = overlay:CreateLine(nil, "ARTWORK")
            l:SetThickness(3)
            l:SetColorTexture(1, 0.85, 0.3, 0.45)
            overlay.lines[k] = l
        end
        local a, b = LOOPLINE[k], LOOPLINE[k + 1]
        l:SetStartPoint("TOPLEFT", overlay, a[1] / 100 * W, -a[2] / 100 * H)
        l:SetEndPoint("TOPLEFT", overlay, b[1] / 100 * W, -b[2] / 100 * H)
        l:Show()
    end
    -- Spawn-Punkte
    local tiere = 0
    for i, c in ipairs(list) do
        tiere = tiere + c.n
        local p = overlay.pins[i]
        if not p then p = makePin(overlay, true); overlay.pins[i] = p end
        p.c = c
        local size = 12 + math.min(c.n, 12) * 2
        p:SetSize(size, size)
        p:ClearAllPoints()
        p:SetPoint("CENTER", overlay, "TOPLEFT", c.x / 100 * W, -c.y / 100 * H)
        p.tex:SetVertexColor(pinColor(c))
        p.num:SetText(c.n > 1 and c.n or "")
        p:Show()
    end
    for j = #list + 1, #overlay.pins do overlay.pins[j]:Hide(); overlay.pins[j].c = nil end
    overlay.info:SetText(("|cffff7755Saurier-Spawns · %s:|r %d Tiere an %d Stellen"):format(zeitLabel(d.zeit), tiere, #list))
end

function SaurierAlarm_OpenMap()
    if not WorldMapFrame then return end
    if not WorldMapFrame:IsShown() then ToggleWorldMap() end
    WorldMapFrame:SetMapID(UNGORO)
    C_Timer.After(0.1, drawMap)
end

---------------------------------------------------------------------------
-- Minikarte
---------------------------------------------------------------------------
local miniPins = {}
local zoneW, zoneH
-- Größe von Un'Goro in Metern (Yards); Ersatzwerte, falls die Abfrage fehlt
local function zoneSize()
    if zoneW then return zoneW, zoneH end
    zoneW, zoneH = 3700, 2466.67
    if C_Map.GetWorldPosFromMapPos and CreateVector2D then
        local ok1, _, tl = pcall(C_Map.GetWorldPosFromMapPos, UNGORO, CreateVector2D(0, 0))
        local ok2, _, br = pcall(C_Map.GetWorldPosFromMapPos, UNGORO, CreateVector2D(1, 1))
        if ok1 and ok2 and tl and br then
            local tx, ty = tl:GetXY()
            local bx, by = br:GetXY()
            -- Welt-X zeigt nach Norden, Welt-Y nach Westen
            local w, h = math.abs(ty - by), math.abs(tx - bx)
            if w > 500 and h > 500 then zoneW, zoneH = w, h end
        end
    end
    return zoneW, zoneH
end

-- Sichtradius der Minikarte in Metern (Durchmesser je Zoomstufe, draußen)
local DIAM = { [0] = 466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 3, 200, 133 + 1 / 3 }
local function viewRadius()
    if C_Minimap and C_Minimap.GetViewRadius then
        local ok, r = pcall(C_Minimap.GetViewRadius)
        if ok and r and r > 0 then return r end
    end
    return (DIAM[Minimap:GetZoom()] or DIAM[0]) / 2
end

local function hideMini()
    for _, p in ipairs(miniPins) do p:Hide() end
end

local function drawMini()
    local d = SaurierAlarmDB
    if not (d and Minimap and Minimap:IsVisible()) or d.mini == false then hideMini() return end
    local px, py = playerXY()
    if not px then hideMini() return end
    local W, H = zoneSize()
    local radius = viewRadius()
    local half = Minimap:GetWidth() / 2
    local scale = half / radius
    local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
    local rotate = GetCVar("rotateMinimap") == "1"
    local facing = rotate and GetPlayerFacing and GetPlayerFacing() or nil
    local sinF, cosF = 0, 1
    if facing then sinF, cosF = math.sin(facing), math.cos(facing) end
    local n = 0
    for _, c in ipairs(clusters()) do
        local east = (c.x - px) / 100 * W
        local north = -(c.y - py) / 100 * H
        if facing then
            -- Blickrichtung zeigt nach oben
            east, north = east * cosF + north * sinF, -east * sinF + north * cosF
        end
        local inside
        if square then inside = math.abs(east) <= radius and math.abs(north) <= radius
        else inside = east * east + north * north <= radius * radius end
        if inside then
            n = n + 1
            local p = miniPins[n]
            if not p then
                p = makePin(Minimap, false)
                p:SetFrameLevel(Minimap:GetFrameLevel() + 5)
                miniPins[n] = p
            end
            p.c = c
            local size = 7 + math.min(c.n, 6)
            p:SetSize(size, size)
            p:ClearAllPoints()
            p:SetPoint("CENTER", Minimap, "CENTER", east * scale, north * scale)
            p.tex:SetVertexColor(pinColor(c))
            p:Show()
        end
    end
    for j = n + 1, #miniPins do miniPins[j]:Hide() end
end

---------------------------------------------------------------------------
-- Laufrouten über Shortest Path (Ben 03.12.)
---------------------------------------------------------------------------
local function spAPI()
    local g = rawget(_G, "ShortestPathForever")
    local api = type(g) == "table" and g.API
    if type(api) == "table" and type(api.NavigateRoute) == "function" then return api end
    print("|cffff5533Saurier-Alarm|r: Shortest Path ist nicht geladen – Route geht nur damit.")
end

local function startRoute(api, list, text, opts)
    local ok, started = pcall(api.NavigateRoute, "SaurierAlarm", list, opts)
    if ok and started then
        print("|cffff5533Saurier-Alarm|r: " .. text)
    else
        print("|cffff5533Saurier-Alarm|r: Shortest Path hat die Route nicht angenommen (im Kampf?).")
    end
end

-- Trockenroute (Standard): fester Ring ohne Wasser, ab dem nächstgelegenen
-- Gebiet einmal ganz herum. Gebiete, in denen gerade erst ein Saurier fiel,
-- bleiben in der Reihe (sonst entstünden neue Wege übers Wasser) – ihr Halt
-- sagt nur „eben geleert, durchreiten“.
local function dryRoute()
    local api = spAPI()
    if not api then return end
    local d = db()
    local x, y = playerXY()
    local si = 1
    if x then
        local bd
        for k, a in ipairs(DRY.order) do
            local p = DRY.anchor[a]
            local dd = (p[1] - x) ^ 2 + (p[2] - y) ^ 2
            if not bd or dd < bd then si, bd = k, dd end
        end
    end
    local now = time()
    local n = #DRY.order
    local list = {}
    for k = 0, n do   -- zurück zum Start schließt den Ring
        local a = DRY.order[(si - 1 + k) % n + 1]
        if k > 0 then
            local prev = DRY.order[(si - 2 + k) % n + 1]
            for _, v in ipairs(DRY.via[prev .. "-" .. a] or {}) do
                list[#list + 1] = { map = UNGORO, x = v[1] / 100, y = v[2] / 100, radius = 20,
                    title = "Weg (trocken)", tooltip = "Zwischenpunkt, damit der Weg nicht durchs Wasser geht" }
            end
        end
        local p, ar = DRY.anchor[a], AREAS[a]
        local wait = avg(d.resp[a]) or 600
        local fresh = d.lastKill[a] and now - d.lastKill[a] < wait
        list[#list + 1] = { map = UNGORO, x = p[1] / 100, y = p[2] / 100, radius = 30,
            title = "Saurier: " .. ar[1] .. (fresh and " (eben geleert)" or ""),
            tooltip = "Teufelssaurier-Gebiet " .. ar[1] .. (fresh and " – hier fiel gerade einer, durchreiten" or "") }
    end
    startRoute(api, list, ("Trockenroute gestartet – Ring ab %s, %d Halte, ohne Wasser."):format(AREAS[DRY.order[si]][1], #list))
end

-- Schnelle Route (alt): Ring im Uhrzeigersinn ab dem nächsten Gebiet, gerade
-- geleerte Gebiete (kürzer als der gemessene Respawn, sonst 10 Min.) ans Ende.
-- Kann durchs Wasser gehen.
local RING = { 1, 6, 7, 5, 4, 3, 2 }   -- West, Nordost, Mitte, Ost, Südost, Süd, Südwest
local function fastRoute()
    local api = spAPI()
    if not api then return end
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
    startRoute(api, list, ("Schnelle Route gestartet – %d Gebiete ab %s (kann durchs Wasser gehen)."):format(#list, AREAS[fresh[1]][1]))
end

-- mode "schnell" = alte Route, sonst Trockenroute
function SaurierAlarm_Route(mode)
    if mode == "schnell" then fastRoute() else dryRoute() end
end

---------------------------------------------------------------------------
-- Zeitraum und Löschen
---------------------------------------------------------------------------
function SaurierAlarm_NextZeit()
    local d = db()
    local i = 1
    for k, v in ipairs(ZEITEN) do if v[1] == d.zeit then i = k end end
    d.zeit = ZEITEN[i % #ZEITEN + 1][1]
    cache = nil
    SaurierAlarm_Refresh()
    return zeitLabel(d.zeit)
end

local function loeschen()
    local d = db()
    if d.zeit == "alle" then
        wipe(d.spawns); wipe(byGuid)
        d.resp, d.lastKill, d.kills, d.fremd = {}, {}, 0, 0
    else
        local from = cutoff(d.zeit)
        for j = #d.spawns, 1, -1 do
            local e = d.spawns[j]
            if (e.t2 or 0) >= from then
                table.remove(d.spawns, j)
                if e.g and byGuid[e.g] == e then byGuid[e.g] = nil end
            end
        end
    end
    cache = nil
    SaurierAlarm_Refresh()
end

StaticPopupDialogs["SAURIERALARM_LOESCHEN"] = {
    text = "Saurier-Sichtungen löschen (Zeitraum: %s)?",
    button1 = YES or "Ja",
    button2 = NO or "Nein",
    OnAccept = loeschen,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

---------------------------------------------------------------------------
-- Einstellungsfenster (/saurier oder Addon-Liste an der Minimap)
---------------------------------------------------------------------------
local win
local function check(parent, y, label, get, set)
    local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    c:SetPoint("TOPLEFT", 14, y)
    c.text = c.text or c.Text
    if c.text then c.text:SetText(label) end
    c:SetScript("OnClick", function(self) set(self:GetChecked()); SaurierAlarm_Refresh() end)
    c.get = get
    return c
end

local function build()
    win = CreateFrame("Frame", "SaurierAlarmFenster", UIParent, "BackdropTemplate")
    win:SetSize(340, 400)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
    win:SetBackdropColor(0.08, 0.04, 0.03, 0.95)
    win:SetBackdropBorderColor(1, 0.35, 0.2, 1)
    win:SetMovable(true); win:EnableMouse(true); win:RegisterForDrag("LeftButton")
    win:SetClampedToScreen(true)
    win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing)
    tinsert(UISpecialFrames, "SaurierAlarmFenster")
    local t = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", 14, -12); t:SetText("Saurier-Alarm"); t:SetTextColor(1, 0.4, 0.25)
    local x = CreateFrame("Button", nil, win, "UIPanelCloseButton"); x:SetPoint("TOPRIGHT", -4, -4)
    local d = db()
    win.checks = {
        check(win, -40, "Alarm an (nur im Krater von Un'Goro)", function() return d.on ~= false end, function(v) d.on = v end),
        check(win, -66, "Warnton", function() return d.sound ~= false end, function(v) d.sound = v end),
        check(win, -92, "Totenkopf auf den Saurier setzen", function() return d.mark ~= false end, function(v) d.mark = v end),
        check(win, -118, "Spawn-Punkte auf der Minikarte", function() return d.mini ~= false end, function(v) d.mini = v end),
    }
    local zl = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    zl:SetPoint("TOPLEFT", 18, -158); zl:SetText("Punkte zeigen:")
    win.zeit = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    win.zeit:SetSize(110, 22); win.zeit:SetPoint("LEFT", zl, "RIGHT", 10, 0)
    win.zeit:SetScript("OnClick", function() SaurierAlarm_NextZeit() end)
    win.stats = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    win.stats:SetPoint("TOPLEFT", 16, -186); win.stats:SetWidth(310); win.stats:SetJustifyH("LEFT")
    local function btn(text, xo, fn)
        local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
        b:SetSize(76, 24); b:SetPoint("BOTTOMLEFT", xo, 14); b:SetText(text); b:SetScript("OnClick", fn)
    end
    btn("Route", 12, function() SaurierAlarm_Route(IsShiftKeyDown() and "schnell" or nil) end)
    btn("Karte", 92, function() SaurierAlarm_OpenMap() end)
    btn("Probe", 172, function() SaurierAlarm_Test() end)
    btn("Löschen", 252, function() StaticPopup_Show("SAURIERALARM_LOESCHEN", zeitLabel(db().zeit)) end)
    win:Hide()
end

function SaurierAlarm_Refresh()
    cache = nil
    if overlay and overlay:IsShown() then drawMap() end
    drawMini()
    if not (win and win:IsShown()) then return end
    local d = db()
    for _, c in ipairs(win.checks) do c:SetChecked(c.get()) end
    win.zeit:SetText(zeitLabel(d.zeit))
    local list = clusters()
    local tiere = 0
    for _, c in ipairs(list) do tiere = tiere + c.n end
    local lines = {
        ("Tiere im Zeitraum: %d an %d Stellen"):format(tiere, #list),
        ("Gesamt gespeichert: %d · Kills: %d · Fremdkills: %d"):format(#d.spawns, d.kills or 0, d.fremd or 0),
        " ", "Beste Stellen:",
    }
    if #list == 0 then lines[#lines + 1] = "  noch keine Sichtung" end
    for i = 1, math.min(3, #list) do
        local c = list[i]
        lines[#lines + 1] = ("  %s (%.0f, %.0f): %d× · zuletzt %s"):format(AREAS[areaOf(c.x, c.y)][1], c.x, c.y, c.n, ago(c.last))
    end
    lines[#lines + 1] = " "
    lines[#lines + 1] = "Respawn je Gebiet (eigene Messungen):"
    for i, a in ipairs(AREAS) do
        local r = avg(d.resp[i])
        lines[#lines + 1] = ("  %s: %s"):format(a[1], r and ("~%d Min. (%d×)"):format(math.floor(r / 60 + 0.5), #d.resp[i]) or "noch keine Messung")
    end
    lines[#lines + 1] = " "
    lines[#lines + 1] = "|cff999999Route = Ring ohne Wasser · Umschalt-Klick = schnelle Route|r"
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
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:SetScript("OnEvent", function(_, e)
    if e == "ZONE_CHANGED_NEW_AREA" then pcall(drawMini) return end
    db()
    if WorldMapFrame then
        WorldMapFrame:HookScript("OnShow", function() C_Timer.After(0.05, drawMap) end)
        if WorldMapFrame.OnMapChanged then hooksecurefunc(WorldMapFrame, "OnMapChanged", function() C_Timer.After(0.05, drawMap) end) end
    end
    C_Timer.NewTicker(5, function() if WorldMapFrame and WorldMapFrame:IsShown() then pcall(drawMap) end end)
    -- Minikarte: 10× pro Sekunde nachführen, aber nur in Un'Goro
    local acc = 0
    ev:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.1 then return end
        acc = 0
        pcall(drawMini)
    end)
    if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon then
        AddonCompartmentFrame:RegisterAddon({
            text = "Saurier-Alarm",
            icon = "Interface\\Icons\\Ability_Hunter_Pet_Raptor",
            notCheckable = true,
            func = function() SaurierAlarm_Toggle() end,
        })
    end
end)
