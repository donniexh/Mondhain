-- Lagerfeuergeschichten (Ben 02.12.)
--
-- Zählt mit, was du zwischen zwei Rasten am Lagerfeuer erlebst: Gegner, Tode,
-- Häuten, Kräuter, Erz, Angeln, Quests, Gold, Wegstrecke, Flugzeit, Stufen.
-- Ben 10.12.: Erzählt wird beim Klick auf Mondhains Sitz-Knopf am Lagerfeuer
-- (Blizzard lässt eigene Emotes nur direkt nach einem Klick/Tastendruck durch –
-- verzögert oder automatisch wird still geblockt). Ob erzählt wird, entscheidet
-- der Zufall. Als Rast zählt erst die volle Minute am Feuer: Buff „Lagervorteile“
-- (1229741) kommt neu oder springt wieder auf 60 Min. Danach beginnt die nächste
-- Etappe bei null. Der Schlafsack („Ausruhen“ 1331671) zählt weiterhin als Rast.
--
-- /lagerfeuer          Stand seit der letzten Rast
-- /lagerfeuer test     zeigt nur dir einen Beispielspruch
-- /lagerfeuer an|aus   Sprüche an/aus
-- /lagerfeuer chance N Wahrscheinlichkeit in Prozent (Standard 35)

local ADDON = ...
local SIT_BUFF = 1331671        -- Ausruhen im Schlafsack
local CAMP_BONUS = 1229741      -- Lagervorteile (nach 1 Min. am Feuer, hält 60 Min.)
local COOLDOWN = 600            -- höchstens alle 10 Minuten ein Spruch
local REST_GAP = 120            -- zwei Rasten innerhalb von 2 Min. zählen als eine
local isSecret = issecretvalue or function() return false end

local db, cdb
local function L(...) print("|cffff9933Lagerfeuer|r: " .. string.format(...)) end

---------------------------------------------------------------------------
-- Zähler
---------------------------------------------------------------------------
local KEYS = { "kills", "deaths", "skins", "herbs", "ores", "fish", "quests", "gold", "yards", "taxi", "levels" }
local function fresh()
    local t = { since = time() }
    for _, k in ipairs(KEYS) do t[k] = 0 end
    return t
end
local function add(k, n)
    if not cdb then return end
    cdb.leg[k] = (cdb.leg[k] or 0) + (n or 1)
    cdb.total[k] = (cdb.total[k] or 0) + (n or 1)
end

-- Sammel-Zauber: IDs und (falls anders) Namen
local GATHER = {
    skins = { ids = { [8613] = true, [8617] = true, [8618] = true, [10768] = true, [32678] = true }, names = { "kürschnerei", "häuten", "skinning" } },
    herbs = { ids = { [2366] = true, [2368] = true, [3570] = true, [11993] = true }, names = { "kräutersammeln", "kräuterkunde", "herb gathering" } },
    ores  = { ids = { [2575] = true, [2576] = true, [3564] = true, [10248] = true }, names = { "bergbau", "mining" } },
    fish  = { ids = { [7620] = true, [7731] = true, [7732] = true, [18248] = true, [131474] = true }, names = { "angeln", "fishing" } },
}
local function gatherKind(spellID)
    if not spellID or isSecret(spellID) then return end
    for k, g in pairs(GATHER) do if g.ids[spellID] then return k end end
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID) or (GetSpellInfo and GetSpellInfo(spellID))
    if type(name) ~= "string" or isSecret(name) then return end
    name = name:lower()
    for k, g in pairs(GATHER) do
        for _, w in ipairs(g.names) do if name == w then return k end end
    end
end

---------------------------------------------------------------------------
-- Sprüche
---------------------------------------------------------------------------
-- { Schlüssel, ab wann erwähnenswert, „typisch“ (für die Gewichtung), Vorlagen }
local FACTS = {
    { "kills", 10, 40, {
        "%d Kreaturen haben seit dem letzten Feuer ins Gras gebissen.",
        "ich habe seit der letzten Rast %d Viecher erschlagen. Mir tun die Arme weh.",
        "%d Gegner. Ich hab mitgezählt. Fragt nicht, warum.",
    } },
    { "deaths", 1, 2, {
        "ich bin seit dem letzten Feuer %d Mal gestorben. Der Geistheiler kennt mich schon beim Vornamen.",
        "%d Mal tot umgefallen – und trotzdem hier. Das nenn ich Ausdauer.",
    } },
    { "skins", 5, 20, {
        "%d Tiere gehäutet. Mein Rucksack riecht entsprechend.",
        "seit dem letzten Feuer %d Felle abgezogen. Die Gerber lieben mich.",
    } },
    { "herbs", 5, 20, {
        "%d Kräuter gepflückt. Ich rieche wie eine Blumenwiese.",
        "seit der letzten Rast %d Pflanzen ausgerupft. Die Druiden dürfen das nicht erfahren.",
    } },
    { "ores", 5, 20, {
        "%d Erzadern abgebaut. Mein Rücken ist aus Stein.",
        "seit dem letzten Feuer %d Mal mit der Spitzhacke zugeschlagen. Kling, kling.",
    } },
    { "fish", 5, 15, {
        "%d Fische aus dem Wasser gezogen. Und keiner wollte freiwillig.",
        "%d Mal angebissen. Den großen hab ich natürlich trotzdem verloren.",
    } },
    { "quests", 3, 10, {
        "%d Aufträge erledigt. Alle wollten Bärenhintern. Immer Bärenhintern.",
        "seit der letzten Rast %d Quests abgegeben – und keiner hat Danke gesagt.",
    } },
    { "gold", 10000, 50000, {
        "%s verdient seit dem letzten Feuer. Die erste Runde geht auf mich. Vielleicht.",
        "%s in der Tasche. Klimper, klimper.",
    }, function(v) local g = math.floor(v / 10000); return g .. " Gold" end },
    { "yards", 3000, 15000, {
        "%s gelaufen. Meine Füße schreiben gerade einen Beschwerdebrief.",
        "seit der letzten Rast %s auf den Beinen. Wer hat diese Welt so groß gemacht?",
    }, function(v) return (v >= 1760 and string.format("%.1f Meilen", v / 1760) or (math.floor(v) .. " Schritt")) end },
    { "taxi", 300, 900, {
        "%s auf dem Greifen gesessen. Ich spür meinen Hintern nicht mehr.",
        "%s Flug. Der Greif hat die ganze Zeit gesummt.",
    }, function(v) return math.floor(v / 60) .. " Minuten" end },
    { "levels", 1, 1, {
        "%d Stufe(n) aufgestiegen seit dem letzten Feuer. Ich werd' langsam richtig gut.",
    } },
}
local OPENERS = {
    "lässt sich ans Feuer plumpsen: „Puh, was für eine Reise – %s“",
    "streckt die Füße zum Feuer: „%s“",
    "seufzt zufrieden und wärmt sich die Hände: „Leute – %s“",
    "starrt in die Flammen: „Wisst ihr was? %s“",
    "kramt im Rucksack und murmelt: „%s“",
}

local function upper1(s) return (s:gsub("^%l", string.upper):gsub("^ä", "Ä"):gsub("^ö", "Ö"):gsub("^ü", "Ü")) end

local function pickFact(leg)
    local cands, sum = {}, 0
    for _, f in ipairs(FACTS) do
        local v = leg[f[1]] or 0
        if v >= f[2] then
            local w = v / f[3]
            cands[#cands + 1] = { f = f, v = v, w = w }
            sum = sum + w
        end
    end
    if #cands == 0 then return end
    local r = math.random() * sum
    for _, c in ipairs(cands) do
        r = r - c.w
        if r <= 0 then
            local f = c.f
            local val = f[5] and f[5](c.v) or c.v
            return upper1(f[4][math.random(#f[4])]:format(val))
        end
    end
end

local function line(leg)
    local fact = pickFact(leg)
    if not fact then return end
    return OPENERS[math.random(#OPENERS)]:format(fact)
end

---------------------------------------------------------------------------
-- Am Feuer
---------------------------------------------------------------------------
-- Rast abschließen: Etappe sichern, Zähler auf null (erzählt wird hier nicht mehr)
local lastRestAt = 0
local function onRest()
    if GetTime() - lastRestAt < REST_GAP then return end
    lastRestAt = GetTime()
    cdb.last = cdb.leg
    cdb.leg = fresh()
    cdb.rests = (cdb.rests or 0) + 1
end

-- Erzählen – NUR aus einem Klick/Tastendruck heraus aufrufen (sonst blockt Blizzard)
local lastTry = 0
local function tell()
    if not cdb or db.enabled == false then return end
    if GetTime() - lastTry < 3 then return end      -- Klick feuert bei Drücken und Loslassen
    lastTry = GetTime()
    if time() - (db.lastSaid or 0) < COOLDOWN then return end
    if math.random(100) > (db.chance or 35) then return end
    local text = line(cdb.leg)
    if not text then return end
    local ok = pcall(SendChatMessage, text, "EMOTE")
    if ok then db.lastSaid = time() end
end
_G.LagerfeuerGeschichten_Erzaehlen = tell

local function auraExpires(id)
    local fn = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
    if not fn then return end
    local ok, d = pcall(fn, id)
    if not ok then return false end                 -- unlesbar
    if not d then return nil end                    -- nicht da
    local e = d.expirationTime
    if type(e) ~= "number" or isSecret(e) then return 0 end
    return e
end

-- nil = noch nicht geprüft (beim Einloggen mit Buff wird nichts gezählt)
local sleeping, bonusExp = nil, nil
local function checkSit()
    -- Schlafsack
    local s = auraExpires(SIT_BUFF)
    if s ~= false then
        local now = s ~= nil
        if now and sleeping == false then onRest() end
        sleeping = now
    end
    -- Lagervorteile: neu bekommen oder Laufzeit springt wieder hoch
    local b = auraExpires(CAMP_BONUS)
    if b == false then return end                   -- unlesbar: Stand halten
    -- bonusExp: nil = ungeprüft, false = nicht da, Zahl = läuft ab um
    if b ~= nil then
        if bonusExp == false then
            onRest()
        elseif type(bonusExp) == "number" and b > 0 and bonusExp > 0 and b > bonusExp + 60 then
            onRest()
        end
        bonusExp = b
    else
        bonusExp = false
    end
end

---------------------------------------------------------------------------
-- Wegstrecke und Flugzeit
---------------------------------------------------------------------------
local lastX, lastY, lastMap
local function stepTravel()
    if UnitOnTaxi and UnitOnTaxi("player") then
        add("taxi", 1); lastX = nil
        return
    end
    if UnitIsDeadOrGhost("player") then lastX = nil return end
    local y, x, _, map = UnitPosition("player")
    if not y or isSecret(y) or isSecret(x) then lastX = nil return end
    if lastX and map == lastMap then
        local d = math.sqrt((x - lastX) ^ 2 + (y - lastY) ^ 2)
        if d > 0.5 and d < 60 then add("yards", d) end     -- größere Sprünge = Teleport/Ruhestein
    end
    lastX, lastY, lastMap = x, y, map
end

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
local cleuWorks, lastKill, lastMoney = false, 0, nil
local function onEvent(_, e, ...)
    if e == "PLAYER_LOGIN" then
        LagerfeuerDB = LagerfeuerDB or {}
        LagerfeuerCharDB = LagerfeuerCharDB or {}
        db, cdb = LagerfeuerDB, LagerfeuerCharDB
        cdb.leg = cdb.leg or fresh()
        cdb.total = cdb.total or fresh()
        lastMoney = GetMoney()
        local t = 0
        ev:SetScript("OnUpdate", function(_, el)
            t = t + el
            if t < 1 then return end
            t = 0
            stepTravel()
            checkSit()
        end)
    elseif e == "COMBAT_LOG_EVENT_UNFILTERED" then
        local _, sub, _, src = CombatLogGetCurrentEventInfo()
        if sub == "PARTY_KILL" and not isSecret(src) and (src == UnitGUID("player") or src == UnitGUID("pet")) then
            cleuWorks = true; lastKill = GetTime()
            add("kills")
        end
    elseif e == "CHAT_MSG_COMBAT_XP_GAIN" then
        -- Rückfall, falls das Kampflog nicht lesbar ist: jede Kill-EP-Meldung zählt
        local msg = ...
        if not cleuWorks and type(msg) == "string" and not isSecret(msg) and msg:find("stirbt") then add("kills") end
    elseif e == "PLAYER_DEAD" then
        add("deaths")
    elseif e == "QUEST_TURNED_IN" then
        add("quests")
    elseif e == "PLAYER_LEVEL_UP" then
        add("levels")
    elseif e == "PLAYER_MONEY" then
        local m = GetMoney()
        if lastMoney and m > lastMoney then add("gold", m - lastMoney) end
        lastMoney = m
    elseif e == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, _, spellID = ...
        if unit == "player" then
            local k = gatherKind(spellID)
            if k then add(k) end
        end
    end
end
ev:SetScript("OnEvent", onEvent)
ev:RegisterEvent("PLAYER_LOGIN")
-- Kampflog seit Forever-Patch 14.12.2026 für Addons gesperrt (ADDON_ACTION_FORBIDDEN)
-- → nicht mehr anmelden; Kills zählen über die EP-Meldung (CHAT_MSG_COMBAT_XP_GAIN).
for _, e in ipairs({ "CHAT_MSG_COMBAT_XP_GAIN", "PLAYER_DEAD", "QUEST_TURNED_IN", "PLAYER_LEVEL_UP", "PLAYER_MONEY" }) do
    pcall(ev.RegisterEvent, ev, e)
end
pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")

---------------------------------------------------------------------------
-- /lagerfeuer
---------------------------------------------------------------------------
local LABEL = {
    kills = "Gegner", deaths = "Tode", skins = "gehäutet", herbs = "Kräuter", ores = "Erz",
    fish = "Fische", quests = "Quests", gold = "Gold", yards = "Strecke", taxi = "Flugzeit", levels = "Stufen",
}
local function fmtVal(k, v)
    for _, f in ipairs(FACTS) do if f[1] == k and f[5] then return f[5](v) end end
    return tostring(math.floor(v))
end

SLASH_LAGERFEUER1 = "/lagerfeuer"
SLASH_LAGERFEUER2 = "/lf"
SlashCmdList.LAGERFEUER = function(msg)
    if not cdb then return end
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "an" or msg == "aus" then
        db.enabled = msg == "an"
        L("Sprüche am Feuer %s.", db.enabled and "an" or "aus")
    elseif msg:match("^chance") then
        local n = tonumber(msg:match("(%d+)"))
        if n then db.chance = math.max(0, math.min(100, n)) end
        L("Spruch-Chance: %d %%.", db.chance or 35)
    elseif msg == "test" then
        local t = line(cdb.leg) or "(noch nichts Erzählenswertes passiert)"
        L("%s %s", UnitName("player"), t)
    else
        local parts = {}
        for _, k in ipairs(KEYS) do
            local v = cdb.leg[k] or 0
            if v > 0 then parts[#parts + 1] = LABEL[k] .. " " .. fmtVal(k, v) end
        end
        local mins = math.floor((time() - (cdb.leg.since or time())) / 60)
        L("seit der letzten Rast (%d Min.): %s", mins, #parts > 0 and table.concat(parts, " · ") or "noch nichts")
        L("Rasten bisher: %d · Sprüche %s, Chance %d %% · /lagerfeuer test|an|aus|chance N",
            cdb.rests or 0, db.enabled == false and "aus" or "an", db.chance or 35)
    end
end
