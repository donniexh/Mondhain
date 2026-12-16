-- Mondhain – Wächter 2: einzelne Symbole wie Blizzards Abklingzeiten-Manager,
-- nur für jeden Zauber und Gegenstand (Ben 28.11.)
--
-- Jedes Symbol ist ein eigenes kleines Schild an der Wand: einzeln verschiebbar
-- (Bearbeitungsmodus), haftet magnetisch an seinen Nachbarn, Mausrad = Größe,
-- Rechtsklick = eigene Einstellungen (Ton, Leuchten, nur im Kampf …).
--
-- Arten:
--   buff   – Nachbuffen: erscheint, wenn der Buff auf dir fehlt
--   debuff – am Ziel: deine Blutung/dein DoT mit Restzeit, fehlt = grau
--   dauer  – Laufzeit: eigener Effekt (z. B. Rasende Regeneration) läuft ab
--   cd     – Abklingzeit eines Zaubers oder Gegenstands, „bereit“ leuchtet
--
-- Forever hält im Kampf vieles geheim. Dann rechnet der Wächter mit eigenen
-- Eieruhren ab dem Wirken (wie bisher).

local _, ns = ...
local mod = ns.NewModule("Tracker")
ns.Tracker = mod

local MEDIA = "Interface\\AddOns\\Mondhain\\media\\"
local FONT = STANDARD_TEXT_FONT
local SIZE = 40
local SNAP, GAP = 14, 2

local db
local frames = {}        -- [id] = Symbol
local byName = {}        -- [Zaubername] = { { t = Eintrag, also = true/nil }, … }
local state = {}         -- [id] = Laufzustand
local testUntil = 0
local loginAt = GetTime()

local function isSecret(v) return ns.isSecret(v) end
local function clean(v) if v == nil or isSecret(v) then return nil end return v end

---------------------------------------------------------------------------
-- Voreinstellungen je Klasse (bekannte Nummern; Namen holt der Client)
---------------------------------------------------------------------------
local BUILTIN = {
    DRUID = {
        { id = "thorns", kind = "buff", ids = { 467, 782, 1075, 8914, 9756, 9910, 26992 }, dur = 600 },
        { id = "motw", kind = "buff", ids = { 1126, 5232, 6756, 5234, 8907, 9884, 9885, 26990 }, dur = 1800,
          also = { 21849, 21850, 26991 } },
        { id = "rake", kind = "debuff", ids = { 1822, 1823, 1824, 9904, 27003 }, dur = 9 },
        { id = "ff", kind = "debuff", ids = { 770, 778, 9749, 9907, 26993, 16857, 17390, 17391, 17392, 27011 }, dur = 40 },
        { id = "frenzied", kind = "dauer", ids = { 22842, 22895, 22896, 26999 }, dur = 10 },
    },
    PALADIN = {
        { id = "blessing", kind = "buff", label = "Segen", dur = 600,
          ids = { 19740, 19834, 19835, 19836, 19837, 19838, 25291, 27140, 19742, 19850, 19852, 19853, 19854,
                  25290, 27142, 20217, 20911, 20912, 20913, 20914, 27168, 19977, 19978, 19979, 27144, 1038 },
          also = { 25782, 25916, 27141, 25894, 25918, 27143, 25898, 25899, 27169, 25890, 27145, 25895 } },
        { id = "aura", kind = "buff", label = "Aura", dur = 0,
          ids = { 465, 10290, 643, 10291, 1032, 10292, 10293, 27149, 7294, 10298, 10299, 10300, 10301, 27150,
                  19746, 20218, 32223, 19876, 19895, 19896, 27151, 19888, 19897, 19898, 27152, 19891, 19899,
                  19900, 27153 } },
        { id = "rf", kind = "buff", ids = { 25780 }, dur = 1800, off = true },
    },
}
local COMMON = {
    { id = "food", kind = "buff", label = "Essen", dur = 1800, off = true, any = true,
      ids = { 19705, 33254, 35272, 43722, 46899, 19706, 19708, 19709, 19710, 19711,
              24799, 25694, 25941, 33256, 33257, 33259, 33261, 33263, 33265, 33268 } },
}
-- Ben 28.11.: Namen so, dass man sofort weiß, was gemeint ist
local KIND_LABEL = { buff = "Buff fehlt", debuff = "DoT am Gegner", dauer = "Buff aktiv / Proc", cd = "Zauber bereit" }
mod.KIND_LABEL = KIND_LABEL

---------------------------------------------------------------------------
-- Namen, Symbole, Dauer
---------------------------------------------------------------------------
local function spellName(id)
    local n
    if C_Spell and C_Spell.GetSpellName then n = clean(C_Spell.GetSpellName(id)) end
    if not n and GetSpellInfo then n = clean((GetSpellInfo(id))) end
    return n
end
local function spellIcon(id)
    local t
    if C_Spell and C_Spell.GetSpellTexture then t = clean(C_Spell.GetSpellTexture(id)) end
    if not t and GetSpellTexture then t = clean(GetSpellTexture(id)) end
    return t
end
local function spellByName(n)
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, n)
        if ok and type(info) == "table" and info.spellID then return info.spellID, info.iconID, info.name end
    end
    if GetSpellInfo then
        local name, _, icon, _, _, _, id = GetSpellInfo(n)
        if name then return id, icon, name end
    end
end
local function itemOf(text)
    local id = type(text) == "string" and tonumber(text:match("item:(%d+)")) or nil
    if not id and GetItemInfoInstant then
        local ok, iid = pcall(GetItemInfoInstant, text)
        if ok then id = iid end
    end
    if not id then return end
    local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (ns.GetItemInfo(id))
    local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (GetItemIcon and GetItemIcon(id))
    return id, icon, name
end

local descCache = {}
local function durationFromText(id)
    if descCache[id] ~= nil then return descCache[id] or nil end
    local txt
    if C_Spell and C_Spell.GetSpellDescription then txt = clean(C_Spell.GetSpellDescription(id)) end
    if not txt and GetSpellDescription then txt = clean(GetSpellDescription(id)) end
    if type(txt) ~= "string" or txt == "" then return nil end
    local s = txt:match("(%d+[,.]?%d*)%s*Sek") or txt:match("(%d+[,.]?%d*)%s*sec")
    local m = txt:match("(%d+)%s*Min") or txt:match("(%d+)%s*min")
    local d
    if m then d = tonumber(m) * 60 elseif s then d = tonumber((s:gsub(",", "."))) end
    descCache[id] = d or false
    return d
end

local function duration(t, also, spellID)
    local k = t.id .. (also and "_also" or "")
    if db.learned[k] then return db.learned[k] end
    if spellID and not isSecret(spellID) then
        local d = durationFromText(spellID)
        if d then return d end
    end
    return (also and t.alsoDur) or t.dur or 10
end

-- Ben 05.12.: Einzel- und Gruppenversion zählen gegenseitig (Gabe ↔ Mal der Wildnis usw.)
local SAME_FAMILIES = {
    { { 1126, 5232, 6756, 5234, 8907, 9884, 9885, 26990 }, { 21849, 21850, 26991 } },     -- Mal / Gabe der Wildnis
    { { 1243, 1244, 1245, 2791, 10937, 10938, 25389 }, { 21562, 21564, 25392 } },         -- Seelenstärke / Gebet
    { { 1459, 1460, 1461, 10156, 10157, 27126 }, { 23028, 27127 } },                      -- Arkane Intelligenz / Brillanz
    { { 14752, 14818, 14819, 27841, 25312 }, { 27681, 32999 } },                          -- Göttlicher Willen / Gebet der Willenskraft
    { { 976, 10957, 10958, 25433 }, { 27683, 39374 } },                                   -- Schattenschutz / Gebet
}
local function addFamilies(t)
    t.alsoIDs = {}
    for _, fam in ipairs(SAME_FAMILIES) do
        local namesA, namesB = {}, {}
        for _, id in ipairs(fam[1]) do local n = spellName(id); if n then namesA[n] = true end end
        for _, id in ipairs(fam[2]) do local n = spellName(id); if n then namesB[n] = true end end
        for k = 1, 2 do
            local mine, other = k == 1 and namesA or namesB, k == 1 and namesB or namesA
            local hit = false
            for n in pairs(t.names) do if mine[n] then hit = true end end
            if hit then
                for n in pairs(other) do if not t.names[n] then t.alsoNames[n] = true end end
                for _, id in ipairs(fam[k == 1 and 2 or 1]) do t.alsoIDs[#t.alsoIDs + 1] = id end
            end
        end
    end
end

-- Eintrag mit Namen/Symbol versorgen
local function resolve(t)
    t.names = {}
    t.alsoNames = {}
    t.spellID, t.icon = nil, t.icon
    for _, id in ipairs(t.ids or {}) do
        local n = spellName(id)
        if n then
            t.names[n] = true
            if not t.spellID then t.spellID, t.name = id, t.label or n; t.icon = spellIcon(id) or t.icon end
        end
    end
    for _, id in ipairs(t.also or {}) do
        local n = spellName(id)
        if n then t.alsoNames[n] = true end
    end
    if t.custom then
        if t.item then
            local id, icon, name = itemOf("item:" .. t.item)
            t.icon = icon or t.icon
            t.name = name or t.text
        else
            local id, icon, name = spellByName(t.text)
            if id then t.spellID, t.icon = id, icon or t.icon end
            t.name = name or t.text
            t.names[t.name] = true
            t.names[t.text] = true
        end
    end
    t.name = t.name or t.label or t.id
    t.icon = t.icon or (db.icons and db.icons[t.id]) or 134400
    if t.kind == "buff" then addFamilies(t) end
    t.mhIDs, t.mhIDsN = nil, nil
end

local function rebuildNames()
    wipe(byName)
    for _, t in ipairs(db.list) do
        resolve(t)
        for n in pairs(t.names) do byName[n] = byName[n] or {}; table.insert(byName[n], { t = t }) end
        for n in pairs(t.alsoNames) do byName[n] = byName[n] or {}; table.insert(byName[n], { t = t, also = true }) end
    end
end

---------------------------------------------------------------------------
-- Liste anlegen (einmalig aus den Voreinstellungen, alte Wächter-Schalter übernehmen)
---------------------------------------------------------------------------
local function copyBuiltin(b, old)
    local t = {}
    for k, v in pairs(b) do t[k] = v end
    t.on = not b.off
    if old then
        local w = (b.kind == "buff") and old.remind or ((b.kind == "debuff") and old.dots) or nil
        if w and w[b.id] ~= nil then t.on = w[b.id] and true or false end
    end
    t.sound, t.glow, t.combatOnly, t.showActive = true, true, false, false
    if b.kind == "dauer" then t.soundStart, t.soundEnd = false, true end
    if b.kind == "debuff" then t.combatOnly = true end
    t.off = nil
    return t
end

local function ensureList()
    db.list = db.list or {}
    db.learned = db.learned or {}
    db.icons = db.icons or {}
    local _, class = UnitClass("player")
    local have = {}
    for _, t in ipairs(db.list) do have[t.id] = t end
    for _, t in ipairs(db.list) do
        if t.kind == "dauer" and t.soundEnd == nil then t.soundEnd = not t.soundStart end
    end
    local old = ns.db.watch
    -- Ben 30.11.: ein neuer Charakter startet mit leerer Liste (keine Druiden-Zauber
    -- beim Krieger); Voreinstellungen nur dort, wo es die Liste schon gab
    if db.noBuiltin == nil then db.noBuiltin = (ns.freshChar and #db.list == 0) and true or false end
    for _, src in ipairs({ BUILTIN[class] or {}, COMMON }) do
        for _, b in ipairs(src) do
            local t = have[b.id]
            if not t and db.noBuiltin then
                -- nichts anlegen
            elseif not t then
                db.list[#db.list + 1] = copyBuiltin(b, old)
            else
                -- Nummern immer aus dem Code (neue Ränge), Einstellungen bleiben
                t.ids, t.also, t.kind, t.label, t.any = b.ids, b.also, b.kind, b.label, b.any
                t.dur = t.dur or b.dur
            end
        end
    end
end

---------------------------------------------------------------------------
-- Lesen
---------------------------------------------------------------------------
-- Ben 16.12. (Ironforge, Maus/Bildrate spacken): readAuras baute alle 0,5 s je Aura
-- eine neue Tabelle (größter Müll-Erzeuger in /mh last). Jetzt je Einheit/Filter
-- ein fester Puffer, Einträge werden wiederverwendet. Das Ergebnis gilt nur bis
-- zum nächsten Aufruf mit derselben Einheit/Filter – Werte daraus kopieren.
local auraBuf = {}      -- [unit .. filter] = { found = {}, spare = {} }
local cur, curSecret, curReadable
local function bufFor(unit, filter)
    local key = unit .. "|" .. (filter or "")
    local b = auraBuf[key]
    if not b then b = { found = {}, spare = {} }; auraBuf[key] = b end
    local found, spare = b.found, b.spare
    for name, e in pairs(found) do spare[#spare + 1] = e; found[name] = nil end
    return b
end
local function put(b, name, exp, dur, icon)
    local found = b.found
    local e = found[name]
    if not e then
        local spare = b.spare
        local n = #spare
        if n > 0 then e = spare[n]; spare[n] = nil else e = {} end
        found[name] = e
    end
    e.exp, e.dur, e.icon = clean(exp) or 0, clean(dur) or 0, clean(icon)
end
local function eachAura(d)
    local name = d.name
    if name == nil or isSecret(name) then curSecret = true return true end
    curReadable = true
    put(cur, name, d.expirationTime, d.duration, d.icon)
end

local function readAuras(unit, filter)
    local b = bufFor(unit, filter)
    local found, readable = b.found, false
    -- Ben 14.12.: erst über Plätze lesen (wie die Rahmen) – die alte Liste lieferte
    -- im Schlachtfeld gar nichts, und „gar nichts gelesen“ wurde als „kein Buff da“
    -- gewertet → Dornen/Mal galten als fehlend, obwohl sie drauf waren
    if ns.ForEachAura then
        cur, curSecret, curReadable = b, false, false
        ns.ForEachAura(unit, filter, eachAura)
        cur = nil
        if curSecret then return nil end
        if curReadable then return found end
    end
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, d = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
            if not ok or not d then break end
            local name = d.name
            if name == nil or isSecret(name) then return nil end
            readable = true
            put(b, name, d.expirationTime, d.duration, d.icon)
        end
    end
    if not readable and UnitAura then
        for i = 1, 40 do
            local ok, name, icon, _, _, dur, exp = pcall(UnitAura, unit, i, filter)
            if not ok or not name then break end
            if isSecret(name) then return nil end
            readable = true
            put(b, name, exp, dur, icon)
        end
    end
    if not readable and ns.Restricted() then return nil end
    -- nichts lesbar: lieber „unbekannt“ (dann fragt der Wächter gezielt nach Namen/ID)
    -- als „nichts drauf“
    if not readable and filter == "HELPFUL" then return nil end
    return found
end

-- zweiter Weg, wenn die Liste im Kampf verdeckt ist: gezielt nach Namen fragen
-- liefert Treffer, false (sicher nicht da) oder nil (unbekannt)
-- Ben 01.12.: im Kampf findet die Suche nach Namen nichts mehr (Namen geheim) –
-- deshalb zuerst nach Zauber-ID fragen; die Zuordnung macht das Spiel selbst.
-- IDs werden außerhalb des Kampfes aus den Namen gelernt und gemerkt.
local KNOWN_IDS = { ["Freizaubern"] = { 16870 }, ["Clearcasting"] = { 16870, 12536 } }
local function auraIDs(t)
    if t.mhIDs and (t.mhIDsN or 0) > 0 then return t.mhIDs end
    local ids, n = t.mhIDs or {}, 0
    if t.spellID then ids[t.spellID] = true end
    for _, id in ipairs(t.also or {}) do ids[id] = true end
    for _, id in ipairs(t.alsoIDs or {}) do ids[id] = true end
    for name in pairs(t.names or {}) do
        for _, id in ipairs(KNOWN_IDS[name] or {}) do ids[id] = true end
        if not InCombatLockdown() and C_Spell and C_Spell.GetSpellInfo then
            local ok, info = pcall(C_Spell.GetSpellInfo, name)
            if ok and info and info.spellID and not isSecret(info.spellID) then ids[info.spellID] = true end
        end
    end
    for _ in pairs(ids) do n = n + 1 end
    t.mhIDs, t.mhIDsN = ids, n
    return ids
end

local function auraByName(t)
    local f = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
    local byID = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
    if byID then
        for id in pairs(auraIDs(t)) do
            local ok, d = pcall(byID, id)
            if ok and d and not isSecret(d) then
                return { exp = clean(d.expirationTime) or 0, dur = clean(d.duration) or 0, icon = clean(d.icon) }
            end
        end
    end
    if not f then return nil end
    local unknown = false
    local ask = {}
    for n in pairs(t.names) do ask[n] = true end
    for n in pairs(t.alsoNames or {}) do ask[n] = true end
    for n in pairs(ask) do
        local ok, d = pcall(f, "player", n, "HELPFUL")
        if not ok then unknown = true
        elseif d then
            if isSecret(d) then unknown = true
            else
                -- Ben 30.11.: im Kampf sind Name/Dauer verschlüsselt – dass überhaupt
                -- eine Antwort kommt, heißt aber „Aura ist da“ (Freizaubern im Kampf)
                return { exp = clean(d.expirationTime) or 0, dur = clean(d.duration) or 0, icon = clean(d.icon) }
            end
        end
    end
    if unknown then return nil end
    return false
end

-- Ben 10.12.: Freizaubern kam im Kampf nie – Liste und Namen sind dann geheim,
-- und die Abfrage nach ID liefert oft nichts. Zusätzliche Wege, die auch im Kampf
-- noch etwas melden: Kampflog (Aura drauf/weg) und UNIT_AURA mit Aura-Nummern.
local sig = {}          -- [t.id] = { on = true/false, exp = Zahl, via = "…" }
local instTo = {}       -- [auraInstanceID] = t.id
mod.sig = sig
local diag = false
local function note(t, on, via)
    local was = sig[t.id] and sig[t.id].on
    -- Ben 14.12.: bei Buffs (Dornen, Mal …) keine geratene Dauer – sonst galt der Buff
    -- nach 15 s als abgelaufen, wenn das Spiel ihn nicht lesen lässt (Schlachtfeld)
    local d = (db.learned and db.learned[t.id]) or (t.kind ~= "buff" and 15 or nil)
    sig[t.id] = { on = on, exp = (on and d) and (GetTime() + d) or nil, via = via, at = GetTime() }
    if diag and was ~= on then ns.Print(("Wächter-Diag: %s %s (über %s)"):format(t.name or t.id, on and "AN" or "aus", via)) end
end
local function entriesForID(id)
    if not id or isSecret(id) then return end
    local out
    for _, t in ipairs(db.list or {}) do
        if t.on and (t.kind == "dauer" or t.kind == "buff") and auraIDs(t)[id] then
            out = out or {}; out[#out + 1] = t
        end
    end
    return out
end
local playerGUID   -- Ben 14.12.: einmal merken statt bei jedem Kampflog-Eintrag fragen
local function onCLEU()
    local _, sub, _, _, _, _, _, dst, _, _, _, spellID = CombatLogGetCurrentEventInfo()
    playerGUID = playerGUID or UnitGUID("player")
    if isSecret(dst) or dst ~= playerGUID then return end
    if sub ~= "SPELL_AURA_APPLIED" and sub ~= "SPELL_AURA_REFRESH" and sub ~= "SPELL_AURA_REMOVED" then return end
    for _, t in ipairs(entriesForID(spellID) or {}) do note(t, sub ~= "SPELL_AURA_REMOVED", "Kampflog") end
end
local function onUnitAura(unit, info)
    if unit ~= "player" or type(info) ~= "table" then return end
    for _, a in ipairs(info.addedAuras or {}) do
        local id = a.spellId
        local list = entriesForID(id)
        if list then
            for _, t in ipairs(list) do
                note(t, true, "UNIT_AURA")
                if a.auraInstanceID and not isSecret(a.auraInstanceID) then instTo[a.auraInstanceID] = t.id end
                local e = clean(a.expirationTime)
                if e and e > 0 then sig[t.id].exp = e end
            end
        end
    end
    for _, iid in ipairs(info.removedAuraInstanceIDs or {}) do
        local tid = (not isSecret(iid)) and instTo[iid]
        if tid then
            instTo[iid] = nil
            for _, t in ipairs(db.list or {}) do if t.id == tid then note(t, false, "UNIT_AURA") end end
        end
    end
end
mod.OnCLEU, mod.OnUnitAura = onCLEU, onUnitAura
function mod:Diag(on) diag = on; ns.Print("Wächter-Diag " .. (on and "an – zeigt im Chat, wenn Freizaubern & Co. erkannt werden" or "aus")) end

local function findIn(list, t)
    for n in pairs(t.names) do if list[n] then return list[n], n, false end end
    for n in pairs(t.alsoNames) do if list[n] then return list[n], n, true end end
end

-- /mh wächter warum (Ben 14.12.): je Buff, was jeder Weg sagt – in einem Fenster
function mod:Why()
    if not db then return end
    local now = GetTime()
    local me = readAuras("player", "HELPFUL")
    if mod.auraDirty then mod.auraDirty.player = true end   -- gleicher Puffer wie im Wächter-Lauf
    local cnt = 0
    for _ in pairs(me or {}) do cnt = cnt + 1 end
    local lines = { ("Wächter – Liste: %s · gesperrt: %s · Kampf: %s"):format(
        me and (cnt .. " Buffs lesbar") or "nicht lesbar", tostring(ns.Restricted()), tostring(InCombatLockdown())) }
    for _, t in ipairs(db.list or {}) do
        if t.on and (t.kind == "buff" or t.kind == "dauer") then
            local hit = me and findIn(me, t)
            local okH, h = pcall(auraByName, t)
            local sg, st = sig[t.id], state[t.id] or {}
            local nIDs = 0
            for _ in pairs(auraIDs(t)) do nIDs = nIDs + 1 end
            lines[#lines + 1] = ("%s: Liste %s · Abfrage %s (%d IDs) · Kampflog %s · Stand %s%s"):format(
                t.name or t.id,
                me and (hit and "da" or "fehlt") or "?",
                okH and (h and "da" or (h == false and "fehlt" or "?")) or "Fehler", nIDs,
                sg and (("%s vor %ds"):format(sg.on and "an" or "aus", math.floor(now - (sg.at or now)))) or "–",
                st.present and "da" or "FEHLT",
                (st.expires and st.expires > 0) and (" (läuft ab in %ds)"):format(math.floor(st.expires - now)) or "")
        end
    end
    local text = table.concat(lines, "\n")
    if ns.ShowDiag then ns.ShowDiag(text, 40 + #lines * 16) else ns.Print(text) end
end

local function targetKey()
    if not UnitExists("target") then return nil end
    local ok, g = pcall(UnitGUID, "target")
    if ok and g and not isSecret(g) then return g end
    return "target"
end

local function readCooldown(t)
    local s, d
    if t.item then
        local f = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
        if f then
            local ok, a, b = pcall(f, t.item)
            if ok then s, d = a, b end
        end
    elseif t.spellID or t.text then
        if C_Spell and C_Spell.GetSpellCooldown then
            local ok, info = pcall(C_Spell.GetSpellCooldown, t.spellID or t.text)
            if ok and type(info) == "table" then s, d = info.startTime, info.duration end
        elseif GetSpellCooldown then
            local ok, a, b = pcall(GetSpellCooldown, t.spellID or t.text)
            if ok then s, d = a, b end
        end
    end
    if s == nil or d == nil or isSecret(s) or isSecret(d) then return nil end
    if d <= 1.6 then return 0 end              -- nur globale Abklingzeit = bereit
    if d > 1.6 then db.learned[t.id .. "_cd"] = d end
    return s + d
end

local timers = {}   -- debuff: [Zielschlüssel][id] = { exp, dur }

-- Ben 16.12. (Ironforge): Auren nur neu lesen, wenn das Spiel eine Änderung
-- meldet (UNIT_AURA / Zielwechsel) – sonst höchstens alle 5 s zur Sicherheit.
-- Jedes Lesen erzeugt im Spiel je Aura eine neue Tabelle (Müll → Ruckler).
-- Unlesbar (nil, Kampf/Sperre) wird nach 1 s erneut versucht.
local auraDirty = { player = true, target = true }
local auraAt, auraVal = { player = 0, target = 0 }, {}
local function cachedAuras(unit, filter, now)
    local age = now - auraAt[unit]
    if auraDirty[unit] or age > 5 or (auraVal[unit] == nil and age > 1) then
        auraVal[unit] = readAuras(unit, filter)
        auraDirty[unit], auraAt[unit] = false, now
    end
    return auraVal[unit]
end
mod.auraDirty = auraDirty

local function update()
    local now = GetTime()
    local early = now - loginAt < 8
    -- Ben 05.12.: beim Boss-Pull (und 3 s danach) nie „fehlt“ aus einer leeren Liste schließen
    if ns.Restricted() then mod.restrictedAt = now end
    local careful = mod.restrictedAt and now - mod.restrictedAt < 3
    local me = (not early) and cachedAuras("player", "HELPFUL", now) or nil
    if me and next(me) == nil and careful then me = nil end
    -- Ben 14.12.: im Schlachtfeld liefert die Liste nur einen Teil der Buffs (Dornen/Mal
    -- fehlten darin, obwohl drauf) → dort nie aus der Liste „fehlt“ schließen, sondern
    -- gezielt fragen; „fehlt“ nur, wenn das Spiel das Ende meldet oder die Uhr abläuft
    local inst, itype = IsInInstance()
    local pvp = inst and (itype == "pvp" or itype == "arena")
    if pvp then me = nil end
    local tk = targetKey()
    local tgt = tk and cachedAuras("target", "HARMFUL|PLAYER", now) or nil
    for _, t in ipairs(db.list) do
        local st = state[t.id] or {}
        state[t.id] = st
        if t.kind == "buff" or t.kind == "dauer" then
            -- Ben 28.11.: direkt nach dem eigenen Wirken ist die Aura oft noch nicht
            -- lesbar (oder heißt anders) → dann der eigenen Eieruhr glauben, statt
            -- sofort „weg“ zu melden (sonst kam die Ablauf-Ansage beim Aufpoppen)
            local trustTimer = st.castAt and (now - st.castAt < 2
                or (not st.seen and st.expires and st.expires > now))
            if me then
                local hit, n, also = findIn(me, t)
                if hit then
                    st.seen = true
                    st.present = true
                    st.expires = (hit.exp and hit.exp > 0) and hit.exp or 0
                    st.dur = (hit.dur and hit.dur > 0) and hit.dur or st.dur
                    if hit.dur and hit.dur > 0 then db.learned[t.id .. (also and "_also" or "")] = hit.dur end
                    if hit.icon and t.custom then db.icons[t.id] = hit.icon; t.icon = hit.icon end
                elseif careful or trustTimer then
                    if st.present and st.expires and st.expires > 0 and st.expires <= now then st.present = false end
                else
                    st.present, st.expires = false, nil
                end
            else
                local h = (not early) and auraByName(t)
                -- Ben 10.12.: Kampflog/UNIT_AURA wissen es oft besser als die Abfrage
                local sg = sig[t.id]
                if sg and now - (sg.at or 0) < 60 then
                    if sg.on and (not sg.exp or sg.exp > now) then
                        h = { exp = sg.exp or 0, dur = (db.learned and db.learned[t.id]) or 0 }
                    elseif sg.on == false then
                        h = false
                    end
                end
                if h then
                    st.seen = true
                    st.present, st.byTimer = true, nil
                    st.expires = (h.exp and h.exp > 0) and h.exp or 0
                    st.dur = (h.dur and h.dur > 0) and h.dur or st.dur
                    if h.icon and t.custom then db.icons[t.id] = h.icon; t.icon = h.icon end
                elseif h == false and (t.kind == "dauer" or t.showActive or (sg and sg.on == false and now - (sg.at or 0) < 60)) and not trustTimer then
                    -- Procs/„aktiv zeigen“: sicher weg → Symbol aus (Buff-fehlt-Warnungen
                    -- bleiben vorsichtig, damit im Kampf kein Fehlalarm kommt)
                    st.present, st.expires = false, nil
                elseif pvp and t.kind == "buff" and st.present == false and not st.byTimer and not (sg and sg.on == false) then
                    st.present = nil   -- unbekannt: keine Warnung
                elseif st.present and st.expires and st.expires > 0 and st.expires <= now then
                    st.present, st.byTimer = false, true
                end
            end
        elseif t.kind == "debuff" then
            local tt = tk and (timers[tk] or {})
            if tk then timers[tk] = tt end
            if tgt and tt then
                local hit = findIn(tgt, t)
                if hit and hit.exp and hit.exp > 0 then
                    tt[t.id] = { exp = hit.exp, dur = (hit.dur and hit.dur > 0) and hit.dur or duration(t) }
                    if hit.dur and hit.dur > 0 then db.learned[t.id] = hit.dur end
                else
                    tt[t.id] = nil
                end
            end
            local x = tt and tt[t.id]
            if x and x.exp <= now then tt[t.id] = nil; x = nil end
            st.present = x and true or false
            st.expires, st.dur = x and x.exp, x and x.dur
            st.tk = tk
        elseif t.kind == "cd" then
            local e = readCooldown(t)
            if e ~= nil then st.cdEnd = e end
            if st.cdEnd and st.cdEnd > 0 and st.cdEnd <= now then st.cdEnd = 0 end
            st.present = not (st.cdEnd and st.cdEnd > now)   -- present = bereit
            st.expires = st.cdEnd
            st.dur = db.learned[t.id .. "_cd"]
        end
    end
end

---------------------------------------------------------------------------
-- Eigene Zauber mitschreiben (Kampf: Auren/IDs oft geheim)
---------------------------------------------------------------------------
local sentTarget, intent, slotSpell = {}, nil, {}
local function onSent(unit, target, castGUID)
    if unit ~= "player" or not castGUID or isSecret(castGUID) then return end
    sentTarget[castGUID] = clean(target) or ""
end
local function castOnSelf(castGUID)
    local tn = castGUID and not isSecret(castGUID) and sentTarget[castGUID]
    if castGUID and not isSecret(castGUID) then sentTarget[castGUID] = nil end
    if tn ~= nil and tn ~= "" and tn ~= false then return tn == UnitName("player") end
    if UnitExists("target") and not UnitIsUnit("target", "player") then
        local ok, friend = pcall(UnitIsFriend, "player", "target")
        if ok and friend and not isSecret(friend) then return false end
    end
    return true
end
local function cacheSlots()
    if not GetActionInfo then return end
    for slot = 1, 180 do
        local ok, kind, id = pcall(GetActionInfo, slot)
        if ok and kind == "spell" and id and not isSecret(id) then slotSpell[slot] = spellName(id)
        elseif ok and kind == "macro" and id and not isSecret(id) and GetMacroSpell then
            local ok2, sid = pcall(GetMacroSpell, id)
            slotSpell[slot] = (ok2 and sid and not isSecret(sid)) and spellName(sid) or nil
        elseif ok then slotSpell[slot] = nil end
    end
end
local function noteIntent(n)
    if type(n) == "string" and not isSecret(n) and byName[n] then intent = { name = n, t = GetTime() } end
end
local function hookIntent()
    if mod.hooked then return end
    mod.hooked = true
    if UseAction then hooksecurefunc("UseAction", ns.Timed("Tracker Hook UseAction Z.601", function(slot)
        if type(slot) == "number" then noteIntent(slotSpell[slot]) end
    end)) end
    if CastSpellByName then hooksecurefunc("CastSpellByName", ns.Timed("Tracker Hook CastSpellByName Z.604", function(n)
        if type(n) == "string" then noteIntent((n:gsub("%(.-%)", ""):gsub("^%s+", ""):gsub("%s+$", ""))) end
    end)) end
    if CastSpellByID then hooksecurefunc("CastSpellByID", ns.Timed("Tracker Hook CastSpellByID Z.607", function(id)
        if type(id) == "number" then noteIntent(spellName(id)) end
    end)) end
end

local function onSucceeded(unit, castGUID, spellID)
    if unit ~= "player" then return end
    local n = (spellID and not isSecret(spellID)) and spellName(spellID) or nil
    local hits = n and byName[n]
    if not hits and intent and GetTime() - intent.t < 2.5 then hits = byName[intent.name] end
    intent = nil
    if not hits then return end
    local now = GetTime()
    local onSelf
    for _, h in ipairs(hits) do
        local t = h.t
        local st = state[t.id] or {}
        state[t.id] = st
        if t.kind == "buff" then
            if onSelf == nil then onSelf = castOnSelf(castGUID) end
            if h.also or onSelf then
                st.castAt, st.seen = now, false
                st.present = true
                local d = duration(t, h.also, spellID)
                st.expires = d > 0 and (now + d) or 0
            end
        elseif t.kind == "dauer" then
            st.castAt, st.seen = now, false
            st.present = true
            st.dur = duration(t, nil, spellID)
            st.expires = now + st.dur
        elseif t.kind == "debuff" then
            local k = targetKey()
            if k then
                timers[k] = timers[k] or {}
                local d = duration(t, nil, spellID)
                timers[k][t.id] = { exp = now + d, dur = d }
            end
        elseif t.kind == "cd" and not t.item then
            -- nur wenn das Spiel die Abklingzeit nicht verrät
            if readCooldown(t) == nil then
                local d = db.learned[t.id .. "_cd"]
                if not d and GetSpellBaseCooldown and spellID and not isSecret(spellID) then
                    local ok, ms = pcall(GetSpellBaseCooldown, spellID)
                    if ok and type(ms) == "number" and not isSecret(ms) and ms > 1600 then d = ms / 1000 end
                end
                if d then st.cdEnd = now + d end
            end
        end
    end
end

---------------------------------------------------------------------------
-- Ansage
---------------------------------------------------------------------------
local function ttsVoice()
    if not (C_VoiceChat and C_VoiceChat.GetTtsVoices) then return end
    local ok, voices = pcall(C_VoiceChat.GetTtsVoices)
    if not ok or type(voices) ~= "table" or #voices == 0 then return end
    for _, v in ipairs(voices) do if db.voiceName and v.name == db.voiceName then return v.voiceID end end
    for _, v in ipairs(voices) do
        local n = (v.name or ""):lower()
        if n:find("stefan") or (n:find("male") and not n:find("female")) then return v.voiceID end
    end
    return voices[1].voiceID
end
-- force = Probe aus dem Menü (auch wenn die Sprachausgabe aus ist)
-- liefert "file" (eigene Aufnahme), "tts" (Systemstimme) oder nil
-- Aufnahme gesucht unter stimme\<id>.ogg, sonst stimme\<Zauber-ID>.ogg
-- (Ben 28.11.: Systemstimme schweigt in Forever → ohne Aufnahme ein Warnton)
local function warnSound()
    local kit = SOUNDKIT and (SOUNDKIT.RAID_WARNING or SOUNDKIT.READY_CHECK)
    if kit and PlaySound then pcall(PlaySound, kit, "Master") return true end
    return pcall(PlaySoundFile, "Sound\\Interface\\RaidWarning.ogg", "Master")
end
-- Ben 28.11.: Lautstärke. WoW hat keinen Regler je Datei – dieselbe Datei
-- 2× oder 3× gleichzeitig abgespielt ist hörbar lauter (+6 / +9,5 dB).
local function playLoud(path)
    local ok, will = pcall(PlaySoundFile, path, "Master")
    if not (ok and will) then return false end
    for _ = 2, math.max(1, math.min(3, db.loud or 1)) do pcall(PlaySoundFile, path, "Master") end
    return true
end
function mod:Speak(t, force)
    if not t or (db.voice == false and not force) then return end
    if playLoud(MEDIA .. "stimme\\" .. (t.id or "x") .. ".ogg") then return "file" end
    if t.spellID and not isSecret(t.spellID) then
        if playLoud(MEDIA .. "stimme\\" .. t.spellID .. ".ogg") then return "file" end
    end
    -- auch nach dem Namen: „Freizaubern“ → stimme\freizaubern.ogg
    local nm = t.name and not isSecret(t.name) and t.name:lower():gsub("ä", "ae"):gsub("ö", "oe"):gsub("ü", "ue"):gsub("ß", "ss"):gsub("[^%w]", "")
    if nm and nm ~= "" then
        if playLoud(MEDIA .. "stimme\\" .. nm .. ".ogg") then return "file" end
    end
    if db.fallback ~= "tts" then
        warnSound()
        return "warn"
    end
    local id = ttsVoice()
    if id and C_VoiceChat.SpeakText then
        local dest = Enum and Enum.VoiceTtsDestination and (Enum.VoiceTtsDestination.QueuedLocalPlayback
            or Enum.VoiceTtsDestination.LocalPlayback) or 1
        pcall(C_VoiceChat.SpeakText, id, t.name or t.id, dest, db.voiceRate or -1, db.voiceVolume or 100)
        return "tts"
    end
    warnSound()
    return "warn"
end
function mod:Voices()
    local out = {}
    if C_VoiceChat and C_VoiceChat.GetTtsVoices then
        local ok, v = pcall(C_VoiceChat.GetTtsVoices)
        if ok and type(v) == "table" then for _, x in ipairs(v) do out[#out + 1] = x.name end end
    end
    return out
end

---------------------------------------------------------------------------
-- Symbole
---------------------------------------------------------------------------
local function uiRect(f)
    local l, b, w, h = f:GetLeft(), f:GetBottom(), f:GetWidth(), f:GetHeight()
    if not (l and b) then return end
    local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return l * k, b * k, w * k, h * k, k
end

-- magnetisch: nach dem Loslassen an den nächsten Nachbarn andocken
local function snap(f, t)
    local l, b, w, h, k = uiRect(f)
    if not l then return end
    local best, bx, by
    for id, o in pairs(frames) do
        if o ~= f and o:IsShown() then
            local ol, ob, ow, oh = uiRect(o)
            if ol then
                local cands = {
                    { ol + ow + GAP, nil }, { ol - w - GAP, nil },   -- rechts / links daneben
                    { nil, ob + oh + GAP }, { nil, ob - h - GAP },   -- darüber / darunter
                }
                for i, c in ipairs(cands) do
                    local nx, ny = c[1] or l, c[2] or b
                    if i <= 2 then
                        -- nur wenn auf gleicher Höhe ungefähr, dann bündig ausrichten
                        if math.abs((b + h / 2) - (ob + oh / 2)) < SNAP + h / 2 then
                            if math.abs((b + h / 2) - (ob + oh / 2)) < SNAP then ny = ob + (oh - h) / 2 end
                        else nx = nil end
                    else
                        if math.abs((l + w / 2) - (ol + ow / 2)) < SNAP + w / 2 then
                            if math.abs((l + w / 2) - (ol + ow / 2)) < SNAP then nx = ol + (ow - w) / 2 end
                        else ny = nil end
                    end
                    if nx and ny then
                        local d = math.abs(nx - l) + math.abs(ny - b)
                        if d < SNAP * 1.5 and (not best or d < best) then best, bx, by = d, nx, ny end
                    end
                end
            end
        end
    end
    if best then
        f:ClearAllPoints()
        f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", bx / k, by / k)
        t.point = { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", bx / k, by / k }
    end
end

local DEFAULT_Y = { buff = 150, dauer = 205, debuff = -150, cd = -205 }
local function defaultPoint(t)
    local n, i = 0, 0
    for _, x in ipairs(db.list) do
        if x.kind == t.kind then n = n + 1; if x == t then i = n end end
    end
    return { "CENTER", "UIParent", "CENTER", (i - (n + 1) / 2) * (SIZE + 6), DEFAULT_Y[t.kind] or 0 }
end

local popup
local function makeFrame(t)
    local f = CreateFrame("Button", "MondhainTracker_" .. t.id:gsub("[^%w_]", ""), UIParent)
    f:SetFrameStrata("MEDIUM")
    ns.SkinButton(f, SIZE)
    -- Ben 28.11.: anklicken = für diesen Kampf wegklicken (wie früher die Medaille)
    f:EnableMouse(false)
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f:SetScript("OnClick", function() mod:Dismiss(t) end)
    f:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(t.name or t.id, 1, 0.82, 0.25)
        GameTooltip:AddLine("Klick: bis Kampfende ausblenden", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", GameTooltip_Hide)
    if f.cooldown.SetHideCountdownNumbers then f.cooldown:SetHideCountdownNumbers(true) end
    f.glow = f:CreateTexture(nil, "BACKGROUND", nil, -5)
    f.glow:SetTexture(MEDIA .. "punkt")
    f.glow:SetBlendMode("ADD")
    f.glow:SetPoint("CENTER")
    f.glow:SetSize(SIZE * 2.2, SIZE * 2.2)
    f.glow:Hide()
    f.time = f:CreateFontString(nil, "OVERLAY")
    f.time:SetFont(FONT, 14, "OUTLINE")
    f.time:SetPoint("CENTER", 0, 0)
    f.label = f:CreateFontString(nil, "OVERLAY")
    f.label:SetFont(FONT, 10, "OUTLINE")
    f.label:SetPoint("TOP", f, "BOTTOM", 0, -2)
    f.label:SetTextColor(1, 0.82, 0.25)
    if not t.point then t.point = defaultPoint(t) end
    local p = t.point
    f:SetPoint(p[1], UIParent, p[3], p[4], p[5])
    ns.MakeMovable(f, t, t.name or t.id, function() snap(f, t) end)
    f.mhRightClick = function() mod:OpenPopup(t, f) end
    f.mhRightClickText = "Dieses Element bearbeiten …"
    f.tracker = t
    f:Hide()
    frames[t.id] = f
    return f
end

local function blocked(t)
    if UnitIsDeadOrGhost("player") then return true end
    if t.kind == "buff" then
        if db.hideResting ~= false and IsResting and IsResting() then return true end
        if UnitOnTaxi and UnitOnTaxi("player") then return true end
        if UnitInVehicle and UnitInVehicle("player") then return true end
    end
    return false
end

local function fmt(s)
    if s >= 60 then return ("%d:%02d"):format(math.floor(s / 60), math.floor(s % 60)) end
    if s >= 10 then return ("%d"):format(math.floor(s)) end
    return ("%.1f"):format(s)
end

local spoken = {}
local dismissed = {}   -- [id] = Zustand beim Wegklicken; weg bis Kampfende oder bis sich etwas ändert
function mod:Dismiss(t)
    local st = state[t.id] or {}
    dismissed[t.id] = { present = st.present, tk = st.tk }
    spoken[t.id] = true
    if frames[t.id] then frames[t.id]:Hide() end
end
local function draw()
    local now = GetTime()
    local editing = ns.db.locked == false
    local allTest = now < testUntil
    local inCombat = InCombatLockdown() or UnitAffectingCombat("player")
    for _, t in ipairs(db.list) do
        local f = frames[t.id]
        if t.on and not f then f = makeFrame(t) end
        if f then
            local st = state[t.id] or {}
            local test = allTest or (mod.testOne and mod.testOne[t.id] and now < mod.testOne[t.id])
            local show, missing, left, dur = false, false, nil, st.dur
            if not t.on then
                show = false
            elseif editing or test then
                show, missing = true, (t.kind == "buff")
                if test and t.kind ~= "buff" then left, dur = 7.3, 10 end
                if test and not editing then
                    -- Probe: so, als wäre es gerade ausgelöst – mit Leuchten
                    if t.kind == "debuff" then missing = true end
                    if t.kind == "cd" then left = nil; st.readyAt = now end
                    if t.kind == "dauer" then left = 2.5 end
                end
            elseif t.combatOnly and not inCombat then
                show = false
            elseif blocked(t) then
                show = false
            elseif t.kind == "buff" then
                if st.present == false then
                    show, missing = true, true
                elseif st.present and st.expires and st.expires > 0 then
                    left = st.expires - now
                    if t.showActive or (not inCombat and (db.warnBefore or 30) > 0 and left <= (db.warnBefore or 30)) then
                        show = true
                    end
                elseif st.present and t.showActive then
                    show = true
                end
            elseif t.kind == "debuff" then
                local hostile = UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target")
                if hostile then
                    show = true
                    if st.present then left = st.expires and (st.expires - now) else missing = true end
                end
            elseif t.kind == "dauer" then
                if st.present and (not st.expires or st.expires == 0 or st.expires > now) then
                    show = true
                    if st.expires and st.expires > now then left = st.expires - now end
                end
            elseif t.kind == "cd" then
                show = true
                if not st.present and st.expires then left = st.expires - now else missing = false end
            end

            -- weggeklickt: bleibt weg, bis der Kampf endet oder sich der Zustand ändert
            local dm = dismissed[t.id]
            if dm and (dm.present ~= st.present or dm.tk ~= st.tk) then dismissed[t.id] = nil; dm = nil end
            if dm and not test and not editing then show = false end

            -- Ansage beim Übergang
            if t.on and not test and not editing then
                local ev
                if t.kind == "buff" then ev = (st.present == false) and not blocked(t)
                elseif t.kind == "dauer" then
                    -- Ben 28.11.: Ansage beim Auftauchen und/oder beim Ablaufen (beides wählbar)
                    local startEv = st.present and not st.wasOn
                    local endEv = (not st.present) and st.wasOn
                    ev = (startEv and t.soundStart) or (endEv and t.soundEnd ~= false and t.soundEnd ~= nil)
                    if (startEv or endEv) then spoken[t.id] = nil end
                elseif t.kind == "cd" then ev = st.present and st.wasCd
                elseif t.kind == "debuff" then
                    ev = not st.present and st.wasOn and st.tk == st.lastTk and not UnitIsDead("target")
                end
                if t.combatOnly and not inCombat then ev = false end
                if ev and not spoken[t.id] then
                    spoken[t.id] = true
                    if t.sound then mod:Speak(t) end
                elseif not ev then
                    spoken[t.id] = nil
                end
                st.wasOn = st.present
                st.wasCd = not st.present
                st.lastTk = st.tk
            end

            if show then
                local p = t.point
                if f.icon:GetTexture() ~= t.icon then f.icon:SetTexture(t.icon) end
                local grey = (t.kind == "debuff" and missing) or (t.kind == "cd" and left and left > 0)
                f.icon:SetDesaturated(grey and true or false)
                if left and left > 0 then
                    f.time:SetText(fmt(left))
                    f.time:SetTextColor(left <= 3 and 1 or 1, left <= 3 and 0.4 or 0.95, left <= 3 and 0.3 or 0.85)
                    if dur and dur > 0 and not isSecret(dur) then
                        f.cooldown:SetCooldown(now + left - dur, dur)
                    end
                else
                    f.time:SetText("")
                    f.cooldown:Clear()
                end
                f.label:SetText((editing or (t.kind == "buff" and missing)) and (t.name or "") or "")
                -- Leuchten/Blinken
                local pulse = t.glow and not editing and (
                    (t.kind == "buff" and missing) or
                    (t.kind == "debuff" and missing and inCombat) or
                    (t.kind == "dauer" and left and left <= 3) or
                    (t.kind == "cd" and st.present and st.readyAt and now - st.readyAt < 3))
                if pulse then
                    local w = 0.5 + 0.5 * math.cos(now * math.pi * 2 / 0.9)
                    f.glow:Show()
                    f.glow:SetAlpha(0.3 + 0.7 * w)
                    f.icon:SetAlpha(0.6 + 0.4 * w)
                    if t.kind == "debuff" then f.glow:SetVertexColor(1, 0.35, 0.25)
                    elseif t.kind == "cd" then f.glow:SetVertexColor(1, 0.85, 0.4)
                    else f.glow:SetVertexColor(0.55, 1, 0.45) end
                else
                    f.glow:Hide()
                    f.icon:SetAlpha(grey and 0.7 or 1)
                end
                f:EnableMouse(not editing)
                if not f:IsShown() then f:Show() end
            elseif f:IsShown() then
                f:Hide()
            end
            if t.kind == "cd" then
                if st.present and not st.wasReady then st.readyAt = now end
                st.wasReady = st.present
            end
        end
    end
end

---------------------------------------------------------------------------
-- Rechtsklick im Bearbeitungsmodus: Einstellungen für genau dieses Symbol
---------------------------------------------------------------------------
local function popupCheck(parent, y, label, key)
    local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    c:SetSize(24, 24)
    c:SetPoint("TOPLEFT", 12, y)
    c.text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    c.text:SetPoint("LEFT", c, "RIGHT", 4, 0)
    c.text:SetText(label)
    c:SetScript("OnClick", function(self)
        if parent.t then parent.t[key] = self:GetChecked() and true or false end
    end)
    c.key = key
    return c
end

function mod:OpenPopup(t, f)
    if not popup then
        popup = CreateFrame("Frame", "MondhainTrackerPopup", UIParent, "BackdropTemplate")
        popup:SetSize(240, 236)
        popup:SetFrameStrata("FULLSCREEN_DIALOG")
        popup:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        popup:SetBackdropColor(0.04, 0.05, 0.05, 0.96)
        popup:SetBackdropBorderColor(0.20, 0.34, 0.50, 0.9)
        popup:EnableMouse(true)
        popup.title = popup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        popup.title:SetPoint("TOPLEFT", 12, -10)
        popup.title:SetPoint("TOPRIGHT", -12, -10)
        popup.title:SetJustifyH("LEFT")
        popup.checks = {
            popupCheck(popup, -32, "Ansage (Ton/Stimme)", "sound"),
            popupCheck(popup, -58, "Leuchten & Blinken", "glow"),
            popupCheck(popup, -84, "Nur im Kampf zeigen", "combatOnly"),
            popupCheck(popup, -110, "Auch zeigen, wenn aktiv", "showActive"),
        }
        local function btn(label, x, y, w, fn)
            local b = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
            b:SetSize(w, 22)
            b:SetPoint("TOPLEFT", x, y)
            b:SetText(label)
            b:SetScript("OnClick", fn)
            return b
        end
        popup.sizeText = popup:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        popup.sizeText:SetPoint("TOPLEFT", 14, -146)
        local function scale(d)
            local tt = popup.t
            local s = math.max(0.4, math.min(2.5, (tt.scale or 1) + d))
            tt.scale = s
            if popup.f then popup.f:SetScale(s) end
            popup.sizeText:SetText(("Größe: %d %%"):format(math.floor(s * 100 + 0.5)))
        end
        btn("-", 150, -142, 30, function() scale(-0.1) end)
        btn("+", 186, -142, 30, function() scale(0.1) end)
        btn("Anhören", 12, -172, 104, function() mod:Speak(popup.t, true) end)
        popup.del = btn("Entfernen", 124, -172, 104, function()
            mod:Remove(popup.t)
            popup:Hide()
        end)
        btn("Fertig", 12, -202, 216, function() popup:Hide() end)
    end
    popup.t, popup.f = t, f
    popup.title:SetText((t.name or t.id) .. "  |cff8fa8c4" .. (KIND_LABEL[t.kind] or "") .. "|r")
    for _, c in ipairs(popup.checks) do
        c:SetChecked(t[c.key] and true or false)
        local show = c.key ~= "showActive" or t.kind == "buff"
        c:SetShown(show); c.text:SetShown(show)
    end
    popup.sizeText:SetText(("Größe: %d %%"):format(math.floor((t.scale or 1) * 100 + 0.5)))
    popup.del:SetText(t.custom and "Entfernen" or "Ausschalten")
    popup:ClearAllPoints()
    popup:SetPoint("LEFT", f, "RIGHT", 12, 0)
    popup:SetClampedToScreen(true)
    popup:Show()
end

---------------------------------------------------------------------------
-- Schnittstelle für die Optionen
---------------------------------------------------------------------------
function mod:List() return db and db.list or {} end

-- text = Zaubername, Gegenstandsname oder Gegenstands-Link
function mod:Add(text, kind)
    if not db or type(text) ~= "string" then return end
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return end
    local t = { custom = true, kind = kind, soundStart = (kind == "dauer"), soundEnd = false, text = text, on = true, sound = true, glow = true,
                combatOnly = (kind == "debuff"), showActive = false, dur = 10 }
    if kind == "cd" then
        local sid = spellByName(text)
        if not sid then
            local iid = itemOf(text)
            if iid then t.item = iid end
        end
    end
    local base = (t.item and ("item" .. t.item)) or text:lower():gsub("[^%w]", "")
    if base == "" then base = "eigen" end
    local id, n = "c_" .. base, 1
    local taken = {}
    for _, x in ipairs(db.list) do taken[x.id] = true end
    while taken[id] do n = n + 1; id = "c_" .. base .. n end
    t.id = id
    db.list[#db.list + 1] = t
    rebuildNames()
    ns.Print(("Wächter: „%s“ (%s) angelegt – im Bearbeitungsmodus verschieben."):format(t.name or text, KIND_LABEL[kind] or kind))
    return t
end

function mod:Remove(t)
    if not t then return end
    if not t.custom then
        -- Voreinstellung: aus der Liste nehmen, über „Standard wiederherstellen“ zurück
        t.on, t.removed = false, true
        if frames[t.id] then frames[t.id]:Hide() end
        return
    end
    for i, x in ipairs(db.list) do
        if x == t then table.remove(db.list, i) break end
    end
    if frames[t.id] then frames[t.id]:Hide(); frames[t.id] = nil end
    state[t.id] = nil
    rebuildNames()
end

function mod:RestoreDefaults()
    for _, t in ipairs(db.list) do
        if t.removed then t.removed, t.on = nil, true end
    end
end

function mod:SetScale(t, s)
    t.scale = math.max(0.4, math.min(2.5, s))
    if frames[t.id] then frames[t.id]:SetScale(t.scale) end
end

function mod:Test() testUntil = GetTime() + 8 end

-- ein einzelnes Symbol 6 s lang zeigen und seine Ansage spielen
function mod:TestOne(t)
    if not t then return end
    if not t.on then t.on = true end
    mod.testOne = mod.testOne or {}
    mod.testOne[t.id] = GetTime() + 6
    return self:Speak(t, true)
end

function mod:Refresh() if db then rebuildNames() end end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
function mod:OnEnable()
    ns.db.tracker = ns.db.tracker or {}
    db = ns.db.tracker
    if db.enabled == nil then db.enabled = not (ns.db.watch and ns.db.watch.enabled == false) end
    if db.voice == nil and ns.db.watch then db.voice = ns.db.watch.voice end
    if db.voiceName == nil and ns.db.watch then db.voiceName = ns.db.watch.voiceName end
    if db.hideResting == nil and ns.db.watch then db.hideResting = ns.db.watch.hideResting end
    if not db.enabled then return end
    ensureList()
    rebuildNames()

    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("SPELLS_CHANGED")
    ev:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
    ev:RegisterEvent("UPDATE_MACROS")
    -- Kampflog: seit dem Forever-Patch 14.12.2026 gesperrt (ADDON_ACTION_FORBIDDEN
    -- bei jedem Laden) → nicht mehr anmelden, Erkennung läuft über UNIT_AURA.
    pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", "player", "target")
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")
    ev:SetScript("OnEvent", ns.Timed("Tracker OnEvent Z.1153", function(_, e, a, b, c)
        if e == "COMBAT_LOG_EVENT_UNFILTERED" then pcall(onCLEU)
        elseif e == "UNIT_AURA" then
            if a == "player" or a == "target" then auraDirty[a] = true end
            if a == "player" then pcall(onUnitAura, a, b) end
        elseif e == "PLAYER_TARGET_CHANGED" then auraDirty.target = true
        elseif e == "UNIT_SPELLCAST_SENT" then onSent(a, b, c)
        elseif e == "UNIT_SPELLCAST_SUCCEEDED" then onSucceeded(a, b, c)
        elseif e == "PLAYER_REGEN_ENABLED" then
            wipe(dismissed)
            wipe(timers); cacheSlots()
        elseif e == "SPELLS_CHANGED" or e == "PLAYER_ENTERING_WORLD" then
            rebuildNames()
            if not InCombatLockdown() then cacheSlots() end
            hookIntent()
        elseif e == "ACTIONBAR_SLOT_CHANGED" or e == "UPDATE_MACROS" then
            if not InCombatLockdown() then cacheSlots() end
        end
    end))
    ns.On("LOCK_CHANGED", function(locked)
        if locked and popup then popup:Hide() end
        pcall(draw)
    end)

    local acc, acc2 = 0, 0
    local ticker = CreateFrame("Frame")
    ticker:SetScript("OnUpdate", ns.Timed("Tracker OnUpdate Z.1176", function(_, el)
        acc, acc2 = acc + el, acc2 + el
        if acc >= 0.5 then acc = 0; pcall(update) end   -- Ben 14.12.: Leistung (war 0,25 / 0,05 s)
        if acc2 >= 0.2 then   -- Ben 14.12.: Müll (war 0,1 s)
            acc2 = 0
            local ok, err = pcall(draw)
            if not ok and not mod.errShown then mod.errShown = true; ns.Print("Wächter: " .. tostring(err)) end
        end
    end))
end
