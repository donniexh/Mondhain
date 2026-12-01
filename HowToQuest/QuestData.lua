-- How to Quest – Questdaten aus Questies Datenbank (LibQuestieDB, öffentliche
-- Schnittstelle). Ohne Questie liefern die Funktionen nil („Questie fehlt“).

local _, ns = ...
local mod = ns.NewModule("QuestData")
ns.QuestMap = mod            -- Name wie in Mondhain, damit Tour.lua gleich bleibt
_G.HowToQuestData = mod     -- für das Multibox-Addon (Quests nach Zone teilen)

local L                      -- LibQuestieDB
local areaToMap

local function get(entity, id, field)
    local ok, v = pcall(entity.Get, id, field)
    if ok then return v end
end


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
                    level = get(QuestDB, qid, "questLevel"), reqLevel = get(QuestDB, qid, "requiredLevel"), spots = spots }
            end
        end
    end
    return out
end

-- 01.12. Dungeon vorbereiten: wo eine Quest startet (Questgeber/Objekt) und ihr Name
function mod.StartSpots(qid)
    if not dbReady() then return nil end
    local out = {}
    local st = get(QuestDB, qid, "startedBy")
    if type(st) ~= "table" then return out end
    for g, kind in pairs({ [1] = "npc", [2] = "obj" }) do
        for _, id in ipairs(st[g] or {}) do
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
function mod.QuestName(qid)
    if not dbReady() then return nil end
    return get(QuestDB, qid, "name")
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


-- 30.11. Levelplan Abschnitt 3: Questziele einer Quest auf einer Karte
-- → { { key, name, kind = "kill"/"item"/"object", map, x, y, n = Spawnpunkte }, … }
-- Je Ziel der dichteste Fleck (Mittelpunkt der meisten Spawns im Umkreis).
local RADIUS = 0.06                    -- Kartenanteil (~ein paar hundert Meter)
local function densest(pts)
    if #pts == 0 then return end
    local sample = pts
    if #pts > 150 then
        sample = {}
        local step = #pts / 150
        for i = 1, 150 do sample[i] = pts[math.floor((i - 1) * step) + 1] end
    end
    local best, bestN
    for _, p in ipairs(sample) do
        local n = 0
        for _, q in ipairs(sample) do
            if math.abs(p[1] - q[1]) < RADIUS and math.abs(p[2] - q[2]) < RADIUS then n = n + 1 end
        end
        if not bestN or n > bestN then best, bestN = p, n end
    end
    local sx, sy, n = 0, 0, 0
    for _, q in ipairs(sample) do
        if math.abs(best[1] - q[1]) < RADIUS and math.abs(best[2] - q[2]) < RADIUS then
            sx, sy, n = sx + q[1], sy + q[2], n + 1
        end
    end
    return sx / n, sy / n, n
end

function mod.ObjectiveSpots(qid, onlyMap)
    if not dbReady() then return nil end
    local out = {}
    local obj = get(QuestDB, qid, "objectives")
    if type(obj) ~= "table" then return out end
    local function add(kind, name, sources, idx)
        -- Punkte je Karte sammeln; ohne Kartenvorgabe die Karte mit den meisten
        local perMap = {}
        for _, src in ipairs(sources) do
            local ent = src[1] == "npc" and NpcDB or ObjectDB
            local byMap = spawnsByMap(get(ent, src[2], "spawns"))
            for map, list in pairs(byMap) do
                if not onlyMap or map == onlyMap then
                    perMap[map] = perMap[map] or {}
                    for _, p in ipairs(list) do table.insert(perMap[map], p) end
                end
            end
        end
        local bestMap, bestN
        for map, pts in pairs(perMap) do
            if not bestN or #pts > bestN then bestMap, bestN = map, #pts end
        end
        local x, y, n = densest(bestMap and perMap[bestMap] or {})
        if x then
            out[#out + 1] = { key = ("do%d:%d"):format(qid, idx), name = name, kind = kind,
                map = bestMap, x = x, y = y, n = n }
        end
    end
    local idx = 0
    for _, c in ipairs(obj[1] or {}) do                      -- Kreaturen
        local id = type(c) == "table" and c[1] or c
        idx = idx + 1
        if id then add("kill", get(NpcDB, id, "name"), { { "npc", id } }, idx) end
    end
    for _, o in ipairs(obj[2] or {}) do                      -- Objekte
        local id = type(o) == "table" and o[1] or o
        idx = idx + 1
        if id then add("object", get(ObjectDB, id, "name"), { { "obj", id } }, idx) end
    end
    for _, it in ipairs(obj[3] or {}) do                     -- Gegenstände → wer sie droppt
        local iid = type(it) == "table" and it[1] or it
        idx = idx + 1
        if iid then
            local src = {}
            for _, n in ipairs(get(ItemDB, iid, "npcDrops") or {}) do src[#src + 1] = { "npc", n } end
            for _, o in ipairs(get(ItemDB, iid, "objectDrops") or {}) do src[#src + 1] = { "obj", o } end
            add("item", get(ItemDB, iid, "name"), src, idx)
        end
    end
    return out
end

-- 30.11. Levelplan Abschnitt 4: hat die Quest Tötungsziele (Kreaturen oder Drops)?
function mod.HasKillObjective(qid)
    if not dbReady() then return false end
    local obj = get(QuestDB, qid, "objectives")
    if type(obj) ~= "table" then return false end
    if obj[1] and #obj[1] > 0 then return true end
    for _, it in ipairs(obj[3] or {}) do
        local iid = type(it) == "table" and it[1] or it
        local drops = iid and get(ItemDB, iid, "npcDrops")
        if drops and #drops > 0 then return true end
    end
    return false
end
