-- Mondhain – Gruppenfenster
-- Zwei Varianten:
--   Gruppe (bis 5):   größere Rahmen untereinander, links über dem Spieler
--   Schlachtzug:      kompaktes Raster, eine Spalte je Untergruppe
--
-- Klickzauber direkt auf den Rahmen: Linksklick = anvisieren, Rechtsklick =
-- Verjüngung (vorbelegt), weitere Maustasten mit Shift/Strg/Alt frei belegbar.
-- Mouseover-Heilen über die Leisten kommt zusätzlich aus den Aktionstasten.
--
-- Anzeige: Name · Leben · Mana (bei Mana-Nutzern) · eigene HoTs oben rechts ·
-- Rahmen leuchtet bei entfernbaren Schwächungen · außer Reichweite blasser.

local _, ns = ...
local mod = ns.NewModule("GroupFrames")
ns.GroupFrames = mod

local WHITE = "Interface\\Buttons\\WHITE8x8"
local FONT = STANDARD_TEXT_FONT
local db
local headers = {}
local buttons = {}

-- Zeilen im Klickzauber-Editor: Schlüssel = Blizzard-Attributpräfix + Maustaste
mod.CLICK_ROWS = {
    { key = "2",       label = "Rechtsklick" },
    { key = "3",       label = "Mittelklick" },
    { key = "shift-1", label = "Shift + Linksklick" },
    { key = "shift-2", label = "Shift + Rechtsklick" },
    { key = "ctrl-1",  label = "Strg + Linksklick" },
    { key = "ctrl-2",  label = "Strg + Rechtsklick" },
    { key = "alt-1",   label = "Alt + Linksklick" },
    { key = "alt-2",   label = "Alt + Rechtsklick" },
    { key = "4",       label = "Maustaste 4" },
    { key = "5",       label = "Maustaste 5" },
}

local function isSecret(v) return ns.isSecret(v) end
local function dim(r, g, b)
    local k = ((ns.db.unitFrames.look and ns.db.unitFrames.look.colorPct) or 55) / 100
    return r * k, g * k, b * k
end

---------------------------------------------------------------------------
-- Anzeige eines Rahmens
---------------------------------------------------------------------------
local function classColor(u)
    local _, class = UnitClass(u)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return dim(c.r, c.g, c.b) end
    return dim(0.25, 0.72, 0.30)
end

local function setBar(bar, cur, max)
    pcall(bar.SetMinMaxValues, bar, 0, max or 1)
    pcall(bar.SetValue, bar, cur or 0)
end

local function updateHealth(b)
    local u = b.unit
    setBar(b.health, UnitHealth(u), UnitHealthMax(u))
    ns.UpdateHealPrediction(b.health, u)
    if not UnitIsConnected(u) then
        b.status:SetText("off")
    elseif UnitIsDeadOrGhost(u) then
        b.status:SetText("tot")
    elseif b.big then
        local s = ns.FormatNumber and ns.FormatNumber(UnitHealth(u))
        if not pcall(b.status.SetText, b.status, s or UnitHealth(u)) then b.status:SetText("") end
    else
        b.status:SetText("")
    end
end

local function updatePower(b)
    local u = b.unit
    local ptype = UnitPowerType(u)
    if ptype == 0 then
        b.power:Show()
        setBar(b.power, UnitPower(u, 0), UnitPowerMax(u, 0))
    else
        b.power:Hide()
    end
end

-- Farben wie Blizzards Schwächungsfarben (Retail/Forever)
local DISPEL_COLORS = {
    Magic = { 0.20, 0.60, 1.00 }, Curse = { 0.60, 0.00, 1.00 },
    Disease = { 0.60, 0.40, 0.00 }, Poison = { 0.00, 0.60, 0.00 },
}
local DISPEL_ENUM = { Magic = 1, Curse = 2, Disease = 3, Poison = 4 }
local DISPEL_ATLAS = {
    Magic = "RaidFrame-Icon-DebuffMagic", Curse = "RaidFrame-Icon-DebuffCurse",
    Disease = "RaidFrame-Icon-DebuffDisease", Poison = "RaidFrame-Icon-DebuffPoison",
}

-- Was kann ich bannen? (bekannte Zauber; Ben 25.11. 16:16: nur bannbare)
local CAN = {}
local DISPEL_SPELLS = {
    { 2782, { "Curse", "Poison" } },  -- Verderbnis entfernen (Druide; Forever: Fluch + Gift)
    { 2893, { "Poison" } },           -- Vergiftung aufheben (Druide)
    { 8946, { "Poison" } },           -- Vergiftung heilen (Druide)
    { 475, { "Curse" } },             -- Geringen Fluch aufheben (Magier)
    { 527, { "Magic" } },             -- Magiebannung (Priester)
    { 528, { "Disease" } }, { 552, { "Disease" } },
    { 1152, { "Poison", "Disease" } },               -- Läutern (Paladin)
    { 4987, { "Magic", "Poison", "Disease" } },      -- Reinigung des Glaubens (Paladin)
    { 526, { "Poison" } }, { 2870, { "Disease" } },  -- Schamane
    { 51886, { "Curse" } },                          -- Geist reinigen (Schamane, falls vorhanden)
    { 88423, { "Magic", "Curse", "Poison" } },       -- Natürliche Heilung (falls vorhanden)
    { 213644, { "Poison", "Disease" } },             -- Toxine reinigen (Paladin, neuere Fassung)
    { 213634, { "Disease" } },                       -- Krankheit läutern (Priester)
    { 77130, { "Magic", "Curse" } },                 -- Geist läutern (Schamane, Heilung)
    { 115450, { "Magic", "Poison", "Disease" } },    -- Entgiftung (Mönch)
    { 365585, { "Poison" } },                        -- Tilgen (Rufer)
}
local function learnDispels()
    wipe(CAN)
    for _, e in ipairs(DISPEL_SPELLS) do
        local known = (IsPlayerSpell and IsPlayerSpell(e[1])) or (IsSpellKnown and IsSpellKnown(e[1]))
        if known then for _, t in ipairs(e[2]) do CAN[t] = true end end
    end
end
-- fürs Spielerfenster (auch wenn das Gruppenfenster aus ist)
local canLearned
function ns.DispelCan()
    if not canLearned then canLearned = true; learnDispels() end
    return CAN
end
ns.RegisterEvent("SPELLS_CHANGED", function() if canLearned then learnDispels() end end)

-- Farbe im Kampf, wenn der Typ geheim ist: Blizzards Farbkurve (falls vorhanden)
local dispelCurve
local function curveColor(u, inst)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDispelTypeColor and C_CurveUtil and C_CurveUtil.CreateColorCurve) then return end
    if not dispelCurve then
        local ok, c = pcall(C_CurveUtil.CreateColorCurve)
        if not ok or not c then return end
        pcall(c.SetType, c, Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step)
        for name, idx in pairs(DISPEL_ENUM) do
            local col = DISPEL_COLORS[name]
            pcall(c.AddPoint, c, idx, CreateColor(col[1], col[2], col[3], 1))
        end
        dispelCurve = c
    end
    local ok, color = pcall(C_UnitAuras.GetAuraDispelTypeColor, u, inst, dispelCurve)
    if ok and color then return color end
end

-- Ben 28.11. 07:37: im Kampf kamen die Auren erst danach. Forever lässt die
-- Aurenliste im Kampf nicht mehr der Reihe nach abfragen – die Änderungen
-- stehen aber im Ereignis selbst (wie bei ElvUI/Blizzards Rahmen). Deshalb ein
-- Zwischenspeicher je Einheit, der aus den Ereignissen nachgeführt wird.
local auraCache = {}
local function filteredOut(u, id, filter)
    if not (C_UnitAuras and C_UnitAuras.IsAuraFilteredOutByInstanceID) then return nil end
    local ok, v = pcall(C_UnitAuras.IsAuraFilteredOutByInstanceID, u, id, filter)
    if not ok or isSecret(v) then return nil end
    return v
end
local function fullScan(u)
    local t, n = {}, 0
    for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
        ns.ForEachAura(u, filter, function(data)
            local id = data.auraInstanceID
            if id and not isSecret(id) then t[id] = data; n = n + 1 end
        end)
    end
    return t, n
end
function mod.AuraEvent(u, info)
    if not u then return end
    local c = auraCache[u]
    if not info or info.isFullUpdate or not c then
        local t, n = fullScan(u)
        -- im Kampf liefert die Abfrage evtl. nichts: dann den Stand behalten
        if n > 0 or not InCombatLockdown() or not c then auraCache[u] = t end
        return
    end
    for _, data in ipairs(info.addedAuras or {}) do
        local id = data.auraInstanceID
        if id and not isSecret(id) then c[id] = data end
    end
    for _, id in ipairs(info.updatedAuraInstanceIDs or {}) do
        local ok, data = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, u, id)
        if ok and data then c[id] = data end
    end
    for _, id in ipairs(info.removedAuraInstanceIDs or {}) do c[id] = nil end
end
function mod.ClearAuraCache() wipe(auraCache) end

-- eigene HoTs aus dem Zwischenspeicher
local function ownHots(u)
    local list = {}
    for id, data in pairs(auraCache[u] or {}) do
        local out = filteredOut(u, id, "HELPFUL|PLAYER")
        if out == nil then
            -- ohne Filter-Abfrage: nur lesbare Felder nutzen
            local h, src = data.isHelpful, data.sourceUnit
            if not isSecret(h) and not isSecret(src) then out = not (h and (src == "player" or src == "pet")) end
        end
        if out == false then list[#list + 1] = data end
    end
    table.sort(list, function(a, b) return (a.auraInstanceID or 0) < (b.auraInstanceID or 0) end)
    return list
end

local function setHotTimer(ic, u, data)
    if not pcall(function()
        if data.duration and data.duration > 0 then
            ic.cd:SetCooldown(data.expirationTime - data.duration, data.duration)
        else
            ic.cd:Clear()
        end
    end) then
        -- geheime Zeiten: Blizzards Dauer-Objekt stellt die Uhr trotzdem
        if not pcall(function()
            ic.cd:SetCooldownFromDurationObject(C_UnitAuras.GetAuraDuration(u, data.auraInstanceID))
        end) then ic.cd:Clear() end
    end
end

-- Bannbare Schwächung auf einer Einheit suchen (auch fürs Spielerfenster, wenn man
-- allein ist): gibt Aura, Typ (lesbar) und Farbe (im Kampf über Blizzards Kurve)
-- Auren, die keine echten Schwächungen sind, obwohl Forever sie so meldet
-- (Ben 01.12.: „Verbesserter Ruhebonus“ vom Lagerfeuer leuchtete blau)
local IGNORE = (ns.GroupAuras and ns.GroupAuras.IGNORE) or { [1229451] = true, [446720] = true }
local function ignored(data)
    local id = data.spellId
    return id and not isSecret(id) and IGNORE[id] or false
end
mod.IgnoredAura = ignored

function ns.FindDispellable(u)
    local found, kind, color
    -- Ben 01.12.: Gift wurde beim Druiden nicht angezeigt. Jetzt alle Schwächungen
    -- durchgehen und je Aura fragen: lesbarer Typ, den ich bannen kann – oder (im
    -- Kampf, Typ geheim) Blizzards Filter „von mir bannbar“
    local function canDispel(data)
        if ignored(data) then return false end
        local id = data.auraInstanceID
        local dn = data.dispelName
        if not isSecret(dn) then
            if dn and DISPEL_COLORS[dn] and (next(CAN) == nil or CAN[dn]) then return true, dn end
            if dn ~= nil then return false end
        end
        if id and not isSecret(id) then
            for _, f in ipairs({ "HARMFUL|RAID_PLAYER_DISPELLABLE", "HARMFUL|RAID" }) do
                if filteredOut(u, id, f) == false then return true end
            end
        end
        return false
    end
    -- 1) Blizzards Filter „von mir bannbar“ – die Auswahl trifft das Spiel, das klappt
    --    auch im Kampf, wenn Typ und Werte geheim sind (Ben 01.12.: im Kampf kam nichts)
    for _, f in ipairs({ "HARMFUL|RAID" }) do
        ns.ForEachAura(u, f, function(data)
            if ignored(data) then return end
            local dn = data.dispelName
            if isSecret(dn) then
                found, color = data, curveColor(u, data.auraInstanceID)
                return true
            elseif dn and DISPEL_COLORS[dn] and (next(CAN) == nil or CAN[dn]) then
                found, kind = data, dn
                return true
            end
        end)
        if found then break end
    end
    -- 2) alle Schwächungen mit lesbarem Typ gegen meine Bannzauber
    if not found then
        ns.ForEachAura(u, "HARMFUL", function(data)
            local ok, yes, dn = pcall(canDispel, data)
            if ok and yes then
                found, kind = data, dn
                if not dn then color = curveColor(u, data.auraInstanceID) end
                return true
            end
        end)
    end
    if not found and auraCache[u] then
        for _, data in pairs(auraCache[u]) do
            local ok, yes, dn = pcall(canDispel, data)
            if ok and yes then
                found, kind = data, dn
                if not dn then color = curveColor(u, data.auraInstanceID) end
                break
            end
        end
    end
    return found, kind, color
end

-- Kästchen nach der ElvUI-Forever-Liste (GroupAuras.WATCH): feste Plätze, Farbe,
-- Restzeit-Uhr; eigene HoTs nur von dir, Gruppen-Stärkungen von allen
local watchByID, watchArr
local function watchList()
    if watchByID then return watchByID, watchArr end
    watchByID = {}
    local _, class = UnitClass("player")
    local list = ns.GroupAuras and ns.GroupAuras.WATCH[class or ""] or {}
    if ns.GroupAuras and ns.GroupAuras.ResolveNames then ns.GroupAuras.ResolveNames(list) end
    watchArr = list
    for i, d in ipairs(list) do
        d.key = i
        watchByID[d.id] = d
        for _, x in ipairs(d.inc or {}) do watchByID[x] = d end
    end
    return watchByID, list
end
local function indicator(b, d)
    b.ind = b.ind or {}
    local f = b.ind[d.key]
    if f then return f end
    local size = b.big and 9 or 8
    f = CreateFrame("Frame", nil, b.health)
    f:SetSize(size, size)
    f:SetPoint(d.point, b.health, d.point, 0, 0)
    f:SetFrameLevel(b.health:GetFrameLevel() + 6)
    local edge = f:CreateTexture(nil, "BACKGROUND")
    edge:SetPoint("TOPLEFT", -1, 1); edge:SetPoint("BOTTOMRIGHT", 1, -1)
    edge:SetColorTexture(0, 0, 0, 1)
    f.tex = f:CreateTexture(nil, "ARTWORK")
    f.tex:SetAllPoints()
    f.tex:SetColorTexture(d.color[1], d.color[2], d.color[3], 1)
    f.cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
    f.cd:SetAllPoints(f.tex)
    f.cd:SetDrawEdge(false)
    f.cd:SetReverse(true)
    if f.cd.SetHideCountdownNumbers then f.cd:SetHideCountdownNumbers(true) end
    f:Hide()
    b.ind[d.key] = f
    return f
end
function mod.Indicators(b, u)
    local byID, _ = watchList()
    if not next(byID) then return end
    local seen = {}
    local function take(data, own)
        local id = data.spellId
        if id == nil or isSecret(id) then return end
        local d = byID[id]
        if not d or d.missing or seen[d.key] then return end
        if not d.any and not own then return end
        seen[d.key] = true
        local f = indicator(b, d)
        pcall(setHotTimer, f, u, data)
        f:Show()
    end
    ns.ForEachAura(u, "HELPFUL|PLAYER", function(data) take(data, true) end)
    ns.ForEachAura(u, "HELPFUL", function(data) take(data, false) end)
    -- im Kampf (Zauber-ID geheim): das Spiel nach dem Namen fragen
    local byName = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
    if byName and InCombatLockdown() then
        local _, list = watchList()
        for _, d in ipairs(list or {}) do
            if not seen[d.key] and not d.missing then
                local nm = d.name
                if not nm and C_Spell and C_Spell.GetSpellName then
                    local ok, v = pcall(C_Spell.GetSpellName, d.id)
                    if ok and v and not isSecret(v) then nm = v; d.name = v end
                end
                if nm then
                    local ok, data = pcall(byName, u, nm, d.any and "HELPFUL" or "HELPFUL|PLAYER")
                    if ok and data then
                        seen[d.key] = true
                        local f = indicator(b, d)
                        pcall(setHotTimer, f, u, data)
                        f:Show()
                    end
                end
            end
        end
    end
    for k, f in pairs(b.ind or {}) do
        if not seen[k] and type(k) == "number" then f:Hide() end
    end
end

-- „Fehlt“-Kästchen (Mal der Wildnis): nur wenn du den Zauber kannst und das Ziel
-- lebt/online ist. Außerhalb des Kampfes über die Zauber-ID, im Kampf über den
-- Namen; ist im Kampf nichts sicher lesbar, bleibt der letzte Stand stehen.
local function spellName(d)
    if d.name then return d.name end
    if C_Spell and C_Spell.GetSpellName then
        local ok, v = pcall(C_Spell.GetSpellName, d.id)
        if ok and v and not isSecret(v) then d.name = v end
    end
    return d.name
end
local function familyNames(d)
    if d.famNames and #d.famNames > 0 then return d.famNames end
    local out, seen = {}, {}
    local function add(id)
        if not C_Spell or not C_Spell.GetSpellName then return end
        local ok, v = pcall(C_Spell.GetSpellName, id)
        if ok and v and not isSecret(v) and not seen[v] then seen[v] = true; out[#out + 1] = v end
    end
    add(d.id)
    for _, x in ipairs(d.inc or {}) do add(x) end
    d.famNames = out
    if #out == 0 then local nm = spellName(d); if nm then return { nm } end end
    return out
end
local function safeBool(fn, u)
    local ok, v = pcall(fn, u)
    if not ok or isSecret(v) then return nil end
    return v
end
-- /mh fehlt: warum gilt ein Buff beim Ziel als fehlend? (Ben 14.12.)
function ns.MissingDiag()
    local u = UnitExists("target") and "target" or "player"
    local _, list = watchList()
    local _, itype = IsInInstance()
    for _, d in ipairs(list or {}) do
        if d.missing then
            local ids = { [d.id] = true }
            for _, x in ipairs(d.inc or {}) do ids[x] = true end
            local names = {}
            for _, nm in ipairs(familyNames(d)) do names[nm] = true end
            local byId, byNm, secret, count, other = false, false, 0, 0, {}
            ns.ForEachAura(u, "HELPFUL", function(data)
                count = count + 1
                local id, nm = data.spellId, data.name
                if id == nil or isSecret(id) then secret = secret + 1 end
                if id ~= nil and not isSecret(id) and ids[id] then byId = true end
                if nm ~= nil and not isSecret(nm) and names[nm] then byNm = true
                    if not (id ~= nil and not isSecret(id) and ids[id]) then other[#other + 1] = tostring(id) end
                end
            end)
            local q = false
            local byName = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
            for nm in pairs(names) do
                local ok, data = byName and pcall(byName, u, nm, "HELPFUL")
                if ok and data then q = true end
            end
            local keys = {}
            for nm in pairs(names) do keys[#keys + 1] = nm end
            ns.Print(("Fehlt-Prüfung %s auf %s: Zauber gelernt %s · sichtbar %s · Gebiet %s · Buffs %d (geheim %d) · per ID %s · per Name %s%s · Abfrage %s"):format(
                table.concat(keys, "/"), UnitName(u) or u, tostring(IsPlayerSpell and IsPlayerSpell(d.id)),
                tostring(safeBool(UnitIsVisible, u)), tostring(itype), count, secret, tostring(byId), tostring(byNm),
                #other > 0 and (" (fremde ID " .. table.concat(other, ",") .. ")") or "", tostring(q)))
        end
    end
end

local restrictedAt
function mod.Missing(b, u)
    local _, list = watchList()
    if b.missUnit ~= u then b.miss, b.missUnit = {}, u end
    -- Ben 05.12.: beim Boss-Pull ist die Liste gesperrt (vor InCombatLockdown) – dann
    -- und 3 s danach nur „ist da“ übernehmen, nie „fehlt“ neu melden
    local now = GetTime()
    if ns.Restricted() then restrictedAt = now end
    local careful = restrictedAt and now - restrictedAt < 3
    for _, d in ipairs(list or {}) do
        if d.missing then
            local key = "m" .. d.key
            local known = IsPlayerSpell and IsPlayerSpell(d.id)
            local alive = u and UnitExists(u) and safeBool(UnitIsConnected, u) ~= false
                and not safeBool(UnitIsDeadOrGhost, u)
            local has = b.miss[key]
            -- Ben 14.12.: weit weg (z. B. im Schlachtfeld) liefert das Spiel keine Auren –
            -- dann nicht „fehlt“ melden, letzter Stand bleibt
            local far = u and UnitIsVisible and safeBool(UnitIsVisible, u) == false
            -- Schlachtfeld/Arena: fremde Buffs sind dort meist gesperrt → keine „fehlt“-Warnung
            local _, itype = IsInInstance()
            if itype == "pvp" or itype == "arena" then known = false end
            if not known or not alive then
                has = true
            elseif far then
                -- nichts tun
            elseif not careful then
                local ids = { [d.id] = true }
                for _, x in ipairs(d.inc or {}) do ids[x] = true end
                -- Ben 14.12.: auch nach Namen – fremde Druiden wirken teils andere IDs/Ränge
                local names = {}
                for _, nm in ipairs(familyNames(d)) do names[nm] = true end
                local found, unknown, count = false, false, 0
                ns.ForEachAura(u, "HELPFUL", function(data)
                    count = count + 1
                    local id, nm = data.spellId, data.name
                    if id ~= nil and not isSecret(id) and ids[id] then found = true
                    elseif nm ~= nil and not isSecret(nm) and names[nm] then found = true
                    elseif id == nil or isSecret(id) then unknown = true end
                end)
                if not found then
                    local byName = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
                    if byName then
                        for nm in pairs(names) do
                            local ok, data = pcall(byName, u, nm, "HELPFUL")
                            if ok and data then found = true break end
                        end
                    end
                end
                if found then has = true
                elseif not unknown then has = false end    -- unbekannt: letzter Stand bleibt
            else
                -- im Kampf: nach Namen fragen – Einzel- und Gruppenversion (Gabe der Wildnis)
                local byName = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
                if byName then
                    for _, nm in ipairs(familyNames(d)) do
                        local ok, data = pcall(byName, u, nm, "HELPFUL")
                        if ok and data then has = true break end
                    end
                end
            end
            if has == nil then has = true end              -- nie gesehen und nicht lesbar: nicht warnen
            b.miss[key] = has
            local f = b.ind and b.ind[key]
            if not has then
                if not f then
                    local dd = { key = key, point = d.point, color = d.color }
                    f = indicator(b, dd)
                    f.cd:Hide()
                    -- Ben 02.12.: fehlende Stärkung als ihr Symbol, rot gerahmt und rot getönt
                    local icon = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(d.id)
                        or (GetSpellTexture and GetSpellTexture(d.id))
                    local sz = b.big and 16 or 14
                    f:SetSize(sz, sz)
                    f:ClearAllPoints()
                    f:SetPoint(d.point, b.health, d.point, 1, -1)
                    if icon then
                        f.tex:SetTexture(icon)
                        f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                        f.tex:SetVertexColor(1, 0.45, 0.45)
                    else
                        f.tex:SetColorTexture(0.9, 0.1, 0.1, 1)
                    end
                    local edge = f:CreateTexture(nil, "BACKGROUND", nil, 1)
                    edge:SetPoint("TOPLEFT", -1, 1); edge:SetPoint("BOTTOMRIGHT", 1, -1)
                    edge:SetColorTexture(0.95, 0.1, 0.1, 1)
                end
                f:Show()
            elseif f then
                f:Hide()
            end
        end
    end
end

local function updateAuras(b)
    local u = b.unit
    -- AuraContainer (falls vorhanden) übernimmt HoTs, Schwächungen und Bannbares
    if b.acWatch then for i = 1, 3 do b.hots[i]:Hide() end end
    if b.acDebuff and b.debuffs then for i = 1, 3 do b.debuffs[i]:Hide() end end
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
    -- HoTs/Stärkungen als ElvUI-Kästchen (Ben 01.12.) – auch ohne AuraContainer
    for i = 1, 3 do b.hots[i]:Hide() end
    if not b.acWatch then pcall(mod.Indicators, b, u) end
    pcall(mod.Missing, b, u)

    -- Alle Schwächungen (Symbole unten rechts). Werte im Kampf geheim → direkt an
    -- die Bildteile geben (Textur, Dauer-Objekt, Stapel-Text), nichts vergleichen
    if b.debuffs and not b.acDebuff then
        local k = 0
        local seen = {}
        local function show(data)
            if k >= 3 then return true end
            if ignored(data) then return end
            local id = data.auraInstanceID
            if id and not isSecret(id) then
                if seen[id] then return end
                seen[id] = true
            end
            k = k + 1
            local d = b.debuffs[k]
            pcall(d.tex.SetTexture, d.tex, data.icon)
            pcall(setHotTimer, d, u, data)
            local txt = ""
            if id and C_UnitAuras.GetAuraApplicationDisplayCount then
                local ok, v = pcall(C_UnitAuras.GetAuraApplicationDisplayCount, u, id, 2, 99)
                if ok and v then txt = v end
            end
            pcall(d.count.SetText, d.count, txt)
            d:Show()
        end
        ns.ForEachAura(u, "HARMFUL", show)
        if k == 0 and auraCache[u] then
            for id, data in pairs(auraCache[u]) do
                local harm = data.isHarmful
                if isSecret(harm) then harm = filteredOut(u, id, "HARMFUL") == false end
                if harm and show(data) then break end
            end
        end
        for i = k + 1, 3 do b.debuffs[i]:Hide() end
    end

    -- Bannbare Schwächung (nur, was DU entfernen kannst) wie bei Blizzard:
    -- farbiger Rand, Farbschleier von unten über das Leben, Typ-Zeichen + Symbol
    local found, kind, color
    if not b.acHigh then found, kind, color = ns.FindDispellable(u) end
    if found then
        local r, g, bl = 1, 0.5, 0
        if kind then
            r, g, bl = unpack(DISPEL_COLORS[kind])
        elseif color then
            r, g, bl = color:GetRGB()
        end
        pcall(b.glow.SetBackdropBorderColor, b.glow, r, g, bl, 1)
        pcall(b.dispelTint.SetVertexColor, b.dispelTint, r, g, bl, 1)
        pcall(b.dispelIconBorder.SetColorTexture, b.dispelIconBorder, r, g, bl, 1)
        pcall(b.dispelIcon.SetTexture, b.dispelIcon, found.icon)
        local atlas = kind and DISPEL_ATLAS[kind]
        if atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
            b.dispelType:SetAtlas(atlas)
            b.dispelType:Show()
        else
            b.dispelType:Hide()
        end
        b.glow:Show(); b.dispelTint:Show(); b.dispelBox:Show()
    else
        b.glow:Hide(); b.dispelTint:Hide(); b.dispelBox:Hide()
    end
end

local function updateRaidIcon(b)
    if not b.raidIcon then return end
    local i = b.unit and GetRaidTargetIndex and GetRaidTargetIndex(b.unit)
    if i and not isSecret(i) and i > 0 and SetRaidTargetIconTexture then
        SetRaidTargetIconTexture(b.raidIcon, i)
        b.raidIcon:Show()
    else
        b.raidIcon:Hide()
    end
end
mod.UpdateRaidIcon = updateRaidIcon

local function updateAll(b)
    local u = b:GetAttribute("unit")
    if b.unit ~= u then mod.ownedStale = true end
    b.unit = u
    if ns.GroupAuras and b.mhAC then pcall(ns.GroupAuras.SetUnit, b, u) end
    if not u or not UnitExists(u) then return end
    pcall(updateRaidIcon, b)
    local name = UnitName(u)
    if not pcall(b.name.SetText, b.name, name) then b.name:SetText("") end
    b.health:SetStatusBarColor(classColor(u))
    updateHealth(b)
    updatePower(b)
    updateAuras(b)
end

-- Einheiten-Wechsel gesammelt einmal pro Bild (Ben 14.12.)
local attrPending = {}
local attrDriver = CreateFrame("Frame")
attrDriver:Hide()
attrDriver:SetScript("OnUpdate", ns.Timed("GroupFrames Einheiten-Wechsel", function(self)
    self:Hide()
    for b in pairs(attrPending) do
        attrPending[b] = nil
        pcall(updateAll, b)
    end
end))

---------------------------------------------------------------------------
-- Aussehen eines Rahmens (wird beim Anlegen durch den Kopf aufgerufen)
---------------------------------------------------------------------------
local function style(b, big, fake)
    if b.mondhainStyled then return end
    b.mondhainStyled = true
    -- Alle Maustasten annehmen (geht nur außerhalb des Kampfes, sonst nach dem Kampf)
    if not fake then
        if not InCombatLockdown() then b:RegisterForClicks("AnyUp") else b.needsClicks = true end
    end
    b.big = big
    -- Inhalt in eigenem Rahmen: Transparenz (Reichweite) ist dort auch im Kampf erlaubt
    local c = CreateFrame("Frame", nil, b, "BackdropTemplate")
    c:SetAllPoints()
    c:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    c:SetBackdropColor(0.04, 0.05, 0.05, 0.85)
    c:SetBackdropBorderColor(unpack(ns.colors.border))
    b.content = c

    b.health = CreateFrame("StatusBar", nil, c)
    b.health:SetStatusBarTexture(WHITE)
    b.health:SetPoint("TOPLEFT", 1, -1)
    b.health:SetPoint("BOTTOMRIGHT", -1, big and 6 or 4)
    local bg = b.health:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.7)

    b.power = CreateFrame("StatusBar", nil, c)
    b.power:SetStatusBarTexture(WHITE)
    b.power:SetPoint("TOPLEFT", b.health, "BOTTOMLEFT", 0, -1)
    b.power:SetPoint("BOTTOMRIGHT", -1, 1)
    b.power:SetStatusBarColor(dim(0.2, 0.45, 1))

    b.name = b.health:CreateFontString(nil, "OVERLAY")
    b.name:SetFont(FONT, big and 10 or 9, "OUTLINE")
    b.name:SetPoint("LEFT", 4, big and 0 or 2)
    b.name:SetPoint("RIGHT", -4, 0)
    b.name:SetJustifyH(big and "LEFT" or "CENTER")
    b.name:SetWordWrap(false)

    b.status = b.health:CreateFontString(nil, "OVERLAY")
    b.status:SetFont(FONT, big and 9 or 8, "OUTLINE")
    if big then
        b.status:SetPoint("RIGHT", -4, 0)
        b.name:SetPoint("RIGHT", b.status, "LEFT", -4, 0)
    else
        b.status:SetPoint("BOTTOM", 0, 1)
    end
    ns.AttachHealPrediction(b.health)

    -- Ben 29.11.: Schlachtzugssymbol oben mittig
    b.raidIcon = c:CreateTexture(nil, "OVERLAY", nil, 7)
    b.raidIcon:SetSize(big and 18 or 14, big and 18 or 14)
    b.raidIcon:SetPoint("CENTER", c, "TOP", 0, -1)
    b.raidIcon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    b.raidIcon:Hide()

    -- Eigene HoTs
    b.hots = {}
    local hs = big and 14 or 11
    for i = 1, 3 do
        local h = CreateFrame("Frame", nil, c)
        h:SetSize(hs, hs)
        h:SetPoint("TOPRIGHT", -1 - (i - 1) * (hs + 1), -1)
        h:SetFrameLevel(c:GetFrameLevel() + 3)
        h.tex = h:CreateTexture(nil, "ARTWORK")
        h.tex:SetAllPoints()
        h.tex:SetTexCoord(0.1, 0.9, 0.1, 0.9)
        h.cd = CreateFrame("Cooldown", nil, h, "CooldownFrameTemplate")
        h.cd:SetAllPoints()
        h.cd:SetDrawEdge(false)
        h.cd:SetHideCountdownNumbers(true)
        h.cd:SetReverse(true)
        h:Hide()
        b.hots[i] = h
    end

    -- Bannbare Schwächung: farbiger Rand, Farbschleier, Symbol (wie Retail/Forever)
    b.glow = CreateFrame("Frame", nil, c, "BackdropTemplate")
    b.glow:SetPoint("TOPLEFT", -2, 2)
    b.glow:SetPoint("BOTTOMRIGHT", 2, -2)
    b.glow:SetBackdrop({ edgeFile = WHITE, edgeSize = 2 })
    b.glow:SetFrameLevel(c:GetFrameLevel() + 4)
    b.glow:Hide()
    b.dispelTint = b.health:CreateTexture(nil, "ARTWORK", nil, 7)
    b.dispelTint:SetAllPoints(b.health)
    b.dispelTint:SetTexture(WHITE)
    b.dispelTint:SetBlendMode("ADD")
    if b.dispelTint.SetGradient and CreateColor then        -- unten kräftig, oben aus
        pcall(b.dispelTint.SetGradient, b.dispelTint, "VERTICAL", CreateColor(1, 1, 1, 0.55), CreateColor(1, 1, 1, 0))
    else
        b.dispelTint:SetAlpha(0.35)
    end
    b.dispelTint:Hide()
    local ds = big and 18 or 14
    b.dispelBox = CreateFrame("Frame", nil, c)
    b.dispelBox:SetSize(ds, ds)
    b.dispelBox:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 2, big and 7 or 5)
    b.dispelBox:SetFrameLevel(c:GetFrameLevel() + 5)
    b.dispelIconBorder = b.dispelBox:CreateTexture(nil, "BACKGROUND")
    b.dispelIconBorder:SetAllPoints()
    b.dispelIcon = b.dispelBox:CreateTexture(nil, "ARTWORK")
    b.dispelIcon:SetPoint("TOPLEFT", 1, -1)
    b.dispelIcon:SetPoint("BOTTOMRIGHT", -1, 1)
    b.dispelIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.dispelType = b.dispelBox:CreateTexture(nil, "OVERLAY")
    b.dispelType:SetSize(ds * 0.7, ds * 0.7)
    b.dispelType:SetPoint("CENTER", b.dispelBox, "TOPRIGHT", 0, 0)
    b.dispelType:Hide()
    b.dispelBox:Hide()

    -- Ben 01.12.: ALLE Schwächungen sichtbar (Gift, Krankheit … auch wenn du sie nicht
    -- bannen kannst – wie HealBot): bis zu 3 Symbole unten rechts, mit Uhr und Stapeln
    b.debuffs = {}
    for i = 1, 3 do
        local d = CreateFrame("Frame", nil, c, "BackdropTemplate")
        d:SetSize(ds, ds)
        d:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -2 - (i - 1) * (ds + 1), big and 7 or 5)
        d:SetFrameLevel(c:GetFrameLevel() + 5)
        d:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 })
        d:SetBackdropBorderColor(0.8, 0, 0, 1)
        d.tex = d:CreateTexture(nil, "ARTWORK")
        d.tex:SetPoint("TOPLEFT", 1, -1)
        d.tex:SetPoint("BOTTOMRIGHT", -1, 1)
        d.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        d.cd = CreateFrame("Cooldown", nil, d, "CooldownFrameTemplate")
        d.cd:SetAllPoints(d.tex)
        d.cd:SetDrawEdge(false)
        d.cd:SetReverse(true)
        if d.cd.SetHideCountdownNumbers then d.cd:SetHideCountdownNumbers(true) end
        d.count = d:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        d.count:SetPoint("BOTTOMRIGHT", 2, -2)
        d:Hide()
        b.debuffs[i] = d
    end
    -- Ben 01.12.: wenn Forever den AuraContainer hat, macht der das (wie ElvUI)
    if ns.GroupAuras and not fake then pcall(ns.GroupAuras.Build, b, c, big, CAN) end

    -- Maus drüber: Tooltip wie bei Blizzard
    b:HookScript("OnEnter", ns.Timed("GroupFrames Hook OnEnter Z.781", function(self)
        if self.unit then
            GameTooltip_SetDefaultAnchor(GameTooltip, self)
            pcall(GameTooltip.SetUnit, GameTooltip, self.unit)
        end
    end))
    b:HookScript("OnLeave", GameTooltip_Hide)
    if fake then return end
    ns.NoSelfCast(b)
    b:HookScript("OnAttributeChanged", ns.Timed("GroupFrames Hook OnAttributeChanged Z.790", function(self, attr, value)
        -- Ben 14.12.: im Schlachtfeld setzt der Kopf die Einheit ständig neu (2000× in
        -- 10 s, 93 KB Müll/s). Nur bei echter Änderung, und gesammelt im nächsten Bild.
        -- (Spielerwechsel bei gleicher Einheit erledigt GROUP_ROSTER_UPDATE.)
        if attr ~= "unit" or value == self.unit then return end
        attrPending[self] = true
        attrDriver:Show()
    end))
    b:HookScript("OnShow", updateAll)
    buttons[#buttons + 1] = b
end

---------------------------------------------------------------------------
-- Klickzauber: Attribute als sichere Anweisung (gilt auch für Rahmen,
-- die mitten im Kampf neu entstehen)
---------------------------------------------------------------------------
local function clickSnippet()
    local lines = { [[self:SetAttribute("*type1", "target")]] }
    for key, spell in pairs(db.clicks) do
        if type(spell) == "string" and spell ~= "" then
            local prefix, btn = key:match("^(.-)(%d)$")
            prefix = prefix or ""
            lines[#lines + 1] = ("self:SetAttribute(%q, \"spell\")"):format(prefix .. "type" .. btn)
            lines[#lines + 1] = ("self:SetAttribute(%q, %q)"):format(prefix .. "spell" .. btn, spell)
        end
    end
    return table.concat(lines, "\n")
end

local function makeHeader(name, cfg, big, setup)
    local h = CreateFrame("Frame", name, UIParent, "SecureGroupHeaderTemplate")
    h:SetAttribute("template", "SecureUnitButtonTemplate")
    h:SetAttribute("initialConfigFunction", ([[
        self:SetWidth(%d)
        self:SetHeight(%d)
        %s
        self:GetParent():CallMethod("StyleButton", self:GetName())
    ]]):format(cfg.w, cfg.h, clickSnippet()))
    h.initFor = function(c)
        return ([[
        self:SetWidth(%d)
        self:SetHeight(%d)
        %s
        self:GetParent():CallMethod("StyleButton", self:GetName())
    ]]):format(c.w, c.h, clickSnippet())
    end
    h.StyleButton = function(_, btnName)
        local b = _G[btnName]
        if b then style(b, big) end
    end
    setup(h)
    h:ClearAllPoints()
    h:SetPoint(cfg.point[1], UIParent, cfg.point[3], cfg.point[4], cfg.point[5])
    -- Griff zum Verschieben (der Kopf selbst ist geschützt und ändert seine Größe)
    local grip = CreateFrame("Frame", nil, UIParent)
    grip:SetPoint(cfg.point[1], UIParent, cfg.point[3], cfg.point[4], cfg.point[5])
    grip:SetSize(big and cfg.w or (cfg.w + 3) * 8, big and (cfg.h + 4) * 5 or (cfg.h + 3) * 5)
    h:ClearAllPoints()
    h:SetPoint(cfg.point[1], grip, cfg.point[1])
    headers[#headers + 1] = h
    h.grip, h.cfg, h.big = grip, cfg, big
    return h, grip
end

---------------------------------------------------------------------------
-- Testmodus: ausgedachte Mitglieder anzeigen, um Größe und Platz einzurichten
---------------------------------------------------------------------------
local TEST_NAMES = { "Holle", "Mondfeder", "Eichenruf", "Sternklinge", "Wurzelherz", "Nachtschwinge",
    "Silberblatt", "Dornenwacht", "Elunes Licht", "Moosbart", "Rindenfaust", "Lichtung" }
local TEST_CLASSES = { "DRUID", "WARRIOR", "PRIEST", "MAGE", "ROGUE", "HUNTER", "PALADIN", "WARLOCK", "SHAMAN" }
local HOT_ICON = "Interface\\Icons\\Spell_Nature_Rejuvenation"
local testFrames = { party = {}, raid = {} }
local testOn = { party = false, raid = false }

local function testButton(kind, i, parent, cfg, big)
    local list = testFrames[kind]
    if list[i] then return list[i] end
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(cfg.w, cfg.h)
    style(b, big, true)
    -- ausgedachte Werte, immer gleich (damit man vergleichen kann)
    local class = TEST_CLASSES[(i - 1) % #TEST_CLASSES + 1]
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then b.health:SetStatusBarColor(dim(c.r, c.g, c.b)) end
    local pct = ({ 100, 82, 45, 63, 18, 100, 91, 37 })[(i - 1) % 8 + 1]
    b.health:SetMinMaxValues(0, 100)
    b.health:SetValue(pct)
    b.name:SetText(TEST_NAMES[(i - 1) % #TEST_NAMES + 1])
    if big then b.status:SetText(ns.FormatNumber and ns.FormatNumber(pct * 31) or (pct * 31)) end
    b.power:SetMinMaxValues(0, 100)
    b.power:SetValue(60)
    b.power:SetShown(class == "DRUID" or class == "PRIEST" or class == "MAGE" or class == "PALADIN")
    if i % 3 == 1 then -- eigener HoT
        b.hots[1].tex:SetTexture(HOT_ICON)
        b.hots[1]:Show()
    end
    if i == 3 then -- bannbarer Fluch (Vorschau)
        b.glow:SetBackdropBorderColor(0.6, 0, 1, 1)
        b.dispelTint:SetVertexColor(0.6, 0, 1, 1)
        b.dispelIconBorder:SetColorTexture(0.6, 0, 1, 1)
        b.dispelIcon:SetTexture(136139)
        b.glow:Show(); b.dispelTint:Show(); b.dispelBox:Show()
    end
    if i == 5 then b.status:SetText("tot"); b.health:SetValue(0) end
    if i == 4 then b.content:SetAlpha(0.45) end -- außer Reichweite
    list[i] = b
    return b
end

function mod:SetTest(kind, on)
    local h = (kind == "party") and headers[1] or headers[2]
    if not h then return end
    testOn[kind] = on
    local cfg, big, grip = h.cfg, h.big, h.grip
    local n = (kind == "party") and 5 or 40
    for i = 1, n do
        local b = testButton(kind, i, grip, cfg, big)
        b:ClearAllPoints()
        if kind == "party" then
            b:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", 0, (i - 1) * (cfg.h + 4))
        else
            local col = math.floor((i - 1) / 5)
            local row = (i - 1) % 5
            b:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -col * (cfg.w + 3), row * (cfg.h + 3))
        end
        b:SetShown(on)
    end
    if on then
        ns.Print(kind == "party" and "Test: Gruppe an (5 ausgedachte Mitglieder)." or "Test: Schlachtzug an (40 ausgedachte Mitglieder).")
    end
end

function mod:IsTest(kind) return testOn[kind] end

---------------------------------------------------------------------------
-- Blizzards Gruppen-/Schlachtzugsrahmen wegstecken
---------------------------------------------------------------------------
local hider
local function hideBlizzard()
    if InCombatLockdown() then return end
    hider = hider or CreateFrame("Frame")
    hider:Hide()
    for _, n in ipairs({ "CompactPartyFrame", "PartyFrame", "CompactRaidFrameContainer", "CompactRaidFrameManager" }) do
        local f = _G[n]
        if f and f.SetParent and f:GetParent() ~= hider then
            f:SetParent(hider)
            if not f.mondhainHooked then
                f.mondhainHooked = true
                hooksecurefunc(f, "SetParent", ns.Timed("GroupFrames Hook f, SetParent Z.933", function(self, parent)
                    if parent ~= hider and not self.mondhainBusy and not InCombatLockdown() then
                        self.mondhainBusy = true
                        self:SetParent(hider)
                        self.mondhainBusy = false
                    end
                end))
            end
        end
    end
end

---------------------------------------------------------------------------
-- Sichtbarkeit (Gruppe / Schlachtzug / allein)
---------------------------------------------------------------------------
function mod:UpdateVisibility()
    if InCombatLockdown() or not headers[1] then return end
    local party, raid = headers[1], headers[2]
    RegisterStateDriver(party, "visibility",
        "[group:raid] hide; [group:party] show; " .. (db.showSolo and "show" or "hide"))
    RegisterStateDriver(raid, "visibility", "[group:raid] show; hide")
end

function mod:SetShowSolo(on)
    if InCombatLockdown() then return false end
    db.showSolo = on
    if headers[1] then headers[1]:SetAttribute("showSolo", on) end
    self:UpdateVisibility()
    return true
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
function mod:OnEnable()
    db = ns.db.groupFrames
    if not db.enabled then return end
    learnDispels()
    ns.RegisterEvent("SPELLS_CHANGED", function()
        learnDispels()
        -- Ben 16.12.: Wildwuchs-ID kommt erst, wenn das Zauberbuch geladen ist
        if ns.GroupAuras and ns.GroupAuras.RefreshWatch and ns.GroupAuras.RefreshWatch() then
            watchByID = nil
        end
        for _, b in ipairs(buttons) do if b:IsVisible() then pcall(updateAuras, b) end end
    end)

    -- Rechtsklick = Verjüngung vorbelegen (einmalig)
    if not db.clicksInit then
        local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(774)
            or (GetSpellInfo and GetSpellInfo(774)) or "Verjüngung"
        db.clicks["2"] = name
        db.clicksInit = true
    end

    local party, pgrip = makeHeader("MondhainParty", db.party, true, function(h)
        h:SetAttribute("showParty", true)
        h:SetAttribute("showPlayer", true)
        h:SetAttribute("showSolo", db.showSolo)
        h:SetAttribute("point", "BOTTOM") -- wächst nach oben
        h:SetAttribute("yOffset", 4)
    end)
    local raid, rgrip = makeHeader("MondhainRaid", db.raid, false, function(h)
        h:SetAttribute("showRaid", true)
        h:SetAttribute("groupBy", "GROUP")
        h:SetAttribute("groupingOrder", "1,2,3,4,5,6,7,8")
        h:SetAttribute("maxColumns", 8)
        h:SetAttribute("unitsPerColumn", 5)
        h:SetAttribute("point", "BOTTOM")
        h:SetAttribute("yOffset", 3)
        h:SetAttribute("columnSpacing", 3)
        h:SetAttribute("columnAnchorPoint", "RIGHT") -- Spalten wachsen nach links
    end)
    -- Ben 02.12.: im Kampf eingeladene Mitspieler tauchten nicht auf – im Kampf darf
    -- der Kopf keine fertigen Knöpfe mehr bauen. Wie ElvUI/oUF: alle Knöpfe schon
    -- vorher anlegen (startingIndex-Kniff), dann muss er im Kampf nur noch zuordnen.
    local function precreate(h, n)
        if InCombatLockdown() then return end
        h:Show()
        h:SetAttribute("startingIndex", -n + 1)
        h:SetAttribute("startingIndex", 1)
    end
    precreate(party, 5)
    precreate(raid, 40)
    self:UpdateVisibility()
    party:Show(); raid:Show()

    -- Ben 28.11.: Mausrad-Größe galt nur für den Griff – der sichere Kopf hängt
    -- nicht an ihm und blieb gleich groß. Jetzt wächst er mit (außerhalb des Kampfs).
    local function follow(head, grip)
        local function apply()
            local sc = grip:GetScale() or 1
            if InCombatLockdown() then ns.AfterCombat(apply) return end
            head:SetScale(sc)
        end
        hooksecurefunc(grip, "SetScale", ns.Timed("GroupFrames Hook apply", apply))
        apply()
    end
    follow(party, pgrip)
    follow(raid, rgrip)

    -- Ben 28.11.: Breite (und Höhe) im Bearbeitungsmodus an den gelben Rändern ziehen
    local function sizer(head, grip, cfg, big, kind)
        local function applySize()
            if InCombatLockdown() then ns.AfterCombat(applySize) return end
            for i = 1, 40 do
                local c = head:GetAttribute("child" .. i)
                if c then c:SetSize(cfg.w, cfg.h) end
            end
            head:SetAttribute("initialConfigFunction", head.initFor(cfg))
            head:SetAttribute("_mhsize", (head:GetAttribute("_mhsize") or 0) + 1)   -- neu anordnen
            if testOn[kind] then mod:SetTest(kind, true) end
            for _, b in pairs(testFrames[kind]) do b:SetSize(cfg.w, cfg.h) end
        end
        return {
            minW = big and 80 or 8 * 33, minH = big and 5 * 26 or 5 * 18,
            set = function(w, hgt)
                if big then
                    cfg.w = math.max(80, math.min(420, w))
                    cfg.h = math.max(22, math.min(90, math.floor(hgt / 5 - 4)))
                    grip:SetSize(cfg.w, (cfg.h + 4) * 5)
                else
                    cfg.w = math.max(30, math.min(220, math.floor(w / 8 - 3)))
                    cfg.h = math.max(15, math.min(70, math.floor(hgt / 5 - 3)))
                    grip:SetSize((cfg.w + 3) * 8, (cfg.h + 3) * 5)
                end
                applySize()
            end,
        }
    end
    mod.sizers = { party = sizer(party, pgrip, db.party, true, "party"), raid = sizer(raid, rgrip, db.raid, false, "raid") }
    ns.MakeMovable(pgrip, db.party, "Gruppe", nil, nil, mod.sizers.party)
    ns.MakeMovable(rgrip, db.raid, "Schlachtzug", nil, nil, mod.sizers.raid)

    if db.hideBlizzard then
        hideBlizzard()
        C_Timer.After(1, hideBlizzard)
    end

    -- Ereignisse: passende Rahmen zur Einheit suchen
    local ev = CreateFrame("Frame")
    local handlers = {
        UNIT_HEALTH = updateHealth, UNIT_MAXHEALTH = updateHealth, UNIT_CONNECTION = updateHealth,
        UNIT_HEAL_PREDICTION = updateHealth, UNIT_ABSORB_AMOUNT_CHANGED = updateHealth,
        UNIT_HEAL_ABSORB_AMOUNT_CHANGED = updateHealth,
        UNIT_POWER_UPDATE = updatePower, UNIT_MAXPOWER = updatePower, UNIT_DISPLAYPOWER = updatePower,
        UNIT_AURA = updateAuras, UNIT_NAME_UPDATE = updateAll,
    }
    -- Ben 14.12. („fühlt sich schwer an“): wie ElvUI/oUF meldet sich jede Einheit
    -- einzeln beim Spiel an (RegisterUnitEvent). Ereignisse von Namensplaketten und
    -- Einheiten ohne Rahmen erreichen Lua gar nicht mehr.
    local listeners = {}
    -- Ben 14.12.: Leistung. Im Schlachtfeld kamen Ereignisse aller 40 Spieler und
    -- Namensplaketten; jedes lief über alle Rahmen, Auren sofort neu → Ruckeln.
    -- Jetzt: nur Einheiten mit eigenem Rahmen, Auren gesammelt alle 0,2 s.
    local owned, auraDirty = {}, {}
    local onEvent   -- unten
    local function rebuildOwned()
        wipe(owned)
        for _, b in ipairs(buttons) do
            if b.unit then
                local l = owned[b.unit]
                if not l then l = {}; owned[b.unit] = l end
                l[#l + 1] = b
            end
        end
        for u in pairs(owned) do
            local L = listeners[u]
            if not L then
                L = CreateFrame("Frame")
                L:SetScript("OnEvent", function(_, e, unit, info) onEvent(nil, e, unit or u, info) end)
                listeners[u] = L
            end
            if not L.on then
                for e in pairs(handlers) do pcall(L.RegisterUnitEvent, L, e, u) end
                L.on = true
            end
        end
        for u, L in pairs(listeners) do
            if L.on and not owned[u] then L:UnregisterAllEvents(); L.on = nil end
        end
    end
    mod.RebuildOwned = rebuildOwned
    onEvent = ns.Timed("GroupFrames OnEvent Z.1094", function(_, e, u, info)
        local l = owned[u]
        if not l then return end
        if e == "UNIT_AURA" then
            pcall(mod.AuraEvent, u, info)
            for _, b in ipairs(l) do auraDirty[b] = true end
            return
        end
        local h = handlers[e]
        for _, b in ipairs(l) do
            if b.unit == u and b:IsVisible() then h(b) end
        end
    end)
    rebuildOwned()
    -- Ben 29.11.: Buffs kamen gefühlt zu spät – regelmäßig nachsehen
    -- (Einheiten-Zuordnung frisch halten, falls sich party1/party2 verschoben haben).
    -- Im Schlachtzug reihum nur ein paar Rahmen pro Durchgang.
    local acc, accA, rr = 0, 0, 0
    ev:SetScript("OnUpdate", ns.Timed("GroupFrames OnUpdate Z.1111", function(_, el)
        acc, accA = acc + el, accA + el
        if mod.ownedStale then mod.ownedStale = nil; rebuildOwned() end
        if accA >= 0.2 then
            accA = 0
            for b in pairs(auraDirty) do
                auraDirty[b] = nil
                if b:IsVisible() then pcall(updateAuras, b) end
            end
        end
        if acc < 0.4 then return end
        acc = 0
        local n, changed = #buttons, false
        local step = n <= 8 and n or 4
        for _ = 1, step do
            rr = rr % math.max(n, 1) + 1
            local b = buttons[rr]
            if b and b:IsVisible() then
                local u = b:GetAttribute("unit")
                if u ~= b.unit then changed = true; pcall(updateAll, b)
                elseif n <= 8 then pcall(updateAuras, b) end
            end
        end
        if changed then rebuildOwned() end
    end))
    ns.RegisterEvent("RAID_TARGET_UPDATE", function()
        for _, b in ipairs(buttons) do if b:IsVisible() then pcall(updateRaidIcon, b) end end
    end)
    ns.RegisterEvent("GROUP_ROSTER_UPDATE", function()
        mod.ClearAuraCache()
        if mod.RebuildOwned then mod.RebuildOwned() end
        for _, b in ipairs(buttons) do if b:IsVisible() then updateAll(b) end end
    end)
    -- Testmodus beim Kampfbeginn ausschalten
    ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
        if testOn.party then mod:SetTest("party", false) end
        if testOn.raid then mod:SetTest("raid", false) end
    end)
    ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
        mod:UpdateVisibility()
        if ns.GroupAuras and ns.GroupAuras.watchDirty and ns.GroupAuras.RefreshWatch() then
            watchByID = nil
        end
        for _, b in ipairs(buttons) do
            if b.needsClicks then b:RegisterForClicks("AnyUp"); b.needsClicks = nil end
            if b:IsVisible() then pcall(updateAuras, b) end -- „Fehlt“-Kästchen nachziehen
        end
    end)

    -- Reichweite: alle 0,5 s blasser, wer zu weit weg ist (Ben 14.12.: war 0,3 s)
    C_Timer.NewTicker(0.5, ns.Timed("GroupFrames Ticker Z.1157", function()
        for _, b in ipairs(buttons) do
            if b:IsVisible() and b.unit then
                -- Ben 28.11.: UnitInRange liefert in Forever oft nichts → Messung
                -- über die Reichweiten-Zauber wie beim Zielfenster
                local R = ns.Range
                local out
                if R and R.IsOut and R:On() then
                    local ok, v = pcall(R.IsOut, R, b.unit)
                    if ok then out = v end
                else
                    local ok, inRange, checked = pcall(UnitInRange, b.unit)
                    if ok and not isSecret(inRange) and not isSecret(checked) and checked then out = not inRange end
                end
                if out ~= nil then
                    b.content:SetAlpha(out and ((R and R.Fade and R:Fade()) or 0.45) or 1)
                end
            end
        end
    end))
end
