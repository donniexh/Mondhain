-- How to Quest (Ben 30.11.) – Rundreise und Levelplan.
-- Rundreise: fertige Quests in der schnellsten Reihenfolge abgeben.
-- Levelplan: in der aktuellen Zone annehmen + abgeben in einer Route.
-- How to Quest plant, Shortest Path Forever führt (Flug, Schiff, Ruhestein); ohne
-- Shortest Path grob nach Entfernung mit Blizzards Wegpunkt.
-- Ursprünglich als Modul in Mondhain gebaut (Vorab v1.16-01 … -19).

local _, ns = ...
local mod = ns.NewModule("Tour")
ns.Tour = mod
_G.HowToQuest = mod          -- für Mondhain (Questtracker-Knopf, Optionen)

-- Mondhain & Co.: bei Änderungen benachrichtigen lassen
function mod:OnChange(fn) if type(fn) == "function" then ns.callbacks[#ns.callbacks + 1] = fn end end
function mod:DB() ns.db.tour = ns.db.tour or {}; return ns.db.tour end

local OWNER = "HowToQuest"
local MAX_STOPS = 40
local RUN_SPEED = 7          -- Meter pro Sekunde zu Fuß (grob, für die Notlösung)
local OTHER_CONTINENT = 900  -- Notlösung: anderer Kontinent = 15 min Aufschlag

local picked = {}            -- ausgewählte Quests; leer = alle fertigen
local excluded = {}          -- während der Rundreise abgewählt (Rechtsklick im Fenster)
local tour                   -- { stops = { … }, total = Sekunden } während einer Rundreise
local planning               -- laufende Planung (Coroutine-Treiber)
local costCache = {}         -- ["a|b"] = Sekunden zwischen zwei Abgabeorten
local plan                   -- weiter unten (Dungeon-Vorbereitung ruft es früher auf)
local pushHistory            -- Verlauf, weiter unten
local tf                     -- Rundreise-Fenster (unten gebaut)
local knownDone = {}         -- schon gesehene fertige Quests (Levelplan fügt neue ein)
local fixHubOrder            -- unten definiert (Abgaben hinter die Aufträge desselben NPC)
local live = { eta = nil, legs = nil, at = 0, detailAt = 0 }

---------------------------------------------------------------------------
-- Hilfen
---------------------------------------------------------------------------
local function spf()
    local g = rawget(_G, "ShortestPathForever")
    local a = type(g) == "table" and g.API
    if type(a) == "table" and type(a.NavigateRoute) == "function" then return a end
end
mod.HasNavigator = function() return spf() ~= nil end

local function say(msg) ns.Print(msg) end

local function fmtTime(s)
    s = math.floor((s or 0) + 0.5)
    if s < 60 then return s .. " s" end
    local m = math.floor(s / 60 + 0.5)
    if m < 60 then return m .. " min" end
    return ("%d h %02d min"):format(math.floor(m / 60), m % 60)
end

local function isDone(id)
    if C_QuestLog.ReadyForTurnIn then
        local ok, r = pcall(C_QuestLog.ReadyForTurnIn, id)
        if ok and r then return true end
    end
    return C_QuestLog.IsComplete and C_QuestLog.IsComplete(id) and true or false
end
mod.IsDone = isDone

-- Abschnitt 3: Fortschritt eines Questziels aus dem Questlog (über den Namen)
local function objectiveState(qid, name)
    local objs = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(qid)
    if type(objs) ~= "table" then return end
    for _, o in ipairs(objs) do
        if name and type(o.text) == "string" and o.text:find(name, 1, true) then return o end
    end
    if #objs == 1 then return objs[1] end
end
local function remainingWork(q)
    local o = objectiveState(q.id, q.objName)
    if o and o.finished then return 0, o end
    local need = o and tonumber(o.numRequired) or 1
    local have = o and tonumber(o.numFulfilled) or 0
    local kind = q.objKind
    if o and o.type == "monster" then kind = "kill" end
    return ns.Pace and ns.Pace.WorkFor(kind, need - have) or 0, o
end
local function stopWork(st)
    local w = 0
    for _, q in ipairs(st.quests) do if q.act == "do" then w = w + (remainingWork(q)) end end
    return w
end
mod.StopWork = stopWork

-- Ben 30.11.: erst alle Aufträge eines Questgebers erledigen, dann einmal abgeben.
-- Abgabe-NPC einer Quest (Schlüssel wie „npc123“), nächstgelegen zum Punkt
local function finisherKey(qid, near)
    local best, bc
    for _, sp in ipairs((ns.QuestMap and ns.QuestMap.TurnInSpots and ns.QuestMap.TurnInSpots(qid)) or {}) do
        local c = near and sp.map == near.map and ((sp.x - near.x) ^ 2 + (sp.y - near.y) ^ 2) or 99
        if not bc or c < bc then best, bc = sp.key, c end
    end
    return best
end
local function npcOf(stopKey) return stopKey and stopKey:match("^[^@]+") end

local function doneQuests()
    local list = {}
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.questID and info.questID > 0 and isDone(info.questID) then
            list[#list + 1] = { id = info.questID, title = info.title }
        end
    end
    return list
end

local function wanted()
    local all = {}
    for _, q in ipairs(doneQuests()) do if not excluded[q.id] then all[#all + 1] = q end end
    if not next(picked) then return all, false end
    local out = {}
    for _, q in ipairs(all) do if picked[q.id] then out[#out + 1] = q end end
    return out, true
end
mod.Wanted = function() local l, sel = wanted(); return #l, sel end

local function playerPos()
    local map = C_Map.GetBestMapForUnit("player")
    local p = map and C_Map.GetPlayerMapPosition(map, "player")
    if not p then return end
    local x, y = p:GetXY()
    return { map = map, x = x, y = y, key = "player" }
end

local function worldPos(pt)
    if not (C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok, cont, v = pcall(C_Map.GetWorldPosFromMapPos, pt.map, CreateVector2D(pt.x, pt.y))
    if ok and cont and v then
        local x, y = v:GetXY()
        return cont, x, y
    end
end

local function roughCost(a, b)
    local c1, x1, y1 = worldPos(a)
    local c2, x2, y2 = worldPos(b)
    if not (c1 and c2) then return 3600 end
    local t = math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2) / RUN_SPEED
    if c1 ~= c2 then t = t + OTHER_CONTINENT end
    return t
end

-- Reisezeit a → b; nil + "combat", wenn Shortest Path gerade nicht rechnen darf
local function cost(a, b)
    local ck = a.key ~= "player" and (a.key .. "|" .. b.key) or nil
    if ck and costCache[ck] then return costCache[ck] end
    local api = spf()
    local s
    if api and api.Estimate then
        local ok, r, why = pcall(api.Estimate, a.map, a.x, a.y, b.map, b.x, b.y)
        if ok and type(r) == "number" then s = r
        elseif ok and why == "combat" then return nil, "combat"
        elseif ok and why == "unreachable" then s = 99999 end
    end
    s = s or roughCost(a, b)
    if ck then costCache[ck] = s end
    return s
end

---------------------------------------------------------------------------
-- Stopps bauen: je Abgabe-NPC ein Stopp (mehrere Quests beim selben NPC = einer)
---------------------------------------------------------------------------
local function buildStops(quests, here, onlyMap)
    local byKey, stops, missing = {}, {}, {}
    for _, q in ipairs(quests) do
        local spots = q.spots or (ns.QuestMap and ns.QuestMap.TurnInSpots and ns.QuestMap.TurnInSpots(q.id))
        if spots == nil then return nil, "Questie fehlt – ohne Questie kennt How to Quest die Abgabeorte nicht." end
        q.spots = nil                         -- nicht mitspeichern
        local best, bc
        for _, sp in ipairs(spots) do
          if not onlyMap or sp.map == onlyMap then
            local c = here and roughCost(here, sp) or 0
            if not bc or c < bc then best, bc = sp, c end
          end
        end
        if best then
            local k = best.key .. "@" .. best.map .. ":" .. math.floor(best.x * 1000) .. ":" .. math.floor(best.y * 1000)
            local st = byKey[k]
            if not st then
                st = { key = k, map = best.map, x = best.x, y = best.y, who = best.who or "?", quests = {} }
                byKey[k] = st
                stops[#stops + 1] = st
            end
            st.quests[#st.quests + 1] = q
        else
            missing[#missing + 1] = q.title
        end
    end
    return stops, nil, missing
end

---------------------------------------------------------------------------
-- Reihenfolge (läuft verteilt über mehrere Bilder, damit nichts hängt)
---------------------------------------------------------------------------
local BUDGET_MS = 4
local deadline = 0
local function now() return debugprofilestop and debugprofilestop() or (GetTime() * 1000) end
local function pause()
    if now() > deadline then coroutine.yield() end
    while InCombatLockdown() do coroutine.yield() end
end

local ZONE_SWITCH = 120          -- Sekunden Aufschlag je Gebietswechsel
local function solve(here, stops)
    local n = #stops
    local nodes = { here }
    for i = 1, n do nodes[i + 1] = stops[i] end
    -- Kostenmatrix C[i][j] (1 = du)
    local C = {}
    for i = 1, n + 1 do
        C[i] = {}
        for j = 2, n + 1 do
            if i ~= j then
                local s, why = cost(nodes[i], nodes[j])
                while not s and why == "combat" do coroutine.yield(); s, why = cost(nodes[i], nodes[j]) end
                C[i][j] = s or 99999
                -- Ben 10.12.: Gebietswechsel kostet extra → erst ein Gebiet fertig machen
                if nodes[i].map and nodes[j].map and nodes[i].map ~= nodes[j].map then
                    C[i][j] = C[i][j] + ZONE_SWITCH
                end
                pause()
            end
        end
    end
    -- 1) immer das nächste
    local path, used = {}, {}
    local cur = 1
    for _ = 1, n do
        local best, bc
        for j = 2, n + 1 do
            if not used[j] and (not bc or C[cur][j] < bc) then best, bc = j, C[cur][j] end
        end
        path[#path + 1] = best
        used[best] = true
        cur = best
    end
    -- Ben 10.12.: Taschen fast voll → Abgaben, die viele Plätze frei machen, früher
    -- einplanen (je Platz zählt jede Minute Wartezeit 1,2 s Umweg)
    local W, lambda = {}, 0
    local okF, full = pcall(function() return ns.QuestItems and ns.QuestItems.BagsNearlyFull() end)
    if okF and full then
        lambda = 0.02
        for v = 2, n + 1 do
            local s = 0
            for _, q in ipairs(nodes[v].quests or {}) do
                if q.act ~= "accept" and q.act ~= "do" then
                    local ok, c = pcall(ns.QuestItems.SlotsFor, q.id)
                    if ok and c then s = s + c end
                end
            end
            W[v] = s
        end
    end
    local function pathTime(p)
        local t, prev = 0, 1
        for _, v in ipairs(p) do t = t + C[prev][v]; prev = v end
        return t
    end
    local function total(p)
        local t, prev, pen = 0, 1, 0
        for _, v in ipairs(p) do
            t = t + C[prev][v]; prev = v
            if lambda > 0 and (W[v] or 0) > 0 then pen = pen + t * W[v] * lambda end
        end
        return t + pen
    end
    -- 2) Abschnitte umdrehen, solange es kürzer wird (Hin und Rück können verschieden lang sein)
    local best = total(path)
    local improved = true
    local rounds = 0
    while improved and rounds < 20 do
        improved, rounds = false, rounds + 1
        for i = 1, n - 1 do
            for k = i + 1, n do
                local p = {}
                for a = 1, i - 1 do p[a] = path[a] end
                for a = i, k do p[a] = path[k - (a - i)] end
                for a = k + 1, n do p[a] = path[a] end
                local t = total(p)
                if t < best - 1 then path, best, improved = p, t, true end
                pause()
            end
        end
    end
    local ordered, prev = {}, 1
    for _, v in ipairs(path) do
        local st = nodes[v]
        st.leg = C[prev][v]
        ordered[#ordered + 1] = st
        prev = v
    end
    return ordered, pathTime(path)
end

---------------------------------------------------------------------------
-- Führen
---------------------------------------------------------------------------
-- Gemeinsame Quests (Ben 30.11.): wer aus der Gruppe ist mit dieser Quest noch nicht fertig?
local function waitingFor(qid)
    local G = ns.Group and ns.Group.Others and ns.Group:Others()
    if not G then return nil end
    local out = {}
    for name, d in pairs(G) do
        local q = d.quests and d.quests[qid]
        if q and not q.done then
            out[#out + 1] = (q.need or 0) > 0 and ("%s %d/%d"):format(name, q.have or 0, q.need) or name
        end
    end
    return #out > 0 and out or nil
end
mod.WaitingFor = waitingFor

local function questNames(st)
    local give, take, work = {}, {}, {}
    for _, q in ipairs(st.quests) do
        if q.act == "accept" then take[#take + 1] = q.title
        elseif q.act == "do" then
            local _, o = remainingWork(q)
            work[#work + 1] = (o and o.text and o.text ~= "") and o.text or (q.objName or q.title)
        else
            local w = waitingFor(q.id)
            -- Ben 10.12.: wie viele Taschenplätze die Abgabe frei macht
            local okS, slots = pcall(function() return ns.QuestItems and ns.QuestItems.SlotsFor(q.id) or 0 end)
            slots = okS and slots or 0
            give[#give + 1] = q.title .. (w and (" |cffff9933(warte auf " .. table.concat(w, ", ") .. ")|r") or "")
                .. (slots > 0 and (" |cff88ccff(+" .. slots .. (slots == 1 and " Platz" or " Plätze") .. ")|r") or "")
        end
    end
    if #work > 0 and #give == 0 and #take == 0 then
        return "Erledigen: " .. table.concat(work, ", ")
    end
    if #take == 0 and not (tour and (tour.mode == "zone" or tour.mode == "log" or tour.mode == "logzone")) then return table.concat(give, ", ") end
    local out = {}
    if #give > 0 then out[#out + 1] = "Abgeben: " .. table.concat(give, ", ") end
    if #take > 0 then out[#out + 1] = "Annehmen: " .. table.concat(take, ", ") end
    return table.concat(out, " · ")
end

local function blizzWaypoint(st)
    if not (C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates) then return false end
    local ok = pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(st.map, st.x, st.y))
    if ok and C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
    end
    return ok
end

local function guide(quiet)
    -- Ben 03.12.: läuft gerade ein Navi aus Shortest Path, nicht dazwischenfunken
    if tour and tour.paused then return end
    if not (tour and tour.stops[1]) then return end
    local api = spf()
    if api then
        local list = {}
        for i, st in ipairs(tour.stops) do
            local ids = {}
            for _, q in ipairs(st.quests) do ids[#ids + 1] = q.id end
            list[i] = { map = st.map, x = st.x, y = st.y, title = st.who, tooltip = questNames(st), questIDs = ids }
        end
        local ok, started = pcall(api.NavigateRoute, OWNER, list)
        if not (ok and started) then
            say("Shortest Path hat die Route nicht angenommen (im Kampf oder „Journeys“ dort ausgeschaltet).")
        end
    else
        blizzWaypoint(tour.stops[1])
        if not quiet then say("ohne Shortest Path Forever nur grob sortiert – Wegpunkt auf Stopp 1 gesetzt.") end
    end
end

local function report()
    if not tour then return end
    say(("%d Stopps, zusammen ca. %s%s:"):format(#tour.stops, fmtTime(tour.total),
        spf() and "" or " (Luftlinie)"))
    for i, st in ipairs(tour.stops) do
        print(("  %d. |cffffd100%s|r – %s |cff888888(%s)|r"):format(i, st.who, questNames(st), fmtTime(st.leg)))
    end
    if tour.missing and #tour.missing > 0 then
        print("  |cffff8080ohne bekannten Ort:|r " .. table.concat(tour.missing, ", "))
    end
end

---------------------------------------------------------------------------
-- Planen
---------------------------------------------------------------------------
local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(self)
    if not planning then self:Hide() return end
    deadline = now() + BUDGET_MS
    local ok, err = coroutine.resume(planning)
    if not ok then
        planning = nil
        self:Hide()
        say("|cffff5555Fehler beim Planen:|r " .. tostring(err))
    elseif coroutine.status(planning) == "dead" then
        planning = nil
        self:Hide()
    end
end)

-- Route festhalten (Ben 30.11.): nach /reload genau diese Reihenfolge,
-- neu gerechnet wird nur auf ausdrücklichen Wunsch.
local function saveTour()
    ns.db.tour = ns.db.tour or {}
    if not tour then ns.db.tour.saved = nil return end
    local stops = {}
    for _, st in ipairs(tour.stops) do
        local qs = {}
        for _, q in ipairs(st.quests) do
            qs[#qs + 1] = { id = q.id, title = q.title, act = q.act, objName = q.objName, objKind = q.objKind, finNpc = q.finNpc, level = q.level }
        end
        stops[#stops + 1] = { key = st.key, map = st.map, x = st.x, y = st.y, who = st.who, leg = st.leg, quests = qs }
    end
    local ex = {}
    for id in pairs(excluded) do ex[#ex + 1] = id end
    ns.db.tour.saved = { stops = stops, excluded = ex, allDone = tour.allDone, mode = tour.mode, zoneMap = tour.zoneMap,
        dungeon = tour.dungeon }
end

local function legBetween(a, b)
    local c = a and cost(a, b)
    return c or (a and roughCost(a, b)) or b.leg or 0
end

-- nach Abgabe/Herausnehmen: gleiche Reihenfolge weiterfahren
local function continueTour()
    if not tour then return end
    if #tour.stops == 0 then
        mod:Stop(true)
        say("|cff33ff33alle Quests abgegeben – Rundreise fertig.|r")
        return
    end
    local total = 0
    for _, st in ipairs(tour.stops) do total = total + (st.leg or 0) end
    tour.total = total
    tour.scans = 0                -- Shortest Path baut evtl. neue Anzeigen → nochmal suchen
    guide(true)
    saveTour()
    if mod.RefreshQuestTracker then mod.RefreshQuestTracker() end
    if mod.UpdateTracker then mod:UpdateTracker(true) end
end

local stage = "?"
-- Levelplan (Abschnitt 2): Grau- und Rotgrenze wie im Spiel (Classic-Formel)
local function greyLevel(pl)
    if pl <= 5 then return 0 end
    if pl <= 39 then return pl - 5 - math.floor(pl / 10) end
    if pl <= 59 then return pl - 1 - math.floor(pl / 5) end
    return pl - 9
end
local RED = 4                         -- mehr als 4 Stufen über dir: später
local function freeLogSlots()
    local max = (C_QuestLog.GetMaxNumQuestsCanAccept and C_QuestLog.GetMaxNumQuestsCanAccept()) or 20
    local n = 0
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader then n = n + 1 end
    end
    return math.max(0, max - n)
end

-- Zone: annehmbare Quests mit Questgeber in dieser Zone + fertige mit Abgabe hier
local function zoneQuests(map, logOnly)
    local list = {}
    for _, q in ipairs(doneQuests()) do
        local spots = not excluded[q.id] and ns.QuestMap.TurnInSpots(q.id)
        for _, sp in ipairs(spots or {}) do
            if not map or sp.map == map then list[#list + 1] = { id = q.id, title = q.title }; break end
        end
    end
    -- Abschnitt 3: offene Quests im Log mit Zielen in dieser Zone
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        local qid = info and not info.isHeader and info.questID
        if qid and qid > 0 and not isDone(qid) and not excluded[qid] and ns.QuestMap.ObjectiveSpots then
            for _, sp in ipairs(ns.QuestMap.ObjectiveSpots(qid, map) or {}) do
                local o = objectiveState(qid, sp.name)
                if not (o and o.finished) then
                    list[#list + 1] = { id = qid, title = info.title, act = "do", objName = sp.name, objKind = sp.kind,
                        finNpc = finisherKey(qid, sp),
                        spots = { { map = sp.map, x = sp.x, y = sp.y, who = info.title, key = sp.key } } }
                end
            end
        end
    end
    if logOnly then return list, 0 end           -- „Meine Quests“: nichts Neues annehmen
    local avail = ns.QuestMap.AvailableQuests and ns.QuestMap.AvailableQuests()
    if avail == nil then return nil end
    local pl = UnitLevel("player") or 1
    -- Ben 01.12.: „Plan an Gruppenlevel anpassen“ – nur Quests, die der niedrigste
    -- Mitspieler auch annehmen kann (Stufe des Kleinsten zählt für Mindeststufe und „zu rot“)
    local low = pl
    if ns.db.groupLevel ~= false and IsInGroup and IsInGroup() then
        for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
            local u = IsInRaid() and ("raid" .. i) or ("party" .. i)
            local l = UnitExists(u) and UnitLevel(u)
            if l and l > 0 and l < low then low = l end
        end
    end
    local grey = greyLevel(pl)
    local cands = {}
    for _, a in ipairs(avail) do
        local lvl = tonumber(a.level) or pl
        local req = tonumber(a.reqLevel) or 0
        if lvl > grey and lvl <= low + RED and req <= low and not excluded[a.id] then
            local here
            for _, sp in ipairs(a.spots) do if sp.map == map then here = true break end end
            if here then cands[#cands + 1] = a end
        end
    end
    -- höchste Stufe zuerst (mehr Erfahrung), so viele wie ins Questlog passen
    table.sort(cands, function(x, y) return (tonumber(x.level) or 0) > (tonumber(y.level) or 0) end)
    local slots = freeLogSlots()
    local skipped = 0
    for i, a in ipairs(cands) do
        if i <= slots then
            list[#list + 1] = { id = a.id, title = a.title, act = "accept", spots = a.spots, level = tonumber(a.level) }
        else
            skipped = skipped + 1
        end
    end
    return list, skipped
end

---------------------------------------------------------------------------
-- Dungeon vorbereiten (Ben 01.12.): Ketten aus Dungeon Journal (Exehn) lesen und
-- je Kette den nächsten offenen Schritt einplanen – annehmen, erledigen, abgeben.
-- Quests, die erst im Dungeon starten, bleiben draußen. Nach jedem Schritt wird
-- neu geplant, bis alle Dungeon-Quests im Log sind.
---------------------------------------------------------------------------
local dungeonKey
local function FDJ() return rawget(_G, "ForeverDungeonJournal_NS") end
mod.FDJ = FDJ
function mod.DungeonName(key)
    local f = FDJ()
    local loc = f and f.ContentLocales and f.ContentLocales[GetLocale and GetLocale() or "deDE"]
    local d = loc and loc.dungeons and loc.dungeons[key]
    return (d and d.name) or key
end
local function questDoneEver(id)
    local f = C_QuestLog.IsQuestFlaggedCompleted
    if not f then return false end
    if f(id) then return true end
    -- Alternativen laut Dungeon Journal (z. B. 8419 oder 8420 – eine reicht)
    local fd = FDJ()
    for _, alt in ipairs((fd and fd.QUEST_DONE_BY and fd.QUEST_DONE_BY[id]) or {}) do
        if f(alt) then return true end
    end
    return false
end
-- Ben 01.12.: Hexenmeister-Quest beim Druiden → Klassenquests der anderen raus
local function forMyClass(q)
    local co = q.classOnly
    if not co then return true end
    local _, cls = UnitClass("player")
    if type(co) == "string" then return co == cls end
    if type(co) == "table" then for _, c in ipairs(co) do if c == cls then return true end end end
    return false
end
local function inLog(id)
    return C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(id) and true or false
end
local function qTitle(id, fallback)
    local t = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
    if not t and ns.QuestMap.QuestName then t = ns.QuestMap.QuestName(id) end
    return t or fallback or ("Quest " .. id)
end
local function insideText(t)
    t = type(t) == "string" and t:lower() or ""
    return t:find("inside") or t:find("in the dungeon") or t:find("im dungeon") or t:find("drops in") or t:find("dropped")
end
-- Wo startet die Quest? Dungeon Journal zuerst (Forever-Koordinaten), sonst Questie
local function startSpots(id, f, own)
    local m = own or (f.QUEST_START_MAPS and f.QUEST_START_MAPS[id])
    local det = f.QUEST_PREREQ_DETAILS and f.QUEST_PREREQ_DETAILS[id]
    m = m or (det and (det.map or det.hubMap))
    if m and m.mapID and m.x then
        return { { map = m.mapID, x = m.x, y = m.y, who = m.targetName or m.label or "?", key = "fdj:" .. (m.targetName or m.label or id) } }
    end
    return ns.QuestMap.StartSpots and ns.QuestMap.StartSpots(id) or {}
end
local function turninSpots(id, f, q)
    local det = f.QUEST_PREREQ_DETAILS and f.QUEST_PREREQ_DETAILS[id]
    local m = det and det.turninMap
    if m and m.mapID and m.x then
        return { { map = m.mapID, x = m.x, y = m.y, who = m.targetName or m.label or "?", key = "fdj:" .. (m.targetName or m.label or id) } }
    end
    local sp = ns.QuestMap.TurnInSpots and ns.QuestMap.TurnInSpots(id) or {}
    if #sp > 0 then return sp end
    -- Abgabe beim selben NPC wie die Annahme → dessen Ort (Dungeon Journal)
    local pick, turn = (det and det.pickup) or (q and q.pickup), (det and det.turnin) or (q and q.turnin)
    if pick and turn and pick == turn then return startSpots(id, f) end
    -- feste Abgabeorte aus dem Journal (Name vorne im Text)
    local who = type(turn) == "string" and turn:match("^([^,]+)")
    for _, t in ipairs(f.TURNIN_SPOTS or {}) do
        if who and t.targetName == who then
            return { { map = t.mapID, x = t.x, y = t.y, who = who, key = "fdj:" .. who } }
        end
    end
    return {}
end

-- Ziel-Orte, die weder Questie noch das Journal kennen (Ben trägt nach)
local OBJECTIVE_FIX = {
    [1448] = { mapID = 1435, x = 0.69, y = 0.535, label = "Tempel von Atal'Hakkar" },  -- Auf der Suche nach dem Tempel (Ben 01.12.)
}

-- → Liste wie zoneQuests, dazu Infos { ready = n im Log, total, low = {…}, nopos = {…} }
-- Ben 03.12.: „Kostprobe der Flamme“ annehmen, obwohl sie längst im Log war –
-- dreimal umsonst hingeflogen. Ursache: frühere Kettenschritte sind nicht immer
-- als erledigt markiert, und manche Schritte heißen gleich, haben aber andere IDs.
-- Jetzt: von hinten suchen – der späteste Schritt, der im Log ist (auch gleicher
-- Name), oder der erste nach dem spätesten erledigten.
local function logTitles()
    local t = {}
    local n = C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetNumQuestLogEntries() or 0
    for i = 1, n do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.title then t[info.title] = info.questID or true end
    end
    return t
end
local function pickStep(steps, titles)
    for i = #steps, 1, -1 do
        local st = steps[i]
        if inLog(st.id) then return st, false end
        local nm = qTitle(st.id, st.name)
        if nm and titles[nm] then return st, true end          -- gleicher Name im Log (andere ID)
        if questDoneEver(st.id) then return steps[i + 1], false end
    end
    return steps[1], false
end

local function dungeonQuests(key)
    local f = FDJ()
    local d = f and f.DB and f.DB[key]
    if not d then return nil end
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local pl = UnitLevel("player") or 1
    local low = pl
    if ns.db.groupLevel ~= false and IsInGroup and IsInGroup() then
        for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
            local u = IsInRaid() and ("raid" .. i) or ("party" .. i)
            local l = UnitExists(u) and UnitLevel(u)
            if l and l > 0 and l < low then low = l end
        end
    end
    local list, info, seen = {}, { ready = 0, total = 0, low = {}, nopos = {}, inside = {} }, {}
    local titles = logTitles()
    local byId = {}
    for _, q in ipairs(d.quests or {}) do byId[q.id] = q end
    -- wird im Dungeon selbst abgegeben/erledigt (z. B. „Altar of Hakkar, Sunken Temple“)
    local loc = type(d.location) == "string" and d.location:lower() or nil
    local function finishesInside(id)
        local q = byId[id]
        local det = f.QUEST_PREREQ_DETAILS and f.QUEST_PREREQ_DETAILS[id]
        local t = (q and q.turnin) or (det and det.turnin)
        if type(t) ~= "string" then return false end
        t = t:lower()
        return t:find(key:lower(), 1, true) or insideText(t) or false
    end
    for _, q in ipairs(d.quests or {}) do
        if (q.faction == nil or q.faction == "Both" or q.faction == faction) and forMyClass(q)
            and not q.hideFromMainList and not questDoneEver(q.id) then
            info.total = info.total + 1
            local steps = {}
            for _, c in ipairs((f.QUEST_PREREQ_CHAINS and f.QUEST_PREREQ_CHAINS[q.id]) or {}) do steps[#steps + 1] = c end
            steps[#steps + 1] = { id = q.id, name = q.name, final = true, pickup = q.pickup, requires = q.requires,
                inside = q.startsInDungeon, startMap = q.startMap }
            local step, sameName
            if inLog(q.id) then
                step = steps[#steps]                     -- Dungeon-Quest schon im Log: Kette ist durch
            else
                step, sameName = pickStep(steps, titles)
            end
            if sameName and step then
                -- gleiche Quest unter anderer ID im Log: nichts zu holen
                if step.final then info.ready = info.ready + 1 end
                step = nil
            end
            if step and not seen[step.id] then
                seen[step.id] = true
                local id = step.id
                local title = qTitle(id, step.name)
                local det = f.QUEST_PREREQ_DETAILS and f.QUEST_PREREQ_DETAILS[id]
                local req = tonumber(step.requires or (det and det.requires)) or 0
                if inLog(id) then
                    if step.final or finishesInside(id) then
                        -- Ben 01.12.: Dungeon-Quest im Log = bereit, egal ob schon erfüllt;
                        -- Schritte, die im Dungeon abgegeben werden, ebenso
                        info.ready = info.ready + 1
                    elseif isDone(id) then
                        local sp = turninSpots(id, f, byId[id])
                        if #sp > 0 then list[#list + 1] = { id = id, title = title, spots = sp }
                        else info.nopos[#info.nopos + 1] = title end
                    else
                        local any
                        for _, sp in ipairs((ns.QuestMap.ObjectiveSpots and ns.QuestMap.ObjectiveSpots(id)) or {}) do
                            local o = objectiveState(id, sp.name)
                            if not (o and o.finished) then
                                any = true
                                list[#list + 1] = { id = id, title = title, act = "do", objName = sp.name, objKind = sp.kind,
                                    finNpc = finisherKey(id, sp),
                                    spots = { { map = sp.map, x = sp.x, y = sp.y, who = title, key = sp.key } } }
                            end
                        end
                        -- kein Ziel-Ort von Questie → Ort aus dem Journal
                        local om = (det and det.objectiveMap) or OBJECTIVE_FIX[id]
                        if not any and om and om.mapID and om.x then
                            any = true
                            list[#list + 1] = { id = id, title = title, act = "do", objName = om.label or (det and det.objective),
                                spots = { { map = om.mapID, x = om.x, y = om.y, who = title, key = "fdjo" .. id } } }
                        end
                        if not any then info.nopos[#info.nopos + 1] = title end
                    end
                elseif req > low then
                    info.low[#info.low + 1] = ("%s (ab %d)"):format(title, req)
                elseif step.final and (step.inside or (f.StartsInsideDungeon and select(2, pcall(f.StartsInsideDungeon, step.pickup)) == true)
                    or (not f.StartsInsideDungeon and insideText(step.pickup))) then
                    info.inside[#info.inside + 1] = title
                else
                    local sp = startSpots(id, f, step.startMap)
                    if #sp > 0 then
                        list[#list + 1] = { id = id, title = title, act = "accept", spots = sp }
                    else
                        info.nopos[#info.nopos + 1] = title
                    end
                end
            end
        end
    end
    return list, info
end
mod.DungeonQuests = dungeonQuests

-- Ben 02.12.: Stand der Mitspieler für denselben Dungeon. Jeder Client rechnet
-- für sich (eigene Klasse, Fraktion, Stufe, Questlog) und schickt das Ergebnis:
-- je offene Dungeon-Quest der nächste nötige Schritt.
--   a = annehmen · d = erledigen · t = abgeben · R = bereit (im Log)
--   L = Stufe zu niedrig · I = startet im Dungeon
local function memberStatus(key)
    local f = FDJ()
    local d = f and f.DB and f.DB[key]
    if not d then return {} end
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local pl = UnitLevel("player") or 1
    local out = {}
    for _, q in ipairs(d.quests or {}) do
        if (q.faction == nil or q.faction == "Both" or q.faction == faction) and forMyClass(q)
            and not q.hideFromMainList and not questDoneEver(q.id) then
            local code, stepId = nil, q.id
            if inLog(q.id) then
                code = "R"
            else
                local steps = {}
                for _, c in ipairs((f.QUEST_PREREQ_CHAINS and f.QUEST_PREREQ_CHAINS[q.id]) or {}) do steps[#steps + 1] = c end
                steps[#steps + 1] = { id = q.id, final = true, pickup = q.pickup, requires = q.requires, inside = q.startsInDungeon }
                local pick, same = pickStep(steps, logTitles())
                if same and pick then code = pick.final and "R" or nil; pick = nil end
                for _, st in ipairs(pick and { pick } or {}) do
                    do
                        stepId = st.id
                        local det = f.QUEST_PREREQ_DETAILS and f.QUEST_PREREQ_DETAILS[st.id]
                        local req = tonumber(st.requires or (det and det.requires)) or 0
                        if inLog(st.id) then code = isDone(st.id) and "t" or "d"
                        elseif req > pl then code = "L"
                        elseif st.final and (st.inside or (f.StartsInsideDungeon and select(2, pcall(f.StartsInsideDungeon, st.pickup)) == true)) then code = "I"
                        else code = "a" end
                        break
                    end
                end
            end
            if code then out[#out + 1] = { q = q.id, c = code, s = stepId, name = q.name } end
        end
    end
    return out
end
mod.MemberStatus = memberStatus
local groupDungeon = {}       -- [key] = { [Spieler] = { liste, at } }
mod.GroupDungeon = groupDungeon

-- Dungeons für das Menü: passend zur Stufe (etwas Spielraum), in Journal-Reihenfolge
function mod.DungeonList()
    local f = FDJ()
    if not (f and f.DB) then return nil end
    local pl = UnitLevel("player") or 1
    local out = {}
    for _, key in ipairs(f.ORDER or {}) do
        local d = f.DB[key]
        if d and d.quests and #d.quests > 0 then
            local lo, hi = tostring(d.level or ""):match("(%d+)%D+(%d+)")
            lo, hi = tonumber(lo), tonumber(hi)
            if not lo or (lo <= pl + 8 and hi >= pl - 3) then
                out[#out + 1] = { key = key, name = mod.DungeonName(key), level = d.level }
            end
        end
    end
    return out
end

function mod:StartDungeon(key)
    if planning then say("plane noch …") return end
    if not (FDJ() and FDJ().DB and FDJ().DB[key]) then say("Dungeon Journal fehlt oder kennt diesen Dungeon nicht.") return end
    if tour then mod:Stop(true) end
    dungeonKey = key
    wipe(costCache)
    wipe(groupDungeon)
    if mod.AskGroupDungeon then mod.AskGroupDungeon(key) end
    say("plane die Vorbereitung für " .. mod.DungeonName(key) .. " …")
    local ok, err = pcall(plan, false, "dungeon")
    if not ok then say("Fehler: " .. (tostring(err):gsub("|", "/"))) end
end

-- nach jedem Schritt: nächste Kettenglieder holen (leise neu planen)
local dungeonTimer
local function dungeonStep()
    if not (tour and tour.mode == "dungeon") then return end
    if dungeonTimer then dungeonTimer:Cancel() end
    dungeonTimer = C_Timer.NewTimer(2, function()
        dungeonTimer = nil
        if not (tour and tour.mode == "dungeon") or planning then return end
        dungeonKey = tour.dungeon or dungeonKey
        if mod.AskGroupDungeon then mod.AskGroupDungeon(dungeonKey) end
        tour = nil
        wipe(costCache)
        pcall(plan, true, "dungeon")
    end)
end

-- Abschnitt 4: Erfahrung grob schätzen (Classic-Werte: Stufe 10 ≈ 550, 30 ≈ 2650,
-- 50 ≈ 4750 EP); weit unter dir gibt es weniger
local function questXP(qlvl, pl)
    qlvl = tonumber(qlvl) or pl
    local xp = math.max(100, 105 * qlvl - 500)
    local diff = pl - qlvl
    if diff > 5 then xp = xp * math.max(0.1, 1 - (diff - 5) * 0.2) end
    return xp
end
mod.QuestXP = questXP
local function rested()
    local r = GetXPExhaustion and GetXPExhaustion()
    return type(r) == "number" and r > 0
end
local function mapName(map)
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(map)
    return info and info.name or ("Karte " .. tostring(map))
end

-- Zonen nach geschätzter Erfahrung pro Stunde: Quest-EP ÷ (Anreise + Arbeit)
local function rankZones(here)
    local avail = ns.QuestMap.AvailableQuests and ns.QuestMap.AvailableQuests()
    if not avail then return nil end
    local pl = UnitLevel("player") or 1
    local grey, isRested = greyLevel(pl), rested()
    local kill = (ns.Pace and ns.Pace.KillTime and ns.Pace.KillTime()) or 30
    local zones = {}
    for _, a in ipairs(avail) do
        local lvl = tonumber(a.level) or pl
        local sp = a.spots[1]
        if sp and lvl > grey and lvl <= pl + RED and not excluded[a.id] then
            local z = zones[sp.map] or { map = sp.map, n = 0, xp = 0, sx = 0, sy = 0 }
            zones[sp.map] = z
            local xp = questXP(lvl, pl)
            if isRested and ns.QuestMap.HasKillObjective and ns.QuestMap.HasKillObjective(a.id) then
                xp = xp * 1.4           -- ausgeruht: Gegner geben doppelt, grob 40 % mehr je Tötungsquest
            end
            z.n, z.xp = z.n + 1, z.xp + xp
            z.sx, z.sy = z.sx + sp.x, z.sy + sp.y
        end
    end
    local list = {}
    for _, z in pairs(zones) do
        if z.n >= 2 then
            local c = { map = z.map, x = z.sx / z.n, y = z.sy / z.n, key = "zone" .. z.map }
            local travel = (z.map == here.map) and 0 or (cost(here, c) or roughCost(here, c))
            local work = z.n * (8 * kill + 60)
            z.travel, z.work = travel, work
            z.rate = z.xp / ((travel + work) / 3600)
            list[#list + 1] = z
        end
    end
    table.sort(list, function(a, b) return a.rate > b.rate end)
    return list
end
mod.RankZones = rankZones

-- erwartete Quest-Erfahrung des laufenden Plans (jede Quest einmal)
function mod.PlanXP()
    if not tour then return 0 end
    local pl = UnitLevel("player") or 1
    local logLevel = {}
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.questID then logLevel[info.questID] = info.level end
    end
    local seen, xp = {}, 0
    for _, st in ipairs(tour.stops) do
        for _, q in ipairs(st.quests) do
            if not seen[q.id] then
                seen[q.id] = true
                xp = xp + questXP(q.level or logLevel[q.id] or pl, pl)
            end
        end
    end
    return xp
end

plan = function(quiet, mode)
    mode = mode or (tour and tour.mode) or "turnin"
    stage = "Questlog lesen"
    local quests, sel, skipped
    local here
    local zoneMap
    if mode == "best" then
        here = playerPos()
        if not here then say("eigene Position unbekannt (in einer Instanz?).") return end
        stage = "Zonen vergleichen"
        local list = rankZones(here)
        if list == nil then say("Questie fehlt – ohne Questie kennt How to Quest die Questgeber nicht.") return end
        if #list == 0 then say("keine Zone mit mindestens zwei passenden Quests gefunden.") return end
        say("beste Zonen nach Erfahrung pro Stunde" .. (rested() and " (ausgeruht eingerechnet)" or "") .. ":")
        for i = 1, math.min(3, #list) do
            local z = list[i]
            print(("  %d. |cffffd100%s|r – %d Quests, ≈ %d EP/h (Anreise %s)"):format(i, mapName(z.map), z.n,
                math.floor(z.rate / 100 + 0.5) * 100, fmtTime(z.travel)))
        end
        zoneMap = list[1].map
        mode = "zone"
    end
    if mode == "dungeon" then
        here = playerPos()
        if not here then say("eigene Position unbekannt (in einer Instanz?).") return end
        local info
        quests, info = dungeonQuests(dungeonKey)
        if quests == nil then say("Dungeon Journal fehlt oder kennt diesen Dungeon nicht.") return end
        local dn = mod.DungeonName(dungeonKey)
        if not quiet or #quests == 0 then
            say(("%s: %d von %d Quests bereit im Log."):format(dn, info.ready, info.total))
            if #info.inside > 0 then say("startet im Dungeon: " .. table.concat(info.inside, ", ")) end
            if #info.low > 0 then say("|cffff9933noch zu niedrig:|r " .. table.concat(info.low, ", ")) end
            if #info.nopos > 0 then say("|cff888888ohne bekannten Ort (selbst erledigen):|r " .. table.concat(info.nopos, ", ")) end
        end
        if #quests == 0 then
            if #info.nopos > 0 then
                say("|cffff9933für die übrigen Schritte kenne ich keinen Ort|r – die musst du selbst erledigen (siehe oben).")
            else
                say("|cff33ff33alles eingesammelt – bereit für " .. dn .. ".|r")
            end
            if tour then mod:Stop(true) end
            return
        end
    elseif mode == "zone" or mode == "log" or mode == "logzone" then
        here = here or playerPos()
        if not here then say("eigene Position unbekannt (in einer Instanz?).") return end
        zoneMap = zoneMap or here.map
        if mode == "log" then
            quests, skipped = zoneQuests(nil, true)
        elseif mode == "logzone" then
            -- Ben 01.12.: nur die Quests aus dem Log, die in diesem Gebiet liegen
            quests, skipped = zoneQuests(zoneMap, true)
        else
            quests, skipped = zoneQuests(zoneMap)
        end
        if quests == nil then say("Questie fehlt – ohne Questie kennt How to Quest die Questgeber nicht.") return end
        if #quests == 0 then
            say((mode == "log" or mode == "logzone") and "für deine Quests ist hier gerade nichts zu erledigen oder abzugeben."
                or "in dieser Zone gibt es gerade nichts anzunehmen oder abzugeben.")
            return
        end
        if skipped and skipped > 0 and not quiet then
            say(skipped .. " weitere Quests passen nicht mehr ins Questlog.")
        end
    else
        quests, sel = wanted()
        if #quests == 0 then
            if not quiet then
                say(sel and "keine der ausgewählten Quests ist fertig." or "keine fertigen Quests im Questlog.")
            end
            return
        end
    end
    stage = "eigene Position"
    here = here or playerPos()
    if not here then say("eigene Position unbekannt (in einer Instanz?).") return end
    stage = "Abgabeorte aus Questie"
    local stops, err, missing = buildStops(quests, here, (mode == "zone" or mode == "logzone") and zoneMap or nil)
    if not stops then say(err) return end
    if #stops == 0 then say("für keine der Quests ist ein Abgabeort bekannt.") return end
    stage = "Route vorbereiten"
    local cut = 0
    while #stops > MAX_STOPS do table.remove(stops); cut = cut + 1 end
    if not quiet then
        say(("plane %d Stopps für %d Quests …"):format(#stops, #quests))
    end
    planning = coroutine.create(function()
        local ordered, total = solve(here, stops)
        tour = { stops = ordered, total = total, missing = missing, allDone = not sel, mode = mode, zoneMap = zoneMap,
            dungeon = mode == "dungeon" and dungeonKey or nil }
        for _, q in ipairs(doneQuests()) do knownDone[q.id] = true end
        if mode == "zone" or mode == "log" or mode == "logzone" then fixHubOrder(here) end
        if cut > 0 then say(cut .. " Stopps passten nicht mehr in die Route (höchstens " .. MAX_STOPS .. ").") end
        report()
        guide(quiet)
        live.eta, live.legs = nil, nil
        saveTour()
        if not quiet then pushHistory() end
        mod.RefreshQuestTracker()
        mod:UpdateTracker(true)
        pcall(mod.UpdateArrow, mod)
    end)
    driver:Show()
end

-- Bericht zum Kopieren (Ben 30.11.: Chat lässt sich nicht kopieren)
function mod:Report(err, trace)
    local L = {}
    local function add(...) local t = {} for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end L[#L + 1] = table.concat(t, " ") end
    add("How to Quest – Bericht", date and date("%Y-%m-%d %H:%M") or "")
    add("Version:", C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("HowToQuest", "Version") or "?")
    if err then add("Schritt:", stage); add("Fehler:", err) end
    if trace and trace ~= "" then add("Stapel:"); add(trace) end
    add("Shortest Path:", spf() and "ja" or "nein", "· Questie-DB:", (ns.QuestMap and ns.QuestMap.DBReady and select(2, pcall(ns.QuestMap.DBReady))) and "ja" or "nein")
    if ns.QuestMap and ns.QuestMap.ZoneCount then add("Zonentabelle:", ns.QuestMap.ZoneCount(), "Einträge") end
    local okP, here = pcall(playerPos)
    add("Position:", okP and here and (here.map .. " " .. ("%.3f %.3f"):format(here.x, here.y)) or ("? " .. tostring(here)))
    local okQ, list = pcall(doneQuests)
    if okQ then
        add("Fertige Quests:", #list)
        for _, q in ipairs(list) do
            local okS, spots = pcall(ns.QuestMap.TurnInSpots, q.id)
            local where
            if not okS then where = "FEHLER " .. tostring(spots)
            elseif spots == nil then where = "keine Questie-Daten"
            elseif #spots == 0 then where = "kein Abgabeort"
            else where = #spots .. " Orte, z. B. " .. tostring(spots[1].who) .. " @" .. spots[1].map .. (" %.3f %.3f"):format(spots[1].x, spots[1].y) end
            add("  ", q.id, q.title, "→", where)
        end
    else
        add("Questlog lesen: FEHLER", list)
    end
    ns.ShowCopy("How to Quest – Bericht", table.concat(L, "\n"))
end

if StaticPopupDialogs then
    StaticPopupDialogs["HOWTOQUEST_REPLAN"] = {
        text = "Rundreise neu berechnen?\nDie aktuelle Reihenfolge wird ersetzt.",
        button1 = "Neu berechnen", button2 = "Abbrechen",
        OnAccept = function() mod:Replan() end,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }
end

-- ausdrücklich neu rechnen: alle fertigen (wenn so gestartet) bzw. die Quests der Route
function mod:Replan()
    if planning then say("plane noch …") return end
    local allDone = tour and tour.allDone
    wipe(picked)
    if tour and not allDone then
        for _, st in ipairs(tour.stops) do for _, q in ipairs(st.quests) do picked[q.id] = true end end
    end
    local mode = tour and tour.mode
    tour = nil
    wipe(costCache)
    say("berechne die Route neu …")
    local ok, err = pcall(plan, false, mode)
    if not ok then say("Fehler: " .. (tostring(err):gsub("|", "/"))) end
end

function mod:Start(mode)
    if planning then say("plane noch …") return end
    if tour then
        if StaticPopup_Show then StaticPopup_Show("HOWTOQUEST_REPLAN") else mod:Replan() end
        return
    end
    wipe(costCache)                -- frisch rechnen (Flugpunkte/Ruhestein können sich geändert haben)
    say(mode == "zone" and "plane den Levelplan für diese Zone …"
        or mode == "log" and "plane deine aktuellen Quests (erledigen + abgeben) …"
        or mode == "logzone" and "plane deine Quests in diesem Gebiet …" or "suche fertige Quests …")
    -- 30.11.: Fehler nicht still schlucken (BugGrabber), sondern zeigen –
    -- jede Zeile einzeln und ohne |-Zeichen (sonst frisst der Chat sie)
    local trace
    local ok, err = xpcall(plan, function(e)
        trace = debugstack and debugstack(2, 4, 0) or ""
        return tostring(e)
    end, false, mode)
    if not ok then
        local function clean(x) return (tostring(x):gsub("|", "/")) end
        say("Fehler im Schritt „" .. stage .. "“ – Bericht im Kopierfenster.")
        mod:Report(err, trace)
    end
end

function mod:Stop(quiet)
    planning = nil
    driver:Hide()
    local had = tour ~= nil
    tour = nil
    wipe(excluded)
    if ns.db.tour then ns.db.tour.saved = nil end
    if mod.RefreshQuestTracker then mod.RefreshQuestTracker() end
    local api = spf()
    if api and api.Cancel then pcall(api.Cancel, OWNER) end
    if tf then tf:Hide() end
    if mod.ShowSPF then pcall(mod.ShowSPF) end
    if mod.UpdateArrow then pcall(mod.UpdateArrow, mod) end
    if had and not quiet then say("beendet.") end
end

function mod:Active() return tour ~= nil end

---------------------------------------------------------------------------
-- Auswahl
---------------------------------------------------------------------------
function mod:IsPicked(id) return picked[id] == true end
function mod:TogglePick(id)
    picked[id] = (not picked[id]) or nil
    local n = 0
    for _ in pairs(picked) do n = n + 1 end
    say(n > 0 and (n .. " Quest(s) ausgewählt – Kartenknopf im Questtracker startet die Rundreise.")
        or "keine Auswahl – die Rundreise nimmt alle fertigen Quests.")
    if mod.RefreshQuestTracker then mod.RefreshQuestTracker() end
end
function mod:ClearPicks() wipe(picked) end

-- Zustand einer Quest für Tracker und Menü
function mod:QuestState(id)
    if tour then
        if excluded[id] then return "excluded" end
        for _, st in ipairs(tour.stops) do
            for _, q in ipairs(st.quests) do if q.id == id then return "tour" end end
        end
    end
    if picked[id] then return "picked" end
end

local function requestTrackerRefresh()
    ns.Changed()
end
mod.RefreshQuestTracker = requestTrackerRefresh

---------------------------------------------------------------------------
-- Abgabe → Rest neu sortieren
---------------------------------------------------------------------------
local replanTimer
local function onTurnedIn(_, questID)
    picked[questID] = nil
    if not tour then return end
    if tour.mode == "dungeon" then dungeonStep() return end
    local hit = false
    for i = #tour.stops, 1, -1 do
        local st = tour.stops[i]
        for k = #st.quests, 1, -1 do
            if st.quests[k].id == questID and st.quests[k].act ~= "accept" then table.remove(st.quests, k); hit = true end
        end
        if #st.quests == 0 then table.remove(tour.stops, i); tour.doneStops = (tour.doneStops or 0) + 1 end
    end
    if not hit then return end
    if replanTimer then replanTimer:Cancel() end
    -- mehrere Abgaben beim selben NPC abwarten
    replanTimer = C_Timer.NewTimer(1.5, function()
        replanTimer = nil
        continueTour()            -- Reihenfolge bleibt, nur der erledigte Stopp fällt weg
    end)
end

---------------------------------------------------------------------------
-- Rundreise-Fenster (Ben 30.11.): dort, wo Blizzards Questtracker sitzt –
-- aktueller Stopp mit den Reiseschritten, danach die restlichen Stopps,
-- unten die Gesamtzeit für alles.
---------------------------------------------------------------------------
local WHITE = "Interface\\Buttons\\WHITE8x8"
local TALK = 15            -- Sekunden je Stopp fürs Abgeben (grob)
local FONT_SIZE = 13       -- Ben 30.11.: größer als die kleine Standardschrift
local MODES = {            -- Shortest-Path-Schritt → Text
    { "hearth", "Ruhestein" }, { "teleport", "Teleport" }, { "portal", "Portal" },
    { "boat", "Schiff" }, { "ship", "Schiff" }, { "zeppelin", "Zeppelin" }, { "tram", "Tiefenbahn" },
    { "lift", "Aufzug" }, { "elevator", "Aufzug" },
    { "fly", "Flug" }, { "flight", "Flug" }, { "taxi", "Flug" },
    { "walk", "Laufen" }, { "run", "Laufen" }, { "ride", "Reiten" }, { "mount", "Reiten" },
}
local function modeText(m)
    m = tostring(m or ""):lower()
    for _, e in ipairs(MODES) do if m:find(e[1], 1, true) then return e[2] end end
    return m ~= "" and m or "Weg"
end

-- Ben 02.12.: Schritte als Anweisung statt „Laufen nach Ironforge“ –
-- wohin laufen (Flugmeister, Hafen …), wohin fliegen, und am Ende zum NPC
local GOTO = {
    Flug = "zum Flugmeister", Schiff = "zum Hafen", Zeppelin = "zum Zeppelinturm",
    Tiefenbahn = "zur Tiefenbahn", Portal = "zum Portal", Aufzug = "zum Aufzug",
}
-- Ben 02.12. (Entwurf 2): klare Sätze in Du-Form, keine Koordinaten – den Weg
-- zeigt der Pfeil (Shortest Path bzw. Spiel-Wegpunkt)
local function legText(steps, i, st)
    local leg, nxt = steps[i], steps[i + 1]
    local m = modeText(leg.mode)
    local to = leg.to and tostring(leg.to) or nil
    local verb = (m == "Reiten") and "Reite" or "Lauf"
    if m == "Laufen" or m == "Reiten" then
        local nm = nxt and modeText(nxt.mode)
        if nm and GOTO[nm] then
            return verb .. " " .. GOTO[nm] .. (to and (" in " .. to) or "")
        end
        if not nxt and st then
            local onlyDo = true
            for _, q in ipairs(st.quests or {}) do if q.act ~= "do" then onlyDo = false end end
            if onlyDo then return verb .. " zum Zielgebiet" end
            return verb .. " zu " .. st.who
        end
        return verb .. (to and (" nach " .. to) or " weiter")
    elseif m == "Flug" then return "Flieg nach " .. (to or "?")
    elseif m == "Ruhestein" then return "Benutze deinen Ruhestein" .. (to and (" (" .. to .. ")") or "")
    elseif m == "Schiff" then return "Nimm das Schiff nach " .. (to or "?")
    elseif m == "Zeppelin" then return "Nimm den Zeppelin nach " .. (to or "?")
    elseif m == "Tiefenbahn" then return "Nimm die Tiefenbahn nach " .. (to or "?")
    elseif m == "Portal" or m == "Teleport" then return "Nimm das " .. m .. " nach " .. (to or "?")
    end
    return m .. (to and (" nach " .. to) or "")
end

local rows = {}

local function row(i)
    if rows[i] then return rows[i] end
    local r = tf.content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r:SetFont(STANDARD_TEXT_FONT, FONT_SIZE, "")
    r:SetJustifyH("LEFT")
    r:SetWordWrap(true)
    r:SetWidth(tf:GetWidth() - 16)
    rows[i] = r
    return r
end

local function buildTracker()
    local db = ns.db.tour or {}
    ns.db.tour = db
    tf = CreateFrame("Frame", "HowToQuestTracker", UIParent, "BackdropTemplate")
    tf:SetSize(math.min(520, math.max(240, db.width or 320)), 120)   -- Ben 03.12.: zu breit gezogene Fenster einfangen
    tf:SetFrameStrata("MEDIUM")
    tf:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    tf:SetBackdropColor(0.04, 0.035, 0.03, 0.88)
    if ns.Accent then tf:SetBackdropBorderColor(ns.Accent(0.6)) else tf:SetBackdropBorderColor(0.6, 0.5, 0.3, 1) end
    if db.point then
        tf:SetPoint(db.point[1], UIParent, db.point[3], db.point[4], db.point[5])
    else
        tf:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -60, -260)   -- Blizzards Trackerplatz
    end
    ns.StyleFrame(tf, 18)
    tf.title = tf:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tf.title:SetPoint("TOPLEFT", 8, -7)
    tf.title:SetTextColor(ns.Accent())
    tf.title:SetText("How to Quest")
    tf.title:SetFont(STANDARD_TEXT_FONT, FONT_SIZE + 2, "")
    tf.total = tf:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    tf.total:SetPoint("TOPRIGHT", -66, -7)
    -- Ben 02.12.: Meldungen gehen in einen Verlauf statt in den Chat – Knopf dafür
    local lg = CreateFrame("Button", nil, tf)
    lg:SetSize(16, 16)
    lg:SetPoint("TOPRIGHT", -46, -5)
    lg:SetNormalTexture("Interface\\Icons\\INV_Misc_Note_01")
    lg:GetNormalTexture():SetTexCoord(0.08, 0.92, 0.08, 0.92)
    lg:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    lg:SetScript("OnClick", function() if ns.ToggleLog then ns.ToggleLog() end end)
    lg:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Verlauf der Meldungen", 1, 1, 1)
        GameTooltip:AddLine("/htqlog chat – zusätzlich im Chat", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    lg:SetScript("OnLeave", GameTooltip_Hide)
    tf.total:SetFont(STANDARD_TEXT_FONT, FONT_SIZE + 1, "")
    local x = CreateFrame("Button", nil, tf)
    x:SetSize(16, 16)
    x:SetPoint("TOPRIGHT", -5, -5)
    x:SetNormalFontObject("GameFontNormal")
    x:SetText("×")
    x:SetScript("OnClick", function() mod:Stop() end)
    x:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Rundreise beenden", 1, 1, 1)
        GameTooltip:Show()
    end)
    x:SetScript("OnLeave", GameTooltip_Hide)
    -- Ben 30.11.: neu gerechnet wird nur auf Knopfdruck
    local rb = CreateFrame("Button", nil, tf)
    rb:SetSize(16, 16)
    rb:SetPoint("RIGHT", x, "LEFT", -4, 0)
    rb:SetNormalTexture("Interface\\Buttons\\UI-RefreshButton")
    rb:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    rb:SetScript("OnClick", function() mod:Start() end)
    rb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Route neu berechnen", 1, 1, 1)
        GameTooltip:AddLine("ersetzt die aktuelle Reihenfolge (mit Nachfrage)", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    rb:SetScript("OnLeave", GameTooltip_Hide)
    local line = tf:CreateTexture(nil, "ARTWORK")
    line:SetTexture(WHITE)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", 6, -26)
    line:SetPoint("TOPRIGHT", -6, -26)
    if ns.Accent then line:SetVertexColor(ns.Accent(0.4)) else line:SetVertexColor(0.6, 0.5, 0.3, 0.4) end
    -- Ben 30.11.: Höchstgröße, darüber scrollen; unten rechts Breite/Höhe ziehen
    local sf = CreateFrame("ScrollFrame", nil, tf)
    sf:SetPoint("TOPLEFT", 0, -30)
    sf:SetPoint("BOTTOMRIGHT", -2, 4)
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(tf:GetWidth() - 2, 10)
    sf:SetScrollChild(content)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local range = self:GetVerticalScrollRange() or 0
        local v = math.max(0, math.min(range, (self:GetVerticalScroll() or 0) - delta * 40))
        self:SetVerticalScroll(v)
    end)
    tf.scroll, tf.content = sf, content
    tf:SetResizable(true)
    if tf.SetResizeBounds then tf:SetResizeBounds(240, 70, 520, 1400)
    elseif tf.SetMinResize then tf:SetMinResize(240, 70); tf:SetMaxResize(520, 1400) end
    local grip = CreateFrame("Button", nil, tf)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -1, 1)
    grip:SetFrameLevel((tf:GetFrameLevel() or 1) + 20)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() tf.sizing = true; tf:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        tf:StopMovingOrSizing()
        tf.sizing = false
        -- Ben 02.12.: gezogene Größe bleibt (sprang vorher auf die Inhaltshöhe zurück)
        db.width, db.maxH = math.floor(tf:GetWidth()), math.floor(tf:GetHeight())
        db.fixedH = db.maxH
        -- Ben 03.12.: im Navi-Modus verschwand das Fenster nach dem Ziehen
        -- (es gab keine Rundreise → „ausblenden“). Jetzt passend neu zeichnen.
        if tour then mod:UpdateTracker() else pcall(mod.UpdateNaviOnly, mod) end
    end)
    grip:RegisterForClicks("RightButtonUp")
    grip:SetScript("OnClick", function()
        db.fixedH, db.width = nil, nil
        tf:SetWidth(320)
        say("Rundreise-Fenster: Größe zurückgesetzt, Höhe passt sich wieder dem Inhalt an.")
        if tour then mod:UpdateTracker() else pcall(mod.UpdateNaviOnly, mod) end
    end)
    grip:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Ziehen: Größe ändern (bleibt so)", 1, 1, 1)
        GameTooltip:AddLine("Rechtsklick: Größe zurücksetzen", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", GameTooltip_Hide)
    tf:SetScript("OnSizeChanged", function(self, w)
        if self.content then self.content:SetWidth(w - 2) end
        if self.sizing then mod:UpdateTracker() end
    end)
    -- Ben 30.11.: jederzeit frei verschiebbar (Linksklick ziehen)
    tf:SetMovable(true)
    tf:SetClampedToScreen(true)
    tf:EnableMouse(true)
    tf:RegisterForDrag("LeftButton")
    tf:SetScript("OnDragStart", function(self) self:StartMoving() end)
    tf:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint(1)
        db.point = { p, "UIParent", rp, x, y }
    end)
    tf:Hide()
end

-- Zeit bis zum aktuellen Stopp und (seltener) die einzelnen Schritte dorthin
local function refreshLive(force)
    if not (tour and tour.stops[1]) then return end
    local t = GetTime()
    if not force and t - live.at < 2 then return end
    live.at = t
    local here = playerPos()
    local st = tour.stops[1]
    if not here then return end
    local api = spf()
    if api and api.Estimate then
        local ok, s = pcall(api.Estimate, here.map, here.x, here.y, st.map, st.x, st.y)
        if ok and type(s) == "number" then live.eta = s end
        if api.EstimateDetail and (force or t - live.detailAt > 5) then
            live.detailAt = t
            local okD, d = pcall(api.EstimateDetail, here.map, here.x, here.y, st.map, st.x, st.y)
            if okD and type(d) == "table" and type(d.legs) == "table" then live.legs = d.legs end
        end
    else
        live.eta = roughCost(here, st)
        live.legs = nil
    end
end

-- einzelne Quest heraus / wieder hinein (Questtracker-Menü)
function mod:RemoveQuest(id)
    if not tour then return end
    for i, st in ipairs(tour.stops) do
        for k, q in ipairs(st.quests) do
            if q.id == id then
                if #st.quests == 1 then return mod:RemoveStop(i) end
                table.remove(st.quests, k)
                excluded[id] = true
                say((q.title or "Quest") .. " aus der Rundreise genommen.")
                mod:UpdateTracker(true)
                mod.RefreshQuestTracker()
                return
            end
        end
    end
end
-- neuen Stopp dort einfügen, wo er am wenigsten Umweg kostet; gleicher Ort = dazulegen
local function insertStop(ns1, here, minIndex)
    minIndex = minIndex or 1
    for i, st in ipairs(tour.stops) do
        if i >= minIndex and st.key == ns1.key then
            for _, q in ipairs(ns1.quests) do st.quests[#st.quests + 1] = q end
            return st, nil
        end
    end
    local bestI, bestC
    for i = math.max(1, minIndex), #tour.stops + 1 do
        local prev = (i == 1) and here or tour.stops[i - 1]
        local nxt = tour.stops[i]
        local c = legBetween(prev, ns1) + (nxt and (legBetween(ns1, nxt) - (nxt.leg or 0)) or 0)
        if not bestC or c < bestC then bestI, bestC = i, c end
    end
    local prev = (bestI == 1) and here or tour.stops[bestI - 1]
    ns1.leg = legBetween(prev, ns1)
    table.insert(tour.stops, bestI, ns1)
    local nxt = tour.stops[bestI + 1]
    if nxt then nxt.leg = legBetween(ns1, nxt) end
    return ns1, bestI
end
mod.InsertStop = insertStop

local function lastWorkFor(npcKey, exceptId)
    local L = 0
    if not npcKey then return 0 end
    for i, st in ipairs(tour.stops) do
        for _, q in ipairs(st.quests) do
            if q.act == "do" and q.finNpc == npcKey and q.id ~= exceptId then L = i end
        end
    end
    return L
end

-- Abgabe-Stopps, die vor offenen Aufträgen desselben NPC liegen, hinter den letzten
-- Auftrag schieben – außer man ist dort sowieso (Stopp nimmt auch Quests an)
fixHubOrder = function(here)
    local moved = true
    local guard = 0
    while moved and guard < 50 do
        moved, guard = false, guard + 1
        for i, st in ipairs(tour.stops) do
            local onlyTurnIn = true
            for _, q in ipairs(st.quests) do if q.act then onlyTurnIn = false break end end
            local K = npcOf(st.key)
            if onlyTurnIn and K and lastWorkFor(K) > i then
                table.remove(tour.stops, i)
                local nxt = tour.stops[i]
                if nxt then nxt.leg = legBetween(i > 1 and tour.stops[i - 1] or here, nxt) end
                insertStop(st, here, lastWorkFor(K) + 1)
                moved = true
                break
            end
        end
    end
end
mod.FixHubOrder = fixHubOrder

function mod:IncludeQuest(id)
    if not tour then return end
    excluded[id] = nil
    local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id) or tostring(id)
    local here = playerPos()
    local stops = buildStops({ { id = id, title = title } }, here)
    local ns1 = stops and stops[1]
    if not ns1 then say("für diese Quest ist kein Abgabeort bekannt.") return end
    -- erst nach den restlichen Aufträgen desselben Questgebers abgeben
    local minI = lastWorkFor(npcOf(ns1.key), id) + 1
    if minI > 1 then
        local _, at = insertStop(ns1, here, minI)
        say(title .. " ist fertig – Abgabe nach den restlichen Aufträgen von " .. (ns1.who or "dort") .. ".")
        return continueTour()
    end
    -- schon ein Stopp beim selben NPC? dann dazulegen
    for _, st in ipairs(tour.stops) do
        if st.key == ns1.key then
            st.quests[#st.quests + 1] = ns1.quests[1]
            say(title .. " kommt dazu (bei " .. st.who .. ").")
            return continueTour()
        end
    end
    -- sonst dort einfügen, wo es am wenigsten Umweg kostet
    local bestI, bestC
    for i = 1, #tour.stops + 1 do
        local prev = (i == 1) and here or tour.stops[i - 1]
        local nxt = tour.stops[i]
        local c = legBetween(prev, ns1) + (nxt and (legBetween(ns1, nxt) - (nxt.leg or 0)) or 0)
        if not bestC or c < bestC then bestI, bestC = i, c end
    end
    local prev = (bestI == 1) and here or tour.stops[bestI - 1]
    ns1.leg = legBetween(prev, ns1)
    table.insert(tour.stops, bestI, ns1)
    local nxt = tour.stops[bestI + 1]
    if nxt then nxt.leg = legBetween(ns1, nxt) end
    say(title .. " kommt dazu – als Stopp " .. bestI .. ".")
    continueTour()
end

-- Stopp idx als Nächstes anfahren; übrige Reihenfolge bleibt (Ben 30.11.)
function mod:MakeNext(idx, why)
    if not (tour and tour.stops[idx]) or idx == 1 then return end
    local st = table.remove(tour.stops, idx)
    local nxt = tour.stops[idx]                         -- rückt nach
    if nxt then nxt.leg = legBetween(tour.stops[idx - 1], nxt) end
    local old1 = tour.stops[1]
    table.insert(tour.stops, 1, st)
    local here = playerPos()
    st.leg = here and legBetween(here, st) or st.leg
    if old1 then old1.leg = legBetween(st, old1) end
    say((why or "als Nächstes: ") .. st.who .. ".")
    continueTour()
end

-- Abstecher: späterer Stopp in Laufnähe, aktueller deutlich weiter weg → vorziehen
local NEAR = 45            -- Sekunden Luftlinie (~300 m)
local function checkDetour()
    if not (tour and #tour.stops > 1) or planning then return end
    local here = playerPos()
    if not here then return end
    local curC = roughCost(here, tour.stops[1])
    if curC <= NEAR * 2 then return end
    local bestI, bestC
    for i = 2, #tour.stops do
        local c = roughCost(here, tour.stops[i])
        if c <= NEAR and (not bestC or c < bestC) then bestI, bestC = i, c end
    end
    if bestI then mod:MakeNext(bestI, "Abstecher – liegt direkt neben dir: ") end
end
mod.CheckDetour = checkDetour

-- Abgabe, bei der Mitspieler noch nicht fertig sind: erst etwas anderes machen
local waitMoved = {}
local function stopWaits(st)
    local any = false
    for _, q in ipairs(st.quests) do
        if q.act == "accept" or q.act == "do" then return false end
        if waitingFor(q.id) then any = true else return false end
    end
    return any
end
function mod:CheckGroupWait()
    if not (tour and #tour.stops > 1) or planning then return end
    local st = tour.stops[1]
    if not stopWaits(st) then return end
    local t = GetTime()
    if waitMoved[st.key] and t - waitMoved[st.key] < 60 then return end
    for j = 2, #tour.stops do
        if not stopWaits(tour.stops[j]) then
            waitMoved[st.key] = t
            mod:MakeNext(j, "Mitspieler sind mit der Abgabe noch nicht fertig – vorher: ")
            return
        end
    end
end
function mod:GroupChanged()
    if not tour then return end
    mod:CheckGroupWait()
    if mod.UpdateTracker then mod:UpdateTracker(true) end
end

-- Stopp aus der Rundreise nehmen (Ben 30.11.: „die wollen wir nicht“)
function mod:RemoveStop(idx)
    if not (tour and tour.stops[idx]) then return end
    local st = table.remove(tour.stops, idx)
    for _, q in ipairs(st.quests) do excluded[q.id] = true; picked[q.id] = nil end
    say(st.who .. " aus der Rundreise genommen.")
    local nxt = tour.stops[idx]
    if nxt and idx > 1 then nxt.leg = legBetween(tour.stops[idx - 1], nxt) end
    continueTour()
end

-- Schritte zum aktuellen Stopp: beim ersten Blick merken, erledigte abhaken
local legMemo = { key = nil, legs = nil, manual = {} }
local function stepList(st)
    if legMemo.key ~= st.key then legMemo.key, legMemo.legs, legMemo.manual = st.key, nil, {} end
    local cur = live.legs
    if cur and #cur > 0 and (not legMemo.legs or #cur > #legMemo.legs) then
        legMemo.legs = cur                -- längste Fassung = ganze Strecke
    end
    local all = legMemo.legs or cur or {}
    local doneN = 0
    if cur and #cur > 0 and #all >= #cur then
        doneN = #all - #cur               -- vorne fehlende Schritte = geschafft
        -- Liste hat sich geändert (andere Strecke)? dann frisch merken
        if tostring(all[doneN + 1] and all[doneN + 1].mode) ~= tostring(cur[1].mode) then
            legMemo.legs, all, doneN = cur, cur, 0
        end
    end
    return all, doneN
end

local hits = {}
local function hit(i)
    if hits[i] then return hits[i] end
    local b = CreateFrame("Button", nil, tf.content)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(WHITE)
    hl:SetAllPoints()
    hl:SetVertexColor(1, 0.85, 0.4, 0.10)
    b:SetScript("OnClick", function(self, button)
        -- Ben 02.12. (Entwurf 2): Linksklick klappt einen Stopp auf (Questdetails),
        -- „Als Nächstes“ und „Auf Karte“ sind eigene Knöpfe darin
        if self.kind == "stop" and button == "RightButton" then mod:RemoveStop(self.idx)
        elseif self.kind == "stop" then
            tour.open = tour.open or {}
            local st = tour.stops[self.idx]
            if st then tour.open[st] = not tour.open[st] or nil end
            mod:UpdateTracker()
        elseif self.kind == "next" then mod:MakeNext(self.idx)
        elseif self.kind == "map" then
            local st = tour.stops[self.idx]
            if st then
                blizzWaypoint(st)
                if OpenWorldMap then pcall(OpenWorldMap, st.map) end
            end
        elseif self.kind == "log" then
            -- Questlog an der ersten Quest des Stopps öffnen, die du schon hast
            local st = tour.stops[self.idx]
            local qid
            for _, q in ipairs(st and st.quests or {}) do
                if C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(q.id) then qid = q.id break end
            end
            if qid and QuestMapFrame_OpenToQuestDetails then
                pcall(QuestMapFrame_OpenToQuestDetails, qid)
            elseif qid and ToggleQuestLog then
                pcall(ToggleQuestLog)
            else
                say("diese Quest hast du noch nicht im Questlog – erst beim NPC annehmen.")
            end
        elseif self.kind == "resume" then
            tour.paused, tour.naviGone = nil, nil
            pcall(guide, true)
            mod:UpdateTracker(true)
        elseif self.kind == "group" then
            tour.groupOpen = not tour.groupOpen or nil
            mod:UpdateTracker()
        elseif self.kind == "step" then
            legMemo.manual[self.idx] = not legMemo.manual[self.idx] or nil
            mod:UpdateTracker()
        end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        if self.kind == "stop" then
            GameTooltip:AddLine("Linksklick: Questdetails auf-/zuklappen", 1, 1, 1)
            GameTooltip:AddLine("Rechtsklick: aus der Rundreise nehmen", 1, 1, 1)
        elseif self.kind == "next" then GameTooltip:AddLine("Diesen Stopp als Nächstes anfahren", 1, 1, 1)
        elseif self.kind == "map" then GameTooltip:AddLine("Auf der Karte zeigen und Wegpunkt setzen", 1, 1, 1)
        elseif self.kind == "log" then GameTooltip:AddLine("Quest im Questlog öffnen", 1, 1, 1)
        elseif self.kind == "group" then GameTooltip:AddLine("Klick: ganze Liste der Gruppe auf-/zuklappen", 1, 1, 1)
        elseif self.kind == "resume" then GameTooltip:AddLine("Navi verlassen und die Rundreise weiterführen", 1, 1, 1)
        else
            GameTooltip:AddLine("Klick: Schritt abhaken", 1, 1, 1)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    -- Ziehen am Fenster soll auch über den Zeilen gehen
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function() tf:StartMoving() end)
    b:SetScript("OnDragStop", function() local f = tf:GetScript("OnDragStop"); if f then f(tf) end end)
    hits[i] = b
    return b
end

local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14|t "
-- Ben 02.12. (Entwurf 2): Spiel-Optik statt Textliste
local ICON_ACCEPT = "Interface\\GossipFrame\\AvailableQuestIcon"
local ICON_TURNIN = "Interface\\GossipFrame\\ActiveQuestIcon"
local ICON_DO = "Interface\\Icons\\Ability_DualWield"
local ARROW = "|TInterface\\ChatFrame\\ChatFrameExpandArrow:12:12|t "
local DOT = "|TInterface\\Common\\Indicator-Gray:10:10|t "
local OPEN = "|TInterface\\Buttons\\UI-MinusButton-Up:12:12|t "
local CLOSED = "|TInterface\\Buttons\\UI-PlusButton-Up:12:12|t "

local function stopIcon(st, size)
    local acc, give, work = false, false, false
    for _, q in ipairs(st.quests) do
        if q.act == "accept" then acc = true elseif q.act == "do" then work = true else give = true end
    end
    local tex = give and ICON_TURNIN or acc and ICON_ACCEPT or work and ICON_DO or ICON_TURNIN
    local tc = tex == ICON_DO and ":0:0:64:64:5:59:5:59" or ""
    return ("|T%s:%d:%d%s|t"):format(tex, size, size, tc)
end

-- Questdetails eines Stopps: Ziele (mit Fortschritt, wenn im Log), Stufe
local function stopDetails(st)
    local out = {}
    for _, q in ipairs(st.quests) do
        local verb = q.act == "accept" and "Annehmen" or q.act == "do" and "Erledigen" or "Abgeben"
        out[#out + 1] = { ("|cffc8b892%s:|r %s%s"):format(verb, q.title or ("Quest " .. q.id),
            q.level and (" |cff8c7a5c(Stufe " .. q.level .. ")|r") or ""), 0 }
        local logIdx = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(q.id)
        local objs = logIdx and C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(q.id)
        if objs and #objs > 0 then
            for _, o in ipairs(objs) do
                if o.text and o.text ~= "" then
                    out[#out + 1] = { (o.finished and CHECK or "• ") .. o.text, 10, o.finished }
                end
            end
        elseif q.act == "do" and q.objName then
            out[#out + 1] = { "• " .. q.objName, 10 }
        end
    end
    return out
end

-- Gruppenzeile: zeigt, was gerade wichtig ist (Ben 02.12.)
local ACTW = { a = "auch annehmen", d = "noch nicht fertig", t = "noch abgeben" }
local function groupLines(st)
    if not (tour.mode == "dungeon" and tour.dungeon and mod.GroupDungeon) then return nil end
    local gd = mod.GroupDungeon[tour.dungeon]
    if not gd then return nil end
    local here = {}
    for _, q in ipairs(st.quests) do here[q.id] = true end
    local short, full = {}, {}
    for who, e in pairs(gd) do
        local col = "|cfff58cba" .. who .. "|r"
        local open, prio, behind = 0, nil, nil
        for _, it in ipairs(e.list) do
            if ACTW[it.c] then
                open = open + 1
                full[#full + 1] = ("%s: %s » %s %s"):format(col, qTitle(it.q), qTitle(it.s),
                    it.c == "a" and "annehmen" or it.c == "t" and "abgeben" or "erledigen")
                if here[it.s] and not prio then prio = ("%s: %s %s"):format(col, qTitle(it.s), ACTW[it.c]) end
                if it.c == "d" and not behind then behind = ("%s: %s noch nicht fertig"):format(col, qTitle(it.s)) end
            end
        end
        short[#short + 1] = prio or behind
            or (open > 0 and ("%s: %d %s fehlen"):format(col, open, open == 1 and "Quest" or "Quests"))
            or (col .. " ist bereit " .. CHECK)
    end
    if #short == 0 then return nil end
    table.sort(short); table.sort(full)
    return short, full
end

function mod:UpdateTracker(force)
    if not tour or not tour.stops[1] then
        if tf and not tf.naviOnly then tf:Hide() end
        return
    end
    if not tf then buildTracker() end
    tf.naviOnly = nil
    if tf.card then tf.card:Show() end
    refreshLive(force)
    tour.open = tour.open or {}
    local W = tf:GetWidth() - 18
    local y = -2
    local n, h = 0, 0
    local function put(text, r, g, b, indent, size)
        n = n + 1
        local fs = row(n)
        fs:SetFont(STANDARD_TEXT_FONT, size or FONT_SIZE, "")
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", 8 + (indent or 0), y)
        fs:SetWidth(W - (indent or 0))
        fs:SetText(text)
        fs:SetTextColor(r or 1, g or 1, b or 1)
        fs:Show()
        y = y - (fs:GetStringHeight() or 12) - 3
        return fs
    end
    local function area(kind, idx, top, x1, x2)
        h = h + 1
        local b = hit(h)
        b.kind, b.idx = kind, idx
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", tf.content, "TOPLEFT", x1 or 4, top + 1)
        if x2 then
            b:SetPoint("BOTTOMRIGHT", tf.content, "TOPLEFT", x2, y + 2)
        else
            b:SetPoint("BOTTOMRIGHT", tf.content, "TOPRIGHT", -4, y + 2)
        end
        b:Show()
    end
    -- Knöpfe in aufgeklappten Stopps: Als Nächstes · Auf Karte · Im Questlog
    -- Ben 02.12.: echte Knöpfe statt Text in Klammern
    tf.btnPool = tf.btnPool or {}
    local nb = 0
    local function buttons(idx, indent)
        local labels = {
            { "Als Nächstes", "next", 1, 0.6, 0.24 },
            { "Auf Karte", "map", 0.85, 0.78, 0.6 },
            { "Im Questlog", "log", 0.62, 0.83, 1 },
        }
        if idx == 1 then table.remove(labels, 1) end
        y = y - 2
        local x = 8 + indent
        for _, l in ipairs(labels) do
            nb = nb + 1
            local b = tf.btnPool[nb]
            if not b then
                b = CreateFrame("Button", nil, tf.content, "BackdropTemplate")
                b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
                b.t = b:CreateFontString(nil, "OVERLAY")
                b.t:SetPoint("CENTER")
                local hl = b:CreateTexture(nil, "HIGHLIGHT")
                hl:SetAllPoints(); hl:SetColorTexture(1, 0.85, 0.4, 0.15)
                b:SetScript("OnClick", function(self)
                    local f = hits[1] and hits[1]:GetScript("OnClick")
                    if f then
                        local fake = { kind = self.kind, idx = self.idx }
                        f(fake, "LeftButton")
                    end
                end)
                b:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_TOP")
                    GameTooltip:AddLine(self.kind == "next" and "Diesen Stopp als Nächstes anfahren"
                        or self.kind == "map" and "Auf der Karte zeigen und Wegpunkt setzen"
                        or "Quest im Questlog öffnen", 1, 1, 1)
                    GameTooltip:Show()
                end)
                b:SetScript("OnLeave", GameTooltip_Hide)
                tf.btnPool[nb] = b
            end
            b.kind, b.idx = l[2], idx
            b.t:SetFont(STANDARD_TEXT_FONT, FONT_SIZE - 2, "")
            b.t:SetText(l[1])
            b.t:SetTextColor(l[3], l[4], l[5])
            b:SetBackdropColor(0.08, 0.06, 0.04, 0.95)
            b:SetBackdropBorderColor(l[3] * 0.7, l[4] * 0.7, l[5] * 0.7, 1)
            local w = (b.t:GetStringWidth() or 60) + 16
            b:SetSize(w, 20)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", tf.content, "TOPLEFT", x, y)
            b:SetFrameLevel(tf.content:GetFrameLevel() + 5)
            b:Show()
            x = x + w + 6
        end
        y = y - 24
    end
    tf.title:SetText(tour.mode == "zone" and "Levelplan" or tour.mode == "log" and "Meine Quests"
        or tour.mode == "logzone" and "Meine Quests hier" or "Rundreise")

    -- Ben 03.12.: Navi von Shortest Path (Quest dort angeklickt) steht OBEN,
    -- die Rundreise darunter bleibt erhalten und läuft danach weiter
    if tour.paused then
        local navi = mod.ReadSPF and mod.ReadSPF() or {}
        local now = GetTime()
        if #navi == 0 then
            tour.naviGone = tour.naviGone or now
            if now - tour.naviGone > 4 and now - tour.paused > 5 then
                tour.paused, tour.naviGone = nil, nil
                say("Navi beendet – weiter mit der Rundreise.")
                pcall(guide, true)
            end
        else
            tour.naviGone = nil
        end
        if tour.paused then
            put("|cff9fd3ffNavi (Shortest Path)|r", 1, 1, 1, 2, FONT_SIZE + 1)
            for i, l in ipairs(navi) do
                if i > 8 then break end
                put(l, 0.85, 0.9, 1, 10, FONT_SIZE - 1)
            end
            if #navi == 0 then put("wird gelesen …", 0.6, 0.6, 0.6, 10, FONT_SIZE - 1) end
            local top = y
            put("|cffff9a3c» Zurück zur Rundreise|r", 1, 1, 1, 10)
            area("resume", 0, top)
            y = y - 6
            put("|cff8c7a5cRundreise pausiert|r", 1, 1, 1, 2, FONT_SIZE - 2)
            y = y - 2
        end
    end

    -- Fortschritt: kleine Balken je Stopp (Ben: „Stopp 1 von 4“)
    tf.pips = tf.pips or {}
    local nStops = #tour.stops
    local doneStops = tour.doneStops or 0
    local totalPips = math.min(12, nStops + doneStops)
    local pw = (W + 2 - (totalPips - 1) * 3) / math.max(1, totalPips)
    for i = 1, math.max(totalPips, #tf.pips) do
        local t = tf.pips[i]
        if i <= totalPips then
            if not t then t = tf.content:CreateTexture(nil, "ARTWORK"); tf.pips[i] = t end
            t:ClearAllPoints()
            t:SetSize(pw, 4)
            t:SetPoint("TOPLEFT", tf.content, "TOPLEFT", 8 + (i - 1) * (pw + 3), y)
            if i <= doneStops then t:SetColorTexture(0.45, 0.8, 0.3, 0.9)
            elseif i == doneStops + 1 then t:SetColorTexture(1, 0.6, 0.24, 1)
            else t:SetColorTexture(0.23, 0.18, 0.13, 1) end
            t:Show()
        elseif t then t:Hide() end
    end
    y = y - 10

    -- Jetzt-Karte
    local st = tour.stops[1]
    local eta = live.eta or st.leg or 0
    local w1 = stopWork(st)
    local cardTop = y
    y = y - 6
    local top = y
    put(stopIcon(st, 26) .. "  " .. st.who .. "  |cff9d9d9d" .. fmtTime(eta + w1) .. "|r", 1, 1, 1, 6, FONT_SIZE + 3)
    if not tour.open[st] then put(questNames(st), 0.85, 0.78, 0.6, 38) end   -- aufgeklappt steht es in den Details
    area("stop", 1, top)
    -- Ben 03.12.: in der Nähe (≤ 60 m) Klick auf den NPC-Namen = anvisieren + markieren
    do
        local near = false
        local onlyDo = true
        for _, q in ipairs(st.quests) do if q.act ~= "do" then onlyDo = false end end
        if not onlyDo and mod.VectorTo and st.map and st.x then
            local ok, e, nn = pcall(mod.VectorTo, st)
            if ok and e and nn and math.sqrt(e * e + nn * nn) <= 60 then near = true end
        end
        if not InCombatLockdown() then
            if not tf.markBtn then
                local mb = CreateFrame("Button", nil, tf.content, "SecureActionButtonTemplate")
                mb:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
                mb:SetAttribute("type1", "macro")
                mb:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
                mb:GetHighlightTexture():SetVertexColor(1, 0.85, 0.4, 0.15)
                mb:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                    GameTooltip:AddLine("Klick: " .. (self.who or "NPC") .. " anvisieren und markieren", 1, 1, 1)
                    GameTooltip:Show()
                end)
                mb:SetScript("OnLeave", GameTooltip_Hide)
                tf.markBtn = mb
            end
            local mb = tf.markBtn
            if near then
                mb.who = st.who
                mb:SetAttribute("macrotext1", "/tar " .. st.who .. "\n/tm 2")
                mb:ClearAllPoints()
                mb:SetPoint("TOPLEFT", tf.content, "TOPLEFT", 8, top + 1)
                mb:SetPoint("BOTTOMRIGHT", tf.content, "TOPRIGHT", -8, top - 30)
                mb:SetFrameLevel(tf.content:GetFrameLevel() + 8)
                mb:Show()
            else
                mb:Hide()
            end
        end
        if near then
            put("|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_2:12:12|t |cffffd100in der Nähe – Klick auf den Namen markiert ihn|r", 1, 1, 1, 38, FONT_SIZE - 2)
        end
    end
    if tour.open[st] then
        for _, d in ipairs(stopDetails(st)) do put(d[1], d[3] and 0.5 or 0.9, d[3] and 0.8 or 0.9, d[3] and 0.5 or 0.9, 38 + d[2]) end
        buttons(1, 38)
    end
    y = y - 2
    local steps, doneN = stepList(st)
    local cur = nil
    for i, leg in ipairs(steps) do
        local txt = legText(steps, i, st)
        local done = i <= doneN or legMemo.manual[i]
        top = y
        if done then
            put(CHECK .. txt, 0.5, 0.5, 0.5, 14)
        elseif not cur then
            cur = i
            put(ARROW .. txt .. "  |cff9d9d9d" .. fmtTime((leg.seconds or 0) + (leg.wait or 0)) .. "|r", 0.48, 0.88, 0.29, 14)
        else
            put(DOT .. txt .. "  |cff6b5a40" .. fmtTime((leg.seconds or 0) + (leg.wait or 0)) .. "|r", 0.55, 0.48, 0.36, 14)
        end
        area("step", i, top)
    end
    y = y - 6
    -- Karte zeichnen (Hintergrund + goldener Rand, unter dem Text)
    if not tf.card then
        tf.card = tf.content:CreateTexture(nil, "BACKGROUND")
        tf.card:SetColorTexture(0.13, 0.10, 0.06, 0.9)
        tf.cardEdge = {}
        for k = 1, 4 do
            local e = tf.content:CreateTexture(nil, "BORDER")
            e:SetColorTexture(0.79, 0.64, 0.15, 0.9)
            tf.cardEdge[k] = e
        end
    end
    tf.card:ClearAllPoints()
    tf.card:SetPoint("TOPLEFT", tf.content, "TOPLEFT", 4, cardTop)
    tf.card:SetPoint("BOTTOMRIGHT", tf.content, "TOPRIGHT", -4, y)
    local E = tf.cardEdge
    E[1]:ClearAllPoints(); E[1]:SetPoint("TOPLEFT", tf.card); E[1]:SetPoint("TOPRIGHT", tf.card); E[1]:SetHeight(1)
    E[2]:ClearAllPoints(); E[2]:SetPoint("BOTTOMLEFT", tf.card); E[2]:SetPoint("BOTTOMRIGHT", tf.card); E[2]:SetHeight(1)
    E[3]:ClearAllPoints(); E[3]:SetPoint("TOPLEFT", tf.card); E[3]:SetPoint("BOTTOMLEFT", tf.card); E[3]:SetWidth(1)
    E[4]:ClearAllPoints(); E[4]:SetPoint("TOPRIGHT", tf.card); E[4]:SetPoint("BOTTOMRIGHT", tf.card); E[4]:SetWidth(1)
    tf.card:Show(); for k = 1, 4 do E[k]:Show() end

    -- Danach: eine Zeile je Stopp, aufklappbar
    local rest = eta + TALK + w1
    if #tour.stops > 1 then
        y = y - 6
        put("Danach", 1, 0.82, 0, 2)
        for i = 2, #tour.stops do
            local s2 = tour.stops[i]
            local w2 = stopWork(s2)
            rest = rest + (s2.leg or 0) + TALK + w2
            top = y
            local isOpen = tour.open[s2]
            put((isOpen and OPEN or CLOSED) .. stopIcon(s2, 16) .. " " .. s2.who .. "  |cff8c7a5c"
                .. fmtTime((s2.leg or 0) + w2) .. "|r", 0.92, 0.88, 0.8, 4)
            area("stop", i, top)
            if isOpen then
                for _, d in ipairs(stopDetails(s2)) do put(d[1], d[3] and 0.5 or 0.85, d[3] and 0.8 or 0.85, d[3] and 0.5 or 0.85, 34 + d[2]) end
                buttons(i, 34)
                y = y - 2
            end
        end
    end

    -- Gruppe: eine Zeile, die zeigt, was gerade wichtig ist
    local short, full = groupLines(st)
    if short then
        y = y - 6
        top = y
        put("|cffffd100Gruppe|r  " .. table.concat(short, "   "), 0.9, 0.9, 0.9, 2)
        area("group", 0, top)
        if tour.groupOpen then
            for _, l in ipairs(full) do put(l, 0.8, 0.8, 0.8, 12, FONT_SIZE - 1) end
        end
    end

    -- erwartete Erfahrung, klein unten
    local xp = mod.PlanXP and mod.PlanXP() or 0
    if xp > 0 and rest > 0 then
        y = y - 4
        local function k(v) return v >= 1000 and (("%.1f"):format(v / 1000):gsub("%.", ",") .. " Tsd.") or tostring(math.floor(v)) end
        put(("≈ %s EP · %s EP/h%s"):format(k(xp), k(xp / (rest / 3600)), rested() and " · ausgeruht" or ""),
            0.61, 0.42, 0.84, 2, FONT_SIZE - 2)
    end
    for i = n + 1, #rows do rows[i]:Hide() end
    for i = h + 1, #hits do hits[i]:Hide() end
    for i = nb + 1, #tf.btnPool do tf.btnPool[i]:Hide() end
    tf.total:SetFont(STANDARD_TEXT_FONT, FONT_SIZE - 1, "")
    tf.total:SetText(("%d/%d · %s"):format(doneStops + 1, nStops + doneStops, fmtTime(rest)))
    local natural = 30 + (-y) + 8
    tf.content:SetHeight(-y)
    if not tf.sizing then
        local tdb = ns.db.tour or {}
        if tdb.fixedH then
            tf:SetHeight(math.max(120, tdb.fixedH))                -- selbst gezogen: bleibt so, Rest scrollt
        else
            local maxH = tdb.maxH or 460                           -- Höchstgröße, darüber scrollen
            tf:SetHeight(math.max(120, math.min(natural, maxH)))
        end
    end
    tf:Show()
end

---------------------------------------------------------------------------
-- Shortest Paths eigenes Reisefenster während der Rundreise ausblenden.
-- Es hat keinen Namen → am Text erkennen („Halt 1 von 15“ / „Reise 3:50“).
---------------------------------------------------------------------------
local spfHidden = {}
local function looksLikeSPF(f)
    local ok, regions = pcall(function() return { f:GetRegions() } end)
    if not ok then return false end
    for _, r in ipairs(regions) do
        if r.GetObjectType and r:GetObjectType() == "FontString" then
            local okT, t = pcall(r.GetText, r)
            -- Ben 02.12.: nur das Reisefenster („Reise 0:23 · 183 m“), NICHT den
            -- goldenen Kompass (der zeigt auch „Halt 1 von 4“ und soll bleiben)
            -- Ben 03.12.: Titel kann eingefärbt sein („|cff…Reise|r 0:23“) → Farbcodes weg
            if okT and type(t) == "string" and not (issecretvalue and issecretvalue(t)) then
                local plain = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", "")
                if plain:find("^Reise%s+%d") or plain:find("^Journey%s+%d") then return true end
            end
        end
    end
    return false
end
-- oberstes Fenster unter UIParent bzw. WorldFrame (der goldene Kompass hängt evtl.
-- an der Spielwelt) – nie UIParent/WorldFrame selbst, nie Namensplaketten
local function topOf(f)
    local p = f
    for _ = 1, 30 do
        local par = p and p:GetParent()
        if not par then return nil end
        if par == UIParent or par == WorldFrame then
            local n = p.GetName and p:GetName()
            if n and n:find("^NamePlate") then return nil end
            return p
        end
        p = par
    end
end
local function hideSPF(always)
    if not ((tour or always) and spf() and EnumerateFrames) then return end
    local f = EnumerateFrames()
    local count = 0
    while f do
        count = count + 1
        if count > 20000 then break end
        if f ~= tf and f:IsVisible() and looksLikeSPF(f) then
            local top = topOf(f)
            if top and top ~= UIParent and top ~= tf and not spfHidden[top] then
                spfHidden[top] = { alpha = top:GetAlpha(), mouse = top:IsMouseEnabled() }
                top:SetAlpha(0)
                pcall(top.EnableMouse, top, false)
            end
        end
        f = EnumerateFrames(f)
    end
end
-- Navi-Zeilen aus dem (ausgeblendeten) Shortest-Path-Fenster lesen
local function readSPF()
    local lines = {}
    for top in pairs(spfHidden) do
        if top:IsShown() then
            local found = {}
            local function walk(fr, depth)
                if depth > 4 then return end
                for _, r in ipairs({ fr:GetRegions() }) do
                    if r.GetObjectType and r:GetObjectType() == "FontString" and r:IsShown() then
                        local ok, t = pcall(r.GetText, r)
                        local okY, yy = pcall(r.GetTop, r)
                        if ok and type(t) == "string" and t ~= "" and not (issecretvalue and issecretvalue(t)) then
                            found[#found + 1] = { t = t, y = okY and yy or 0, x = r:GetLeft() or 0 }
                        end
                    end
                end
                for _, c in ipairs({ fr:GetChildren() }) do
                    if c:IsShown() then walk(c, depth + 1) end
                end
            end
            walk(top, 0)
            table.sort(found, function(a, b) if math.abs(a.y - b.y) > 2 then return a.y > b.y end return a.x < b.x end)
            for _, e in ipairs(found) do
                local plain = e.t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                if plain ~= "−" and plain ~= "-" and plain ~= "×" and plain ~= "x" then lines[#lines + 1] = e.t end
            end
        end
    end
    return lines
end
mod.ReadSPF = readSPF

local function showSPF()
    for top, st in pairs(spfHidden) do
        pcall(top.SetAlpha, top, st.alpha or 1)
        pcall(top.EnableMouse, top, st.mouse)
    end
    wipe(spfHidden)
end
mod.HideSPF, mod.ShowSPF = hideSPF, showSPF


---------------------------------------------------------------------------
-- Richtungspfeil (Ben 30.11., wie TomTom): zeigt auf den nächsten Wegpunkt
-- (den Shortest Path als Blizzard-Wegpunkt setzt), sonst auf den Abgabe-NPC.
-- Grün = richtig, gelb/rot = wegdrehen; darunter Entfernung und Ziel.
---------------------------------------------------------------------------
local ARROW_TEX = "Interface\\AddOns\\HowToQuest\\media\\pfeil"
local af
local function readWaypoint()
    if not C_Map.GetUserWaypoint then return end
    local ok, wp = pcall(C_Map.GetUserWaypoint)
    if ok and type(wp) == "table" and wp.uiMapID and type(wp.position) == "table" then
        -- Ben 30.11.: position kommt in Forever als einfache Tabelle {x, y}, ohne GetXY
        local pos = wp.position
        local x, y
        if type(pos.GetXY) == "function" then x, y = pos:GetXY() else x, y = pos.x, pos.y end
        if type(x) == "number" and type(y) == "number" then
            return { map = wp.uiMapID, x = x, y = y }
        end
    end
end
-- Ziel des Pfeils: der nächste Wegpunkt von Shortest Path (Blizzard-Wegpunkt,
-- z. B. der Flugmeister), sonst der Abgabe-NPC. (Ben 30.11.: Pfeil soll der
-- Route folgen, nicht der Luftlinie zum NPC.)
local vectorTo
local function arrowTarget()
    local wp = readWaypoint()
    if wp and vectorTo(wp) then return wp end
    local st = tour and tour.stops[1]
    return st
end

-- Abstand und Richtung (Osten, Norden) in Metern; nil, wenn anderer Kontinent.
-- 30.11.: über Weltkoordinaten beider Punkte (Kartenmaßstab kann nicht verrutschen).
-- Welt: x = Norden, y = Westen.
vectorTo = function(t)
    if not (C_Map.GetPlayerMapPosition and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local p = C_Map.GetPlayerMapPosition(t.map, "player")
    if not p then return end
    local px, py = p:GetXY()
    if not px or (px == 0 and py == 0) then return end
    local okA, cA, vA = pcall(C_Map.GetWorldPosFromMapPos, t.map, CreateVector2D(px, py))
    local okB, cB, vB = pcall(C_Map.GetWorldPosFromMapPos, t.map, CreateVector2D(t.x, t.y))
    if not (okA and okB and vA and vB) or cA ~= cB then return end
    local ax, ay = vA:GetXY()
    local bx, by = vB:GetXY()
    return -(by - ay), (bx - ax)
end
mod.VectorTo = function(t) return vectorTo(t) end

local function buildArrow()
    local db = ns.db.tour or {}
    ns.db.tour = db
    af = CreateFrame("Frame", "HowToQuestArrow", UIParent)
    af:SetSize(60, 64)
    if db.arrowPoint then
        af:SetPoint(db.arrowPoint[1], UIParent, db.arrowPoint[3], db.arrowPoint[4], db.arrowPoint[5])
    else
        af:SetPoint("TOP", UIParent, "TOP", 0, -110)
    end
    af.tex = af:CreateTexture(nil, "ARTWORK")
    af.tex:SetSize(42, 42)
    af.tex:SetPoint("TOP", 0, 0)
    af.tex:SetTexture(ARROW_TEX)
    af.dist = af:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    af.dist:SetFont(STANDARD_TEXT_FONT, 13, "OUTLINE")
    af.dist:SetPoint("TOP", af.tex, "BOTTOM", 0, -2)
    af:SetMovable(true)
    af:SetClampedToScreen(true)
    af:EnableMouse(true)
    af:RegisterForDrag("LeftButton")
    af:SetScript("OnDragStart", function(self) self:StartMoving() end)
    af:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint(1)
        db.arrowPoint = { p, "UIParent", rp, x, y }
    end)
    af:Hide()
    local acc = 0
    local step
    af:SetScript("OnUpdate", function(self, el)
        acc = acc + el
        if acc < 0.03 then return end
        acc = 0
        -- ein Fehler darf nicht 30× pro Sekunde knallen: dann Pfeil aus und melden
        local ok, err = pcall(step, self)
        if not ok then
            self:SetScript("OnUpdate", nil)
            self.broken = true
            self:Hide()
            say("Richtungspfeil abgeschaltet – Fehler: " .. (tostring(err):gsub("|", "/")))
        end
    end)
    step = function(self)
        local t = arrowTarget()
        local east, north
        if t then east, north = vectorTo(t) end
        -- Ben 30.11.: schlank – anderer Kontinent = unsichtbar (Schritte stehen im Fenster)
        if not east then
            if self:GetAlpha() > 0 then self:SetAlpha(0); self:EnableMouse(false) end
            return
        end
        if self:GetAlpha() < 1 then self:SetAlpha(1); self:EnableMouse(true) end
        local d = math.sqrt(east * east + north * north)
        if d < 8 then
            self.tex:SetRotation(0)
            self.tex:SetVertexColor(0.3, 1, 0.3)
            self.dist:SetText("angekommen")
            return
        end
        local facing = GetPlayerFacing and GetPlayerFacing()
        if not facing then
            self.dist:SetText(("%d m"):format(math.floor(d + 0.5)))
            return
        end
        local bearing = math.atan2(-east, north)          -- gegen den Uhrzeigersinn ab Norden
        local rel = bearing - facing
        self.tex:SetRotation(rel)
        -- 0 = geradeaus → grün, 180° → rot
        local off = math.abs(((rel + math.pi) % (2 * math.pi)) - math.pi) / math.pi
        local r = math.min(1, off * 2)
        local g = math.min(1, 2 - off * 2)
        self.tex:SetVertexColor(r, g, 0.15)
        self.dist:SetText(d >= 1000 and ("%.1f km"):format(d / 1000) or ("%d m"):format(math.floor(d + 0.5)))
    end
end

function mod:UpdateArrow()
    local db = ns.db.tour or {}
    if not tour or db.arrow == false then
        if af then af:Hide() end
        return
    end
    if not af then buildArrow() end
    if af.broken then return end
    af:Show()
end

function mod:ToggleArrow()
    ns.db.tour = ns.db.tour or {}
    local db = ns.db.tour
    db.arrow = (db.arrow == false)
    say("Richtungspfeil " .. (db.arrow and "|cff33ff33an|r" or "|cffff5555aus|r"))
    mod:UpdateArrow()
end

local tick = CreateFrame("Frame")
local tickAcc, scanTick = 0, 0
tick:SetScript("OnUpdate", function(_, el)
    tickAcc = tickAcc + el
    if tickAcc < 2 then return end
    tickAcc = 0
    if tour then
        pcall(checkDetour)
        pcall(mod.UpdateTracker, mod)
        pcall(mod.UpdateArrow, mod)
        for top in pairs(spfHidden) do
            if not top:IsShown() then spfHidden[top] = nil
            elseif top:GetAlpha() > 0 then top:SetAlpha(0) end
        end
        -- Ben 01.12.: nach Neustart/Fortsetzen tauchte das Reisefenster wieder auf
        -- (nur die ersten 10 s wurde gesucht). Jetzt: ohne gefundenes Fenster alle
        -- 6 s suchen, sonst alle 30 s (Shortest Path baut Fenster auch später neu)
        scanTick = scanTick + 1
        -- Ben 02.12.: bei Steve tauchte es immer wieder auf (Shortest Path baut das
        -- Fenster neu) → öfter suchen: ohne Fund alle 2 s, sonst alle 6 s
        if (tour.scans or 0) < 5 or not next(spfHidden) or scanTick % 3 == 0 then
            tour.scans = (tour.scans or 0) + 1
            pcall(hideSPF)
        end
    else
        pcall(mod.UpdateArrow, mod)
        -- Ben 03.12.: Shortest-Path-Reisefenster IMMER ausblenden (auch ohne
        -- Rundreise, z. B. bei Steve). Läuft dort ein Navi, zeigt das
        -- Rundreise-Fenster es als „Navi“ an. /htqlog spf = wieder zeigen
        if ns.db and ns.db.spfShow then
            if tf and tf:IsShown() then tf:Hide() end
            if next(spfHidden) then showSPF() end
            return
        end
        for top in pairs(spfHidden) do
            if not top:IsShown() then spfHidden[top] = nil
            elseif top:GetAlpha() > 0 then top:SetAlpha(0) end
        end
        scanTick = scanTick + 1
        if not next(spfHidden) or scanTick % 3 == 0 then pcall(hideSPF, true) end
        pcall(mod.UpdateNaviOnly, mod)
    end
end)


-- Navi ohne Rundreise: nur die Zeilen aus Shortest Path (Ben 03.12.)
function mod:UpdateNaviOnly()
    local navi = mod.ReadSPF and mod.ReadSPF() or {}
    if #navi == 0 then
        if tf and tf:IsShown() and tf.naviOnly then tf:Hide() end
        return
    end
    if not tf then buildTracker() end
    tf.naviOnly = true
    tf.title:SetText("Navi")
    tf.total:SetText("")
    for _, t in ipairs(tf.pips or {}) do t:Hide() end
    if tf.card then tf.card:Hide(); for _, e in ipairs(tf.cardEdge) do e:Hide() end end
    for _, b in ipairs(tf.btnPool or {}) do b:Hide() end
    for _, b in ipairs(hits) do b:Hide() end
    local W = tf:GetWidth() - 18
    local y, n = -4, 0
    for i, l in ipairs(navi) do
        if i > 10 then break end
        n = n + 1
        local fs = row(n)
        fs:SetFont(STANDARD_TEXT_FONT, i == 1 and FONT_SIZE + 1 or FONT_SIZE, "")
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", 8, y)
        fs:SetWidth(W)
        fs:SetText(l)
        fs:SetTextColor(i == 1 and 1 or 0.85, i == 1 and 0.82 or 0.9, i == 1 and 0.3 or 1)
        fs:Show()
        y = y - (fs:GetStringHeight() or 12) - 3
    end
    for i = n + 1, #rows do rows[i]:Hide() end
    tf.content:SetHeight(-y)
    if not tf.sizing then tf:SetHeight(math.max(70, 30 + (-y) + 8)) end
    tf:Show()
end

---------------------------------------------------------------------------
-- Levelplan: angenommene Quests abhaken, neu fertige Quests als Abgabe einfügen
---------------------------------------------------------------------------
local function onAccepted(_, a, b)
    local id = tonumber(b) or tonumber(a)
    if not (tour and id) then return end
    if tour.mode == "dungeon" then dungeonStep() return end
    local hit = false
    for i = #tour.stops, 1, -1 do
        local st = tour.stops[i]
        for k = #st.quests, 1, -1 do
            if st.quests[k].id == id and st.quests[k].act == "accept" then table.remove(st.quests, k); hit = true end
        end
        if #st.quests == 0 then
            local nxt = tour.stops[i + 1]
            table.remove(tour.stops, i)
            tour.doneStops = (tour.doneStops or 0) + 1
            if nxt and i > 1 then nxt.leg = legBetween(tour.stops[i - 1], nxt) end
        end
    end
    -- Abschnitt 3: Ziele der neuen Quest (in dieser Zone) gleich mit einplanen
    if (tour.mode == "zone" or tour.mode == "log" or tour.mode == "logzone") and ns.QuestMap.ObjectiveSpots then
        local here = playerPos()
        local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id) or ("Quest " .. id)
        if here then
            C_Timer.After(0.5, function()        -- Ziele stehen erst kurz nach dem Annehmen im Log
                if not tour then return end
                local added = 0
                for _, sp in ipairs(ns.QuestMap.ObjectiveSpots(id, (tour.mode == "zone" or tour.mode == "logzone") and (tour.zoneMap or here.map) or nil) or {}) do
                    local o = objectiveState(id, sp.name)
                    if not (o and o.finished) then
                        insertStop({ key = sp.key, map = sp.map, x = sp.x, y = sp.y, who = title,
                            quests = { { id = id, title = title, act = "do", objName = sp.name, objKind = sp.kind,
                                finNpc = finisherKey(id, sp) } } }, playerPos() or here)
                        added = added + 1
                    end
                end
                if added > 0 then fixHubOrder(playerPos() or here); continueTour() end
            end)
        end
    end
    if hit then
        if replanTimer then replanTimer:Cancel() end
        replanTimer = C_Timer.NewTimer(1.5, function() replanTimer = nil; continueTour() end)
    end
end

-- neu fertige Quest (Ziel erledigt) → Abgabe an der günstigsten Stelle einfügen
local scanAt = 0
local function onLogUpdate()
    if not tour or planning then return end
    local t = GetTime()
    if t - scanAt < 1 then return end
    scanAt = t
    -- Abschnitt 3: erledigte Ziele abhaken
    local changed = false
    for i = #tour.stops, 1, -1 do
        local st = tour.stops[i]
        for k = #st.quests, 1, -1 do
            local q = st.quests[k]
            if q.act == "do" then
                local o = objectiveState(q.id, q.objName)
                if isDone(q.id) or (o and o.finished) then
                    table.remove(st.quests, k); changed = true
                end
            end
        end
        if #st.quests == 0 then
            local nxt = tour.stops[i + 1]
            table.remove(tour.stops, i)
            tour.doneStops = (tour.doneStops or 0) + 1
            if nxt and i > 1 then nxt.leg = legBetween(tour.stops[i - 1], nxt) end
        end
    end
    if changed and tour.mode == "dungeon" then dungeonStep() return end
    if changed then continueTour() if not tour then return end end
    mod:CheckGroupWait()
    local inTour = {}
    for _, st in ipairs(tour.stops) do
        for _, q in ipairs(st.quests) do if q.act ~= "accept" and q.act ~= "do" then inTour[q.id] = true end end
    end
    for _, q in ipairs(doneQuests()) do
        if not knownDone[q.id] then
            knownDone[q.id] = true
            if not inTour[q.id] and not excluded[q.id] and (tour.mode == "zone" or tour.mode == "log" or tour.mode == "logzone" or tour.allDone) then
                local spots = ns.QuestMap.TurnInSpots(q.id)
                local here = playerPos()
                local okMap = tour.mode ~= "zone" and tour.mode ~= "logzone"   -- Rundreise/Meine Quests: überall
                if not okMap and here then
                    local zm = tour.zoneMap or here.map
                    for _, sp in ipairs(spots or {}) do if sp.map == zm then okMap = true break end end
                end
                if okMap then
                    excluded[q.id] = nil
                    pcall(mod.IncludeQuest, mod, q.id)
                end
            end
        end
    end
end


---------------------------------------------------------------------------
-- Abschnitt 5: Plan an die Gruppe senden (Ben 30.11.: „broadcastable“) –
-- der Mitläufer übernimmt dieselben Stopps; jeder Client hakt seinen
-- Fortschritt selbst ab. Mitläufer (Multibox-Modus an) übernimmt sofort,
-- alle anderen werden gefragt.
---------------------------------------------------------------------------
-- Ben 02.12.: „Plan gesendet, 11 Stopps – beim Paladin kommt nichts an“.
-- Ursache: das Spiel lässt pro Präfix nur ~10 Nachrichten auf einmal durch, danach
-- 1 pro Sekunde; der Rest (samt „END“) ging verloren. Jetzt: eigenes Präfix,
-- Warteschlange mit Takt, gedrosselte Nachrichten werden wiederholt.
local BPREFIX = "HTQB"
local inbox = {}
local queue, qTimer = {}, nil
local SUCCESS = Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.Success or 0
local function pump()
    qTimer = nil
    local msg = queue[1]
    if not msg then return end
    if not (IsInGroup() and C_ChatInfo and C_ChatInfo.SendAddonMessage) then wipe(queue) return end
    local ch = IsInRaid() and "RAID" or "PARTY"
    local ok, res = pcall(C_ChatInfo.SendAddonMessage, BPREFIX, msg, ch)
    local sent = ok and (res == nil or res == true or res == SUCCESS)
    if sent then table.remove(queue, 1) end
    if queue[1] then
        qTimer = C_Timer.NewTimer(sent and 0.4 or 1.2, pump)
    elseif sent and queue.done then
        local d = queue.done; queue.done = nil; d()
    end
end
local function bsend(msg)
    queue[#queue + 1] = msg
    if not qTimer then pump() end
    return true
end
local function clean(t) return (tostring(t or ""):gsub("[;~:|]", " ")) end

function mod:Broadcast()
    if not tour or not tour.stops[1] then say("kein Plan zum Senden.") return end
    if not IsInGroup() then say("senden geht nur in einer Gruppe.") return end
    local n = #tour.stops
    -- eigene Kennung mitschicken: der Absender fragt sich nicht selbst (Ben 02.12.)
    bsend(("B;BEGIN;%s;%s;%d;%s"):format(tour.mode or "turnin", tostring(tour.zoneMap or 0), n, UnitGUID("player") or ""))
    for i, st in ipairs(tour.stops) do
        local head = ("B;S;%d;%s;%d;%.4f;%.4f;%s;"):format(i, clean(st.key), st.map or 0, st.x or 0, st.y or 0, clean(st.who):sub(1, 30))
        local parts = {}
        for _, q in ipairs(st.quests) do
            parts[#parts + 1] = ("%d:%s:%s:%s:%s"):format(q.id, q.act or "t", clean(q.objName):sub(1, 40),
                clean(q.finNpc), tostring(q.level or ""))
        end
        -- in Häppchen unter 250 Zeichen
        local cur = {}
        for _, part in ipairs(parts) do
            if #head + #table.concat(cur, "~") + #part > 240 and #cur > 0 then
                bsend(head .. table.concat(cur, "~")); cur = {}
            end
            cur[#cur + 1] = part
        end
        bsend(head .. table.concat(cur, "~"))
    end
    bsend(("B;END;%d"):format(n))
    local total = #queue
    say(("sende Plan an die Gruppe (%d Stopps, ca. %d s) …"):format(n, math.ceil(total * 0.4)))
    queue.done = function() say("Plan an die Gruppe gesendet (" .. n .. " Stopps).") end
end

-- Dungeon-Stand der Gruppe erfragen/beantworten (Ben 02.12.)
local askedBy                 -- { who, key, at }: dem schicken wir Änderungen nach
local lastSent
local function sendDungeonStatus(key, onlyChanged)
    local list = memberStatus(key)
    local items = {}
    for _, e in ipairs(list) do items[#items + 1] = ("%d:%s:%d"):format(e.q, e.c, e.s) end
    local sig = key .. "|" .. table.concat(items, ",")
    if onlyChanged and sig == lastSent then return end
    lastSent = sig
    local parts, cur = {}, ""
    for _, it in ipairs(items) do
        if #cur + #it + 1 > 200 then parts[#parts + 1] = cur; cur = "" end
        cur = cur == "" and it or (cur .. "~" .. it)
    end
    parts[#parts + 1] = cur
    local g = UnitGUID("player") or ""
    for i, p in ipairs(parts) do bsend(("B;DS;%s;%d;%d;%s;%s"):format(clean(key), i, #parts, p, g)) end
end
function mod.AskGroupDungeon(key)
    if not IsInGroup() or not key then return end
    bsend("B;DQ;" .. clean(key) .. ";" .. (UnitGUID("player") or ""))
end
local dsBox = {}
local ACT = { a = "annehmen", d = "erledigen", t = "abgeben" }
function mod.GroupDungeonLines(key)
    local out = {}
    for who, e in pairs(groupDungeon[key] or {}) do
        for _, it in ipairs(e.list) do
            if ACT[it.c] then
                out[#out + 1] = ("%s fehlt „%s“ → „%s“ %s"):format(who, qTitle(it.q), qTitle(it.s), ACT[it.c])
            end
        end
    end
    table.sort(out)
    return out
end
local function onDungeonMsg(who, f)
    -- Ben 02.12.: eigener Char stand in der Gruppenzeile („Holle Honig: …“)
    local g = f[2] == "DQ" and f[4] or f[2] == "DS" and f[7] or nil
    if g and g ~= "" and g == UnitGUID("player") then return true end
    if f[2] == "DQ" then
        askedBy = { who = who, key = f[3], at = GetTime() }
        sendDungeonStatus(f[3])
        return true
    elseif f[2] == "DS" then
        local key, i, n = f[3], tonumber(f[4]), tonumber(f[5])
        if not (i and n) then return true end
        local b = dsBox[who]
        if not b or b.key ~= key or i == 1 then b = { key = key, list = {}, got = 0 }; dsBox[who] = b end
        for part in (f[6] or ""):gmatch("[^~]+") do
            local q, c, st = part:match("^(%d+):(%a):(%d+)$")
            if q then b.list[#b.list + 1] = { q = tonumber(q), c = c, s = tonumber(st) } end
        end
        b.got = b.got + 1
        if b.got >= n then
            dsBox[who] = nil
            groupDungeon[key] = groupDungeon[key] or {}
            groupDungeon[key][who] = { list = b.list, at = GetTime() }
            local lines = {}
            for _, it in ipairs(b.list) do
                if ACT[it.c] then lines[#lines + 1] = ("„%s“ → „%s“ %s"):format(qTitle(it.q), qTitle(it.s), ACT[it.c]) end
            end
            if #lines > 0 then
                say(("|cffffd100%s|r braucht noch für %s:"):format(who, mod.DungeonName(key)))
                for _, l in ipairs(lines) do say("  " .. l) end
            else
                say(("|cffffd100%s|r ist für %s bereit."):format(who, mod.DungeonName(key)))
            end
            if tour and mod.UpdateTracker then mod:UpdateTracker(true) end
        end
        return true
    end
end
-- Wer gefragt wurde, schickt Änderungen nach (30 Min. lang)
local function pushDungeonStatus()
    if askedBy and GetTime() - askedBy.at < 1800 and IsInGroup() then
        if mod._dsTimer then mod._dsTimer:Cancel() end
        mod._dsTimer = C_Timer.NewTimer(3, function() mod._dsTimer = nil; sendDungeonStatus(askedBy.key, true) end)
    end
end
mod.PushDungeonStatus = pushDungeonStatus

local function questTitle(id)
    local t = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
    if t and t ~= "" then return t end
    local q = rawget(_G, "QuestDB")
    local ok, name = pcall(function() return q and q.QueryQuestSingle and q.QueryQuestSingle(id, "name") end)
    return (ok and name) or ("Quest " .. id)
end

local function adopt(sender, box)
    mod:Stop(true)
    local stops = {}
    for i = 1, box.n do
        local st = box.stops[i]
        if st and #st.quests > 0 then stops[#stops + 1] = st end
    end
    if #stops == 0 then say("empfangener Plan war leer.") return end
    tour = { stops = stops, total = 0, mode = box.mode, zoneMap = box.zoneMap, allDone = box.mode == "turnin", from = sender }
    for _, q in ipairs(doneQuests()) do knownDone[q.id] = true end
    local here = playerPos()
    for i, st in ipairs(stops) do st.leg = legBetween(i == 1 and here or stops[i - 1], st) end
    say("Plan von " .. sender .. " übernommen (" .. #stops .. " Stopps).")
    continueTour()
end

local pendingAdopt
StaticPopupDialogs["HOWTOQUEST_ADOPT"] = {
    text = "%s schickt dir seinen How-to-Quest-Plan. Übernehmen?",
    button1 = "Übernehmen", button2 = "Nein",
    OnAccept = function() if pendingAdopt then adopt(pendingAdopt.sender, pendingAdopt.box) end pendingAdopt = nil end,
    OnCancel = function() pendingAdopt = nil end,
    timeout = 60, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

local function onAddon(_, prefix, msg, _, sender)
    if prefix ~= BPREFIX or type(msg) ~= "string" then return end
    local me = UnitName("player")
    local who = Ambiguate and Ambiguate(sender, "short") or sender
    if who == me or (type(who) == "string" and me and who:find("^" .. me .. "[%s%-]")) then return end
    local f = { strsplit(";", msg) }
    if f[1] ~= "B" then return end
    if onDungeonMsg(who, f) then return end
    if f[2] == "BEGIN" then
        if f[6] and f[6] ~= "" and f[6] == UnitGUID("player") then inbox[who] = nil return end
        inbox[who] = { mode = f[3], zoneMap = tonumber(f[4]) ~= 0 and tonumber(f[4]) or nil, n = tonumber(f[5]) or 0, stops = {} }
    elseif f[2] == "S" then
        local box = inbox[who]
        if not box then return end
        local i = tonumber(f[3])
        local st = box.stops[i]
        if not st then
            st = { key = f[4], map = tonumber(f[5]), x = tonumber(f[6]), y = tonumber(f[7]), who = f[8], quests = {} }
            box.stops[i] = st
        end
        for part in (f[9] or ""):gmatch("[^~]+") do
            local id, act, obj, fin, lvl = part:match("^(%d+):([^:]*):([^:]*):([^:]*):([^:]*)$")
            id = tonumber(id)
            if id then
                st.quests[#st.quests + 1] = { id = id, title = questTitle(id), act = (act ~= "t" and act ~= "") and act or nil,
                    objName = obj ~= "" and obj or nil, objKind = act == "do" and "kill" or nil,
                    finNpc = fin ~= "" and fin or nil, level = tonumber(lvl) }
            end
        end
    elseif f[2] == "END" then
        local box = inbox[who]
        inbox[who] = nil
        if not box then return end
        -- Multibox-Mitläufer (Ben 01.12.: der Gruppenleiter führt) übernimmt sofort
        local mbLoaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Mondhain_Multibox")
        local fromLeader = UnitIsGroupLeader and UnitIsGroupLeader(who)
        if mbLoaded and fromLeader and not UnitIsGroupLeader("player") then
            adopt(who, box)
        else
            pendingAdopt = { sender = who, box = box }
            StaticPopup_Show("HOWTOQUEST_ADOPT", who)
        end
    end
end

-- gespeicherte Reise wieder aufnehmen (nach /reload und aus dem Verlauf):
-- schon Erledigtes fällt raus, die Reihenfolge bleibt
---------------------------------------------------------------------------
-- Verlauf (Ben 01.12.): die letzten 3 Reisen merken und wieder aufnehmen
---------------------------------------------------------------------------
local HISTORY_MAX = 3
local function tourLabel(t)
    local m = t.mode
    if m == "dungeon" then return "Dungeon: " .. mod.DungeonName(t.dungeon or "?") end
    if m == "zone" then return "Levelplan: " .. (t.zoneMap and mapName(t.zoneMap) or "Zone") end
    if m == "logzone" then return "Meine Quests: " .. (t.zoneMap and mapName(t.zoneMap) or "Gebiet") end
    if m == "log" then return "Meine Quests (ganzes Log)" end
    return "Abgabe-Rundreise"
end
pushHistory = function()
    if not (tour and ns.db.tour and ns.db.tour.saved) then return end
    ns.db.history = ns.db.history or {}
    local h = ns.db.history
    local e = { saved = ns.db.tour.saved, mode = tour.mode, dungeon = tour.dungeon, zoneMap = tour.zoneMap,
        at = date and date("%d.%m. %H:%M") or "", n = #tour.stops, label = tourLabel(tour) }
    local top = h[1]
    if top and top.mode == e.mode and top.dungeon == e.dungeon and top.zoneMap == e.zoneMap then
        h[1] = e                                   -- gleiche Reise neu geplant: ersetzen
    else
        table.insert(h, 1, e)
        while #h > HISTORY_MAX do table.remove(h) end
    end
end
function mod:History() return (ns.db and ns.db.history) or {} end

local restoreFrom
function mod:RestoreHistory(i)
    local e = mod:History()[i]
    if not e then return end
    if planning then say("plane noch …") return end
    if tour then mod:Stop(true) end
    if e.mode == "dungeon" and e.dungeon then
        mod:StartDungeon(e.dungeon)                -- Ketten gehen weiter → frisch planen
        return
    end
    if not restoreFrom(e.saved or {}, "Reise wieder aufgenommen: " .. (e.label or "?")) then
        say("„" .. (e.label or "?") .. "“: davon ist nichts mehr offen.")
    else
        saveTour()
    end
end

restoreFrom = function(sv, msg)
    local inLog = {}
    for _, q in ipairs(doneQuests()) do inLog[q.id] = true end
    local stops = {}
    for _, st in ipairs(sv.stops) do
        local qs = {}
        for _, q in ipairs(st.quests or {}) do
            if q.act == "do" then
                local inlog = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(q.id)
                if inlog and not isDone(q.id) then qs[#qs + 1] = q end
            elseif q.act == "accept" then
                local done = C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(q.id)
                local inlog = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(q.id)
                if not done and not inlog then qs[#qs + 1] = q end
            elseif inLog[q.id] then
                qs[#qs + 1] = q
            end
        end
        if #qs > 0 then
            stops[#stops + 1] = { key = st.key, map = st.map, x = st.x, y = st.y, who = st.who, leg = st.leg, quests = qs }
        end
    end
    if #stops == 0 then return false end
    wipe(excluded)
    for _, id in ipairs(sv.excluded or {}) do excluded[id] = true end
    tour = { stops = stops, total = 0, allDone = sv.allDone, mode = sv.mode, zoneMap = sv.zoneMap, dungeon = sv.dungeon }
    if sv.dungeon then dungeonKey = sv.dungeon end
    for _, q in ipairs(doneQuests()) do knownDone[q.id] = true end
    say((msg or "Rundreise fortgesetzt") .. " (" .. #stops .. " Stopps, gleiche Reihenfolge).")
    continueTour()
    return true
end
mod.RestoreFrom = restoreFrom

-- Ben 10.12.: Ruhestein/Teleport/Tod → Position springt weit → Route neu rechnen
do
    local lastC, lastX, lastY, lastJump = nil, nil, nil, 0
    C_Timer.NewTicker(2, function()
        if not tour or planning or InCombatLockdown() then lastC = nil return end
        if UnitOnTaxi and UnitOnTaxi("player") then lastC = nil return end
        local pos = playerPos()
        if not pos then return end
        local c, x, y = worldPos(pos)
        if not c then return end
        if lastC and (c ~= lastC or math.sqrt((x - lastX) ^ 2 + (y - lastY) ^ 2) > 400)
            and GetTime() - lastJump > 30 then
            lastJump = GetTime()
            say("Ort gewechselt (Ruhestein/Teleport) – Route wird neu berechnet.")
            C_Timer.After(1, function() if tour and not planning then pcall(mod.Replan, mod) end end)
        end
        lastC, lastX, lastY = c, x, y
    end)
end

function mod:OnEnable()
    ns.RegisterEvent("QUEST_TURNED_IN", onTurnedIn)
    ns.RegisterEvent("QUEST_ACCEPTED", onAccepted)
    for _, e in ipairs({ "QUEST_TURNED_IN", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_LOG_UPDATE" }) do
        ns.RegisterEvent(e, function() if mod.PushDungeonStatus then mod.PushDungeonStatus() end end)
    end
    ns.RegisterEvent("CHAT_MSG_ADDON", onAddon)
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(BPREFIX) end
    ns.RegisterEvent("QUEST_LOG_UPDATE", onLogUpdate)
    -- Rundreise nach /reload genau so fortsetzen, wie sie war (keine Neuberechnung)
    C_Timer.After(4, function()
        local sv = ns.db.tour and ns.db.tour.saved
        if tour or planning or not (sv and sv.stops) then return end
        if not restoreFrom(sv) then ns.db.tour.saved = nil end
    end)
    -- in Shortest Path abgebrochen → hier auch vergessen
    C_Timer.After(2, function()
        local api = spf()
        if api and api.Subscribe then
            pcall(api.Subscribe, function(ch)
                if not (tour and ch and ch.ended) or planning then return end
                local ok, why = pcall(api.Ended, OWNER)
                -- Ben 03.12.: Quest in Shortest Path angeklickt („Navi an“) → die
                -- Rundreise bleibt, pausiert und zeigt die fremde Route oben an;
                -- ist die fertig, geht es mit der Rundreise weiter
                if ok and why == "replaced" then
                    tour.paused = GetTime()
                    if mod.UpdateTracker then pcall(mod.UpdateTracker, mod, true) end
                elseif ok and (why == "cancelled" or why == "cleared") and not tour.paused then
                    tour = nil
                    wipe(picked)
                end
            end)
        end
    end)
end

---------------------------------------------------------------------------
-- Dungeon Journal: Quests der Rundreise markieren (Ben 01.12.)
-- Kleines Kartensymbol rechts an der Questzeile und an Kettenschritten, solange
-- die Quest in der Rundreise steckt (annehmen, erledigen oder abgeben).
---------------------------------------------------------------------------
local MARK_ICON = "Interface\\Icons\\INV_Misc_Map_01"
local markedRows = setmetatable({}, { __mode = "k" })     -- Zeile → Quest-ID
local function setMark(row, id)
    if not row then return end
    markedRows[row] = id
    local on = id and tour and mod:QuestState(id) == "tour"
    if on and not row.htqMark then
        local t = row:CreateTexture(nil, "OVERLAY", nil, 7)
        t:SetSize(13, 13)
        t:SetPoint("TOPRIGHT", row, "TOPRIGHT", -3, -3)
        t:SetTexture(MARK_ICON)
        t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.htqMark = t
        if row.HookScript then
            row:HookScript("OnEnter", function(self)
                if self.htqMark and self.htqMark:IsShown() and GameTooltip:IsShown() then
                    GameTooltip:AddLine("How to Quest: in der Rundreise", 1, 0.82, 0)
                    GameTooltip:Show()
                end
            end)
        end
    end
    if row.htqMark then row.htqMark:SetShown(on and true or false) end
end
local function refreshMarks()
    for row, id in pairs(markedRows) do pcall(setMark, row, id) end
end
local function hookJournal()
    local f = FDJ()
    if not f or mod.journalHooked then return end
    mod.journalHooked = true
    if f.SetRowDungeonIcon then
        hooksecurefunc(f, "SetRowDungeonIcon", function(button)
            if button and button.questID then pcall(setMark, button, button.questID) end
        end)
    end
    if f.LayoutChainRows then
        hooksecurefunc(f, "LayoutChainRows", function(button, chain)
            local rows = button and button.chainRows
            if not (rows and type(chain) == "table") then return end
            for k, step in ipairs(chain) do
                if rows[k] and type(step) == "table" and step.id then pcall(setMark, rows[k], step.id) end
            end
        end)
    end
end
ns.callbacks[#ns.callbacks + 1] = refreshMarks
C_Timer.After(3, function() pcall(hookJournal) end)
ns.RegisterEvent("ADDON_LOADED", function(_, name)
    if name == "ForeverDungeonJournal" then pcall(hookJournal) end
end)
