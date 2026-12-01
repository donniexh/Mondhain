-- Mondhain – Questpunkte auf Weltkarte und Minimap (Ben 27.11. 16:45)
--
-- Daten: Questies Datenbank (LibQuestieDB, öffentliche Schnittstelle) – Mondhain
-- kopiert nichts, ohne QuestieDB bleibt diese Anzeige einfach aus.
-- Zeichnen: Mondhain selbst; Questies eigene Kartensymbole werden dafür
-- ausgeschaltet (und beim Abschalten wiederhergestellt).
--
-- Was gezeichnet wird:
--  · Gebiete: wo die Mobs/Objekte eines offenen Questziels stehen (getönte Flächen)
--  · Spawnpunkte: jeder einzelne Platz als Punkt (Standard aus)
--  · Questgeber: ! für annehmbare Quests (aus Questies Verfügbarkeitsliste), ? zum Abgeben
-- Schalter: Knopf an der Weltkarte, Knopf an der Minimap, Details unter Optionen → Quests.

local _, ns = ...
local mod = ns.NewModule("QuestMap")
ns.QuestMap = mod

local MEDIA = "Interface\\AddOns\\Mondhain\\media\\"
local SOFT = MEDIA .. "punkt"
local DOT = "Interface\\Buttons\\WHITE8x8"
local ICON_AVAIL = "Interface\\GossipFrame\\AvailableQuestIcon"
local ICON_TURNIN = "Interface\\GossipFrame\\ActiveQuestIcon"
local db

-- Farben je Quest (gut unterscheidbar auf der Karte)
local HUES = {
    { 1.00, 0.55, 0.15 }, { 0.30, 0.80, 1.00 }, { 0.65, 1.00, 0.30 }, { 1.00, 0.35, 0.55 },
    { 0.85, 0.55, 1.00 }, { 1.00, 0.90, 0.30 }, { 0.30, 1.00, 0.80 }, { 1.00, 0.45, 0.30 },
}

---------------------------------------------------------------------------
-- Datenbank (QuestieDB)
---------------------------------------------------------------------------
local L                             -- LibQuestieDB
local areaToMap
local function dbReady()
    if L and areaToMap then return true end
    local lib = rawget(_G, "LibQuestieDB")
    if not (lib and _G.QuestDB and _G.NpcDB and _G.ItemDB and _G.ObjectDB) then return false end
    -- Zonen: AreaID → UiMapID (Questies Zonentabelle, als Lua-Text abgelegt)
    -- 30.11.: WoW hat Lua 5.1 – load() nimmt dort keinen Text, nur loadstring()
    local map
    local ok, z = pcall(function() return lib.Support.Get("ZoneDB").private.areaIdToUiMapId end)
    if ok and type(z) == "string" then
        local compile = loadstring or load
        local okC, f = pcall(compile, z)
        if okC and type(f) == "function" then
            local ok2, t = pcall(f)
            if ok2 and type(t) == "table" then map = t end
        end
    elseif ok and type(z) == "table" then
        map = z
    end
    areaToMap = map or {}
    L = lib
    return true
end
mod.DBReady = dbReady
function mod.ZoneCount() local n = 0 for _ in pairs(areaToMap or {}) do n = n + 1 end return n end

local function get(entity, id, field)
    local ok, v = pcall(entity.Get, id, field)
    if ok then return v end
end

-- Spawns { [AreaID] = { {x,y}, … } } → { [UiMapID] = { {x,y (0–1)}, … } }
local function spawnsByMap(spawns)
    local out = {}
    if type(spawns) ~= "table" then return out end
    for area, list in pairs(spawns) do
        local map = areaToMap[area]
        if map and map > 0 and type(list) == "table" then
            local t = out[map] or {}
            out[map] = t
            for _, p in ipairs(list) do
                local x, y = p[1], p[2]
                if type(x) == "number" and type(y) == "number" and x >= 0 and y >= 0 then
                    -- Questie-Daten sind Classic-Koordinaten; Forever hat einzelne Karten
                    -- neu vermessen (Mulgore, Östliche Pestländer, Rotkamm, Sturmwind)
                    if L.EraToForever then
                        local ok, fx, fy = pcall(L.EraToForever, area, x, y)
                        if ok and fx then x, y = fx, fy end
                    end
                    t[#t + 1] = { x / 100, y / 100 }
                end
            end
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Was ist offen? → Ziele mit Spawnpunkten
---------------------------------------------------------------------------
local function logQuests()
    local list = {}
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries) then return list end
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.questID and info.questID > 0 then
            local complete = C_QuestLog.IsComplete and C_QuestLog.IsComplete(info.questID)
            list[#list + 1] = { id = info.questID, title = info.title, complete = complete and true or false }
        end
    end
    return list
end

local function objectiveDone(qid, name)
    if not (C_QuestLog.GetQuestObjectives and name) then return false end
    local objs = C_QuestLog.GetQuestObjectives(qid) or {}
    for _, o in ipairs(objs) do
        if type(o.text) == "string" and o.text:find(name, 1, true) then return o.finished and true or false, o.text end
    end
    return false
end
local function objectiveText(qid, name)
    local _, t = objectiveDone(qid, name)
    return t
end

-- 30.11. Levelplan: annehmbare Quests (Questie rechnet Stufe, Volk, Vorquests …)
-- → { { id, title, level, spots = { { map, x, y, who, key }, … } }, … }
function mod.AvailableQuests()
    if not dbReady() or not _G.QuestieLoader then return nil end
    local ok, AQ = pcall(QuestieLoader.ImportModule, QuestieLoader, "AvailableQuests")
    local avail = ok and AQ and AQ.__availableQuests
    if type(avail) ~= "table" then return {} end
    local out = {}
    for qid in pairs(avail) do
        local st = get(QuestDB, qid, "startedBy")
        if type(st) == "table" then
            local spots = {}
            for g, kind in pairs({ [1] = "npc", [2] = "obj" }) do
                for _, id in ipairs(st[g] or {}) do
                    local ent = kind == "npc" and NpcDB or ObjectDB
                    local who = get(ent, id, "name")
                    for map, pts in pairs(spawnsByMap(get(ent, id, "spawns"))) do
                        for _, p in ipairs(pts) do
                            spots[#spots + 1] = { map = map, x = p[1], y = p[2], who = who, key = kind .. id }
                        end
                    end
                end
            end
            if #spots > 0 then
                out[#out + 1] = { id = qid, title = get(QuestDB, qid, "name") or ("Quest " .. qid),
                    level = get(QuestDB, qid, "questLevel"), spots = spots }
            end
        end
    end
    return out
end

-- 30.11. Rundreise: Abgabeorte einer Quest → { { map, x, y (0–1), who, npc }, … }
function mod.TurnInSpots(qid)
    if not dbReady() then return nil end
    local out = {}
    local fin = get(QuestDB, qid, "finishedBy")
    if type(fin) ~= "table" then return out end
    for g, kind in pairs({ [1] = "npc", [2] = "obj" }) do
        for _, id in ipairs(fin[g] or {}) do
            local ent = kind == "npc" and NpcDB or ObjectDB
            local who = get(ent, id, "name")
            for map, pts in pairs(spawnsByMap(get(ent, id, "spawns"))) do
                for _, p in ipairs(pts) do
                    out[#out + 1] = { map = map, x = p[1], y = p[2], who = who, key = kind .. id }
                end
            end
        end
    end
    return out
end

-- liefert targets = { { kind, id, name, qid, qtitle, text, color, maps = {[map]={pts}} } }
-- und givers = { { kind = "avail"/"turnin", qid, title, level, maps } }
local function collect()
    local targets, givers = {}, {}
    local hue = 0
    local qcolor = {}
    local function colorFor(qid)
        if not qcolor[qid] then hue = hue % #HUES + 1; qcolor[qid] = HUES[hue] end
        return qcolor[qid]
    end
    local function addTarget(kind, id, q, itemName)
        local ent = kind == "npc" and NpcDB or ObjectDB
        local name = get(ent, id, "name")
        local maps = spawnsByMap(get(ent, id, "spawns"))
        if not next(maps) then return end
        targets[#targets + 1] = {
            kind = kind, id = id, name = name, qid = q.id, qtitle = q.title,
            text = objectiveText(q.id, itemName or name) or itemName or name,
            color = colorFor(q.id), maps = maps,
        }
    end
    for _, q in ipairs(logQuests()) do
        if q.complete then
            local fin = get(QuestDB, q.id, "finishedBy")
            if type(fin) == "table" then
                for g, kind in pairs({ [1] = "npc", [2] = "obj" }) do
                    for _, id in ipairs(fin[g] or {}) do
                        local ent = kind == "npc" and NpcDB or ObjectDB
                        local maps = spawnsByMap(get(ent, id, "spawns"))
                        if next(maps) then
                            givers[#givers + 1] = { kind = "turnin", qid = q.id, title = q.title, who = get(ent, id, "name"), maps = maps,
                                npc = kind == "npc" and id or nil }
                        end
                    end
                end
            end
        else
            local obj = get(QuestDB, q.id, "objectives")
            if type(obj) == "table" then
                for _, c in ipairs(obj[1] or {}) do               -- Kreaturen
                    local id = type(c) == "table" and c[1] or c
                    local nm = get(NpcDB, id, "name")
                    if id and not objectiveDone(q.id, nm) then addTarget("npc", id, q) end
                end
                for _, o in ipairs(obj[2] or {}) do               -- Objekte
                    local id = type(o) == "table" and o[1] or o
                    local nm = get(ObjectDB, id, "name")
                    if id and not objectiveDone(q.id, nm) then addTarget("obj", id, q) end
                end
                for _, it in ipairs(obj[3] or {}) do              -- Gegenstände → wer sie droppt
                    local iid = type(it) == "table" and it[1] or it
                    local iname = get(ItemDB, iid, "name")
                    if iid and not objectiveDone(q.id, iname) then
                        for _, n in ipairs(get(ItemDB, iid, "npcDrops") or {}) do addTarget("npc", n, q, iname) end
                        for _, o in ipairs(get(ItemDB, iid, "objectDrops") or {}) do addTarget("obj", o, q, iname) end
                    end
                end
            end
        end
    end
    -- annehmbare Quests: Questie rechnet aus, was du annehmen kannst (Stufe, Volk,
    -- Vorquests …) – die Liste lesen wir mit
    if db.givers ~= false and _G.QuestieLoader then
        local ok, AQ = pcall(QuestieLoader.ImportModule, QuestieLoader, "AvailableQuests")
        local avail = ok and AQ and AQ.__availableQuests
        if type(avail) == "table" then
            local n = 0
            for qid in pairs(avail) do
                n = n + 1
                if n > 3000 then break end   -- mit niedrigstufigen deutlich mehr
                local st = get(QuestDB, qid, "startedBy")
                if type(st) == "table" then
                    for g, kind in pairs({ [1] = "npc", [2] = "obj" }) do
                        for _, id in ipairs(st[g] or {}) do
                            local ent = kind == "npc" and NpcDB or ObjectDB
                            local maps = spawnsByMap(get(ent, id, "spawns"))
                            if next(maps) then
                                givers[#givers + 1] = { kind = "avail", qid = qid, title = get(QuestDB, qid, "name"),
                                    level = get(QuestDB, qid, "questLevel"), who = get(ent, id, "name"), maps = maps,
                                    npc = kind == "npc" and id or nil }
                            end
                        end
                    end
                end
            end
        end
    end
    return targets, givers
end
mod.Collect = collect

-- Punkte zu Gebieten bündeln (einfache Nachbarschaft, Kartenmaß 0–1)
local clusters
function clusters(pts, eps)
    eps = eps or 0.035
    local n = #pts
    local seen, out = {}, {}
    for i = 1, n do
        if not seen[i] then
            local group, stack = {}, { i }
            seen[i] = true
            while #stack > 0 do
                local k = table.remove(stack)
                group[#group + 1] = pts[k]
                for j = 1, n do
                    if not seen[j] then
                        local dx, dy = pts[j][1] - pts[k][1], pts[j][2] - pts[k][2]
                        if dx * dx + dy * dy <= eps * eps then seen[j] = true; stack[#stack + 1] = j end
                    end
                end
            end
            local cx, cy = 0, 0
            for _, p in ipairs(group) do cx, cy = cx + p[1], cy + p[2] end
            cx, cy = cx / #group, cy / #group
            local r = 0
            for _, p in ipairs(group) do
                local dx, dy = p[1] - cx, p[2] - cy
                r = math.max(r, math.sqrt(dx * dx + dy * dy))
            end
            if r > 0.09 and eps > 0.012 then
                -- zu weit auseinander (z. B. eine Küste entlang): feiner aufteilen
                for _, c in ipairs(clusters(group, eps * 0.75)) do out[#out + 1] = c end
            else
                out[#out + 1] = { x = cx, y = cy, r = math.max(0.012, r + 0.01), count = #group }
            end
        end
    end
    return out
end
mod.Clusters = clusters

-- Ziele eines Questziels zusammenlegen: ein Gebiet je Ziel und Ort, nicht je Mob-Art
-- (Ben: „in dem Camp sind Schamanen“ – der Tooltip nennt, wer dort steht)
local function groupsFor(targets, map)
    local byKey, list = {}, {}
    for _, t in ipairs(targets) do
        local pts = t.maps[map]
        if pts then
            local key = t.qid .. "|" .. (t.text or "")
            local g = byKey[key]
            if not g then
                g = { qtitle = t.qtitle, text = t.text, color = t.color, pts = {} }
                byKey[key] = g
                list[#list + 1] = g
            end
            for _, p in ipairs(pts) do g.pts[#g.pts + 1] = { p[1], p[2], t.name } end
        end
    end
    for _, g in ipairs(list) do
        g.areas = clusters(g.pts)
        -- wer steht in welchem Gebiet?
        for _, a in ipairs(g.areas) do
            local names, seen = {}, {}
            for _, p in ipairs(g.pts) do
                local dx, dy = p[1] - a.x, p[2] - a.y
                if dx * dx + dy * dy <= a.r * a.r and p[3] and not seen[p[3]] then
                    seen[p[3]] = true
                    names[#names + 1] = p[3]
                end
            end
            a.names = names
        end
    end
    return list
end
mod.GroupsFor = groupsFor

local function areaLines(g, a)
    local l = { { g.qtitle or "?", g.color[1], g.color[2], g.color[3] }, { g.text or "" } }
    if a.names and #a.names > 0 then l[#l + 1] = { "|cffaaaaaa" .. table.concat(a.names, ", ") .. "|r" } end
    return l
end

---------------------------------------------------------------------------
-- Zeichnen
---------------------------------------------------------------------------
local HBD, HBDP
local data = { targets = {}, givers = {} }
mod.Data = data
local pinsMM, pinsWM = {}, {}
local poolMM, poolWM = {}, {}
local REF = "MondhainQuestMap"

local function tooltip(self)
    if not self.lines then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    for i, l in ipairs(self.lines) do
        if i == 1 then GameTooltip:AddLine(l[1], l[2] or 1, l[3] or 0.82, l[4] or 0.25)
        else GameTooltip:AddLine(l[1], l[2] or 1, l[3] or 1, l[4] or 1, true) end
    end
    GameTooltip:Show()
end

local function newPin(pool, parent)
    local f = table.remove(pool)
    if not f then
        f = CreateFrame("Frame", nil, parent)
        f.tex = f:CreateTexture(nil, "OVERLAY")
        f.tex:SetAllPoints()
        f:SetScript("OnEnter", tooltip)
        f:SetScript("OnLeave", GameTooltip_Hide)
    end
    f:SetParent(parent)
    f:EnableMouse(true)
    f.tex:SetTexCoord(0, 1, 0, 1)
    f.tex:SetBlendMode("BLEND")
    f:Show()
    return f
end

local function linesFor(t)
    return {
        { t.qtitle or "?", t.color[1], t.color[2], t.color[3] },
        { (t.text or t.name or "") .. (t.name and t.text ~= t.name and ("  |cffaaaaaa(" .. t.name .. ")|r") or "") },
    }
end

-- Minimap: Gebiete als weiche Scheiben in echter Größe (Meter → Pixel)
local function mmClear()
    if HBDP then HBDP:RemoveAllMinimapIcons(REF) end
    for _, f in ipairs(pinsMM) do f:Hide(); poolMM[#poolMM + 1] = f end
    wipe(pinsMM)
end

local function yardsPerUnit(map)
    if not HBD then return end
    local w, h = HBD:GetZoneSize(map)
    return w, h
end

local function mmDraw()
    mmClear()
    if not (db.enabled ~= false and db.minimap ~= false and HBDP) then return end
    local map = C_Map.GetBestMapForUnit("player")
    if not map then return end
    local radius = HBDP.GetMinimapView and HBDP:GetMinimapView()
    local mw = Minimap:GetWidth()
    local zw, zh = yardsPerUnit(map)
    local pxPerYard = (radius and radius > 0) and (mw / (radius * 2)) or nil
    if db.areas ~= false and pxPerYard and zw then
        for _, g in ipairs(groupsFor(data.targets, map)) do
            for _, c in ipairs(g.areas) do
                local f = newPin(poolMM, Minimap)
                local d = math.max(14, c.r * 2 * zw * pxPerYard)
                f:SetSize(d, d * (zh / zw))
                f.tex:SetTexture(SOFT)
                f.tex:SetBlendMode("ADD")
                f.tex:SetVertexColor(g.color[1], g.color[2], g.color[3], 0.55)
                f.lines = areaLines(g, c)
                f:EnableMouse(false)
                HBDP:AddMinimapIconMap(REF, f, map, c.x, c.y, false, false)
                pinsMM[#pinsMM + 1] = f
            end
        end
    end
    for _, t in ipairs(data.targets) do
        local pts = t.maps[map]
        if pts then
            if db.spawns == true then
                for _, p in ipairs(pts) do
                    local f = newPin(poolMM, Minimap)
                    f:SetSize(5, 5)
                    f.tex:SetTexture(DOT)
                    f.tex:SetVertexColor(t.color[1], t.color[2], t.color[3], 0.95)
                    f.lines = linesFor(t)
                    HBDP:AddMinimapIconMap(REF, f, map, p[1], p[2], false, false)
                    pinsMM[#pinsMM + 1] = f
                end
            end
        end
    end
    if db.givers ~= false then
        for _, g in ipairs(data.givers) do
            local pts = g.maps[map]
            if pts then
                local f = newPin(poolMM, Minimap)
                f:SetSize(14, 14)
                f.tex:SetTexture(g.kind == "avail" and ICON_AVAIL or ICON_TURNIN)
                f.tex:SetVertexColor(1, 1, 1, 1)
                f.lines = { { g.title or "?" }, { (g.kind == "avail" and "annehmen" or "abgeben") .. (g.who and (" – " .. g.who) or "") } }
                HBDP:AddMinimapIconMap(REF, f, map, pts[1][1], pts[1][2], false, g.kind == "turnin")
                pinsMM[#pinsMM + 1] = f
            end
        end
    end
end

-- Weltkarte: Gebiete als Flächen auf der Kartenleinwand (wachsen mit dem Zoom),
-- Punkte und Questgeber als Nadeln
local function wmClear()
    for _, f in ipairs(pinsWM) do f:Hide(); f:ClearAllPoints(); poolWM[#poolWM + 1] = f end
    wipe(pinsWM)
end

local function wmDraw()
    wmClear()
    local W = _G.WorldMapFrame
    if not (W and W:IsShown() and db.enabled ~= false and db.worldmap ~= false) then return end
    local map = W.GetMapID and W:GetMapID()
    local canvas = W.GetCanvas and W:GetCanvas()
    if not (map and canvas) then return end
    local cw, ch = canvas:GetWidth(), canvas:GetHeight()
    if not (cw and cw > 0) then return end
    local s = cw / 1000                              -- Grundmaß für Punkte/Symbole
    local function place(f, x, y, w, h)
        f:SetSize(w, h)
        f:SetPoint("CENTER", canvas, "TOPLEFT", x * cw, -y * ch)
        f:SetFrameLevel(2200)
        pinsWM[#pinsWM + 1] = f
    end
    if db.areas ~= false then
        for _, g in ipairs(groupsFor(data.targets, map)) do
            for _, c in ipairs(g.areas) do
                local f = newPin(poolWM, canvas)
                f.tex:SetTexture(SOFT)
                f.tex:SetBlendMode("ADD")
                f.tex:SetVertexColor(g.color[1], g.color[2], g.color[3], 0.6)
                f.lines = areaLines(g, c)
                local d = c.r * 2.4
                place(f, c.x, c.y, d * cw, d * ch)
            end
        end
    end
    for _, t in ipairs(data.targets) do
        local pts = t.maps[map]
        if pts then
            if db.spawns == true then
                for _, p in ipairs(pts) do
                    local f = newPin(poolWM, canvas)
                    f.tex:SetTexture(DOT)
                    f.tex:SetVertexColor(t.color[1], t.color[2], t.color[3], 1)
                    f.lines = linesFor(t)
                    place(f, p[1], p[2], 6 * s, 6 * s)
                end
            end
        end
    end
    if db.givers ~= false then
        for _, g in ipairs(data.givers) do
            local pts = g.maps[map]
            if pts then
                local f = newPin(poolWM, canvas)
                f.tex:SetTexture(g.kind == "avail" and ICON_AVAIL or ICON_TURNIN)
                f.tex:SetVertexColor(1, 1, 1, 1)
                local lvl = g.level and ("[" .. g.level .. "] ") or ""
                f.lines = { { lvl .. (g.title or "?") }, { (g.kind == "avail" and "annehmen" or "abgeben") .. (g.who and (" – " .. g.who) or "") } }
                place(f, pts[1][1], pts[1][2], 22 * s, 22 * s)
            end
        end
    end
end

---------------------------------------------------------------------------
-- Questies eigene Symbole aus (und zurück)
---------------------------------------------------------------------------
local function questieIcons(show)
    local Q = rawget(_G, "Questie")
    local p = Q and Q.db and Q.db.profile
    if not p then return end
    if not show then
        if db.questieSaved == nil then
            db.questieSaved = { map = p.enableMapIcons, mini = p.enableMiniMapIcons }
        end
        p.enableMapIcons, p.enableMiniMapIcons = false, false
    else
        local s = db.questieSaved
        if not s then return end
        p.enableMapIcons, p.enableMiniMapIcons = s.map ~= false, s.mini ~= false
        db.questieSaved = nil
    end
    local ok, QQ = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieQuest")
    if ok and QQ and QQ.ToggleNotes then pcall(QQ.ToggleNotes, QQ, show) end
end

---------------------------------------------------------------------------
-- Aktualisieren
---------------------------------------------------------------------------
local pendingRefresh
function mod:Refresh()
    if pendingRefresh then return end
    pendingRefresh = true
    C_Timer.After(0.8, function()
        pendingRefresh = false
        if not dbReady() then return end
        local ok, t, g = pcall(collect)
        if ok then data.targets, data.givers = t, g; pcall(mod.IndexTooltips, mod)
        else ns.Print("|cffff5555Questpunkte:|r " .. tostring(t)) end
        pcall(mmDraw)
        pcall(wmDraw)
    end)
end

---------------------------------------------------------------------------
-- Tooltip am NPC (Ben 28.11.): welche Quest gibt er, was nimmt er an, welches
-- Questziel ist er – unabhängig davon, ob Questies eigene Symbole an sind
---------------------------------------------------------------------------
local tipIndex = {}
mod.TipIndex = tipIndex
function mod:IndexTooltips()
    wipe(tipIndex)
    local function add(npc, line)
        if not npc then return end
        tipIndex[npc] = tipIndex[npc] or {}
        local l = tipIndex[npc]
        for _, x in ipairs(l) do if x[1] == line[1] then return end end
        l[#l + 1] = line
    end
    for _, g in ipairs(data.givers or {}) do
        if g.kind == "avail" and g.title then
            local low = g.level and type(g.level) == "number" and g.level > 0
                and g.level < (UnitLevel("player") or 0) - ((GetQuestGreenRange and GetQuestGreenRange("player")) or 8)
            if low then
                add(g.npc, { "|cff9d9d9d! " .. g.title .. " [" .. g.level .. "]|r", 0.62, 0.62, 0.62, g.title })
            else
                add(g.npc, { "|cffffd100!|r " .. g.title .. (g.level and (" |cff9d9d9d[" .. g.level .. "]|r") or ""), 1, 0.82, 0.25, g.title })
            end
        elseif g.kind == "turnin" and g.title then
            add(g.npc, { "|cffffd100?|r " .. g.title .. " |cff9d9d9d(abgeben)|r", 1, 0.82, 0.25, g.title })
        end
    end
    for _, t in ipairs(data.targets or {}) do
        if t.kind == "npc" and t.qtitle then
            add(t.id, { t.qtitle .. ": |cffffffff" .. tostring(t.text or t.name or "") .. "|r", 0.75, 0.75, 0.75, t.qtitle })
        end
    end
end

local function npcIdOf(unit)
    if not unit then return end
    local ok, g = pcall(UnitGUID, unit)
    if not ok or type(g) ~= "string" or ns.isSecret(g) then return end
    local kind, id = g:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

local function onUnitTooltip(tt)
    if db.tooltip == false or tt ~= GameTooltip then return end
    local ok, _, unit = pcall(tt.GetUnit, tt)
    if not ok then return end
    local id = npcIdOf(unit or "mouseover")
    local lines = id and tipIndex[id]
    if not lines then return end
    -- was Questie schon selbst hinschreibt, nicht doppelt
    local have = {}
    local nl = tt.NumLines and tt:NumLines()
    if type(nl) ~= "number" or ns.isSecret(nl) then nl = 1 end
    for i = 2, nl do
        local fs = _G["GameTooltipTextLeft" .. i]
        local txt = fs and fs:GetText()
        if type(txt) == "string" and not ns.isSecret(txt) then have[#have + 1] = txt end
    end
    local added = false
    for _, l in ipairs(lines) do
        local dup = false
        for _, h in ipairs(have) do if h:find(l[5], 1, true) then dup = true break end end
        if not dup then
            if not added then tt:AddLine(" ") end
            tt:AddLine(l[1], l[2], l[3], l[4])
            added = true
        end
    end
    if added then tt:Show() end
end

mod.OnUnitTooltip = onUnitTooltip
function mod:HookTooltip()
    if mod.tipHooked then return end
    mod.tipHooked = true
    local TDP, T = TooltipDataProcessor, Enum and Enum.TooltipDataType
    if TDP and TDP.AddTooltipPostCall and T and T.Unit then
        TDP.AddTooltipPostCall(T.Unit, function(tt) pcall(onUnitTooltip, tt) end)
    elseif GameTooltip.HookScript then
        GameTooltip:HookScript("OnTooltipSetUnit", function(tt) pcall(onUnitTooltip, tt) end)
    end
end

-- Ben 28.11.: niedrigstufige Quests auch zeigen (Karte + Tooltip). Questie
-- rechnet sie nur mit, wenn „Triviale Quests“ an ist – das schalten wir mit.
local function questieLowLevel(on)
    local Q = rawget(_G, "Questie")
    local p = Q and Q.db and Q.db.profile
    if not (p and Q.LOWLEVEL_ALL) then return end
    local want
    if on then
        if p.lowLevelStyle == Q.LOWLEVEL_ALL then return end
        db.questieLowSaved = db.questieLowSaved or p.lowLevelStyle or Q.LOWLEVEL_NONE
        want = Q.LOWLEVEL_ALL
    else
        if not db.questieLowSaved then return end
        want = db.questieLowSaved
        db.questieLowSaved = nil
        if p.lowLevelStyle == want then return end
    end
    p.lowLevelStyle = want
    local ok, AQ = pcall(QuestieLoader.ImportModule, QuestieLoader, "AvailableQuests")
    if ok and AQ then
        if AQ.ResetLevelRequirementCache then pcall(AQ.ResetLevelRequirementCache) end
        if AQ.CalculateAndDrawAll then pcall(AQ.CalculateAndDrawAll, function() mod:Refresh() end) end
    end
    C_Timer.After(4, function() mod:Refresh() end)
end

function mod:Apply()
    pcall(questieLowLevel, db.lowLevel ~= false)
    if db.enabled ~= false and db.hideQuestie ~= false then questieIcons(false) else questieIcons(true) end
    if mod.wmButton then mod.wmButton:SetChecked(db.worldmap ~= false) end
    if mod.mmButton then mod.mmButton.tex:SetDesaturated(db.minimap == false) end
    mod:Refresh()
end

-- Knöpfe zum schnellen Abschalten
local function buttons()
    local W = _G.WorldMapFrame
    if W and not mod.wmButton then
        local b = CreateFrame("CheckButton", nil, W.ScrollContainer or W, "UICheckButtonTemplate")
        b:SetSize(24, 24)
        b:SetPoint("TOPRIGHT", W.ScrollContainer or W, "TOPRIGHT", -6, -6)
        b:SetFrameLevel((W.ScrollContainer or W):GetFrameLevel() + 50)
        local tx = b.text or b.Text
        b.text = type(tx) == "table" and tx or nil
        if b.text and b.text.SetText then b.text:SetText("Questpunkte"); b.text:ClearAllPoints(); b.text:SetPoint("RIGHT", b, "LEFT", -2, 0) end
        b:SetScript("OnClick", function(self) db.worldmap = self:GetChecked() and true or false; mod:Apply() end)
        mod.wmButton = b
    end
    if Minimap and not mod.mmButton then
        local b = CreateFrame("Button", nil, Minimap)
        b:SetSize(18, 18)
        b:SetPoint("TOPLEFT", Minimap, "TOPLEFT", 4, -4)
        b:SetFrameLevel(Minimap:GetFrameLevel() + 20)
        b.tex = b:CreateTexture(nil, "OVERLAY")
        b.tex:SetAllPoints()
        b.tex:SetTexture(ICON_AVAIL)
        b:SetScript("OnClick", function() db.minimap = db.minimap == false; mod:Apply() end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine("Questpunkte auf der Minimap", 1, 0.82, 0.25)
            GameTooltip:AddLine("Klick: " .. (db.minimap == false and "einblenden" or "ausblenden"), 1, 1, 1)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        mod.mmButton = b
    end
end

function mod:OnEnable()
    ns.db.questMap = ns.db.questMap or {}
    db = ns.db.questMap
    if not dbReady() then return end            -- kein QuestieDB → nichts tun
    local LS = rawget(_G, "LibStub")
    if LS then
        HBD = LS("HereBeDragons-2.0", true)
        HBDP = LS("HereBeDragons-Pins-2.0", true)
    end
    pcall(buttons)
    for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN",
        "ZONE_CHANGED_NEW_AREA", "PLAYER_LEVEL_UP" }) do
        ns.RegisterEvent(e, function() mod:Refresh() end)
    end
    ns.RegisterEvent("MINIMAP_UPDATE_ZOOM", function() pcall(mmDraw) end)
    local W = _G.WorldMapFrame
    if W then
        W:HookScript("OnShow", function() pcall(wmDraw) end)
        if W.OnMapChanged then hooksecurefunc(W, "OnMapChanged", function() pcall(wmDraw) end) end
        local canvas = W.GetCanvas and W:GetCanvas()
        if canvas then canvas:HookScript("OnSizeChanged", function() pcall(wmDraw) end) end
    end
    mod:HookTooltip()
    -- Questie soll beim nächsten Start mit seinen normalen Einstellungen hochfahren
    -- (sonst baut es manches gar nicht erst auf); ausgeblendet wird wieder nach 3 s
    ns.RegisterEvent("PLAYER_LOGOUT", function() pcall(questieIcons, true) end)
    C_Timer.After(3, function() mod:Apply() end)
end
