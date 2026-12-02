-- Mondhain – Multibox: Fernsteuerung (Ben 30.11.)
-- Beide Clients reden per Addon-Nachricht miteinander (nur in einer Gruppe).
-- Rollen: der Client mit eingeschaltetem Multibox-Modus ist der Mitläufer (Steve),
-- der andere der Anführer (Ben).
--
-- Mitläufer erledigt selbst (nur vom Anführer):
--   Gruppeneinladung annehmen · geteilte Quests annehmen · Begleitquests bestätigen
--   Wiederbelebung annehmen · Beschwörung annehmen · auf Befehl folgen
--   meldet: folgt ja/nein, freie Taschenplätze, Haltbarkeit, offene Beute, Questliste
-- Anführer sieht:
--   Fenster „Fernsteuerung“ mit diesem Zustand, Knöpfe „Folgen“ und „Quests teilen“,
--   Warnung, wenn der Mitläufer nicht mehr folgt, neue Quests werden automatisch geteilt.
-- Zaubern/Angreifen/Anvisieren geht aus der Ferne nicht (Blizzard: nur per Tastendruck
-- am eigenen Rechner) – dafür bleiben die Tasten 1–3 auf dem Mitläufer.
--
-- /mbx fern   Fenster an/aus

local lastMnt, mntAt
-- Ben 01.12.: EIN Schalter fürs automatische Teilen. Ist How to Quest da, gilt dessen
-- Häkchen „Neue Quests automatisch teilen“ (Standard aus) – sonst /mbx teilen.
function MondhainMultiboxAutoShare(toggle)
    local htq = rawget(_G, "HowToQuestDB")
    if type(htq) == "table" then
        if toggle then htq.autoShare = not htq.autoShare end
        return htq.autoShare == true
    end
    local db = MondhainMultiboxDB or {}
    MondhainMultiboxDB = db
    db.remote = db.remote or {}
    if toggle then db.remote.autoShare = (db.remote.autoShare == false) end
    return db.remote.autoShare ~= false
end   -- Reittier-Zustand des Anführers (gesendet/zuletzt gehört)
local PREFIX = "MHMBX"
local ev = CreateFrame("Frame")
local rdb                                  -- MondhainMultiboxDB.remote
local acceptedFromLeader = {}              -- Quests, die der Anführer geteilt hat (nicht zurückteilen)
local peer = {}                            -- [Name] = { role, follow, bags, dura, loot, quests, seen }
local myRole

local function say(msg) print("|cffff7c0aMultibox|r: " .. msg) end
local function short(name) return name and (Ambiguate and Ambiguate(name, "short") or name:gsub("%-.*", "")) end

-- Ben 01.12.: Anführer ist, wer die Krone hat (Gruppenleiter) – der Haken an der
-- Leiste schaltet nur noch die Tasten 1–4 um. Ohne Gruppe: Anführer.
local function role()
    if IsInGroup and IsInGroup() and UnitIsGroupLeader then
        return UnitIsGroupLeader("player") and "leader" or "follower"
    end
    return "leader"
end

-- Diagnose (Ben 30.11.: Fenster fand den Mitläufer nicht) – /mbx status zeigt sie
local diag = { sent = 0, got = 0, lastResult = "-", lastGot = "-", lastFrom = "-" }
local function send(msg, target)
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then diag.lastResult = "keine Funkfunktion" return end
    local ok, res
    if target then
        ok, res = pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, "WHISPER", target)
    elseif IsInGroup() then
        local ch = (IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and not IsInGroup(LE_PARTY_CATEGORY_HOME)) and "INSTANCE_CHAT"
            or (IsInRaid() and "RAID" or "PARTY")
        ok, res = pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, ch)
    else
        return
    end
    diag.sent = diag.sent + 1
    diag.lastResult = ok and tostring(res) or ("Fehler: " .. tostring(res))
end

-- Namen robust vergleichen (Ben 01.12.: Absender „Mc Schamane“ wurde nicht als
-- party1 erkannt – Leerzeichen/Realm/Großschreibung spielen keine Rolle mehr)
local function norm(n)
    n = tostring(n or ""):gsub("%-.*$", ""):gsub("%s+", ""):lower()
    return n
end
local function unitOf(name)
    local want = norm(name)
    if want == "" then return end
    local units = { "party1", "party2", "party3", "party4" }
    if IsInRaid() then for i = 1, 40 do units[#units + 1] = "raid" .. i end end
    for _, u in ipairs(units) do
        if UnitExists(u) then
            local full = GetUnitName and GetUnitName(u, true) or UnitName(u)
            local n1, n2 = norm(full), norm(UnitName(u))
            if n1 == want or n2 == want or (n2 ~= "" and want:sub(1, #n2) == n2) then return u end
        end
    end
    -- nur ein Mitspieler in der Gruppe: dann ist er es
    if not IsInRaid() and GetNumGroupMembers and GetNumGroupMembers() == 2 and UnitExists("party1") then
        return "party1"
    end
end

-- Wer darf dem Mitläufer etwas „befehlen“: eingetragener Anführer oder ein Client,
-- der sich als Anführer gemeldet hat
local function trusted(name)
    name = short(name)
    if not name or name == "" then return false end
    local db = MondhainMultiboxDB
    if db and db.leader and db.leader ~= "" and short(db.leader) == name then return true end
    local p = peer[name]
    return p and p.role == "leader" or false
end

---------------------------------------------------------------------------
-- Mitläufer: Zustand sammeln und melden
---------------------------------------------------------------------------
local following = false
local lootOpen = nil                       -- nil = unbekannt (Kampflog gesperrt)
local function freeSlots()
    local n = 0
    for bag = 0, 4 do
        local f = C_Container and C_Container.GetContainerNumFreeSlots and C_Container.GetContainerNumFreeSlots(bag)
        n = n + (f or 0)
    end
    return n
end
local function durability()
    local cur, max = 0, 0
    for slot = 1, 18 do
        local c, m = GetInventoryItemDurability(slot)
        if c and m and m > 0 then cur, max = cur + c, max + m end
    end
    return max > 0 and math.floor(cur / max * 100 + 0.5) or 100
end
local function questIDs()
    local t = {}
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.questID and info.questID > 0 then t[#t + 1] = info.questID end
    end
    return t
end

local function questLogFree()
    local max = (C_QuestLog.GetMaxNumQuestsCanAccept and C_QuestLog.GetMaxNumQuestsCanAccept()) or 20
    return math.max(0, max - #questIDs())
end

-- Quest liegt in der aktuellen Zone? (Ben 01.12.: nur die Zone teilen) –
-- Überschrift im Questlog = Zonenname, sonst How to Quest (Questie) nach Ziel-/Abgabeort
local function zoneQuestSet()
    local set = {}
    local zone = GetRealZoneText and GetRealZoneText() or ""
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local header
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and info.isHeader then header = info.title
        elseif info and info.questID and info.questID > 0 then
            local id = info.questID
            if header and header == zone then set[id] = true end
            local QM = rawget(_G, "HowToQuestData")
            if not set[id] and map and QM then
                local ok, spots = pcall(QM.ObjectiveSpots, id, map)
                if ok and spots and #spots > 0 then set[id] = true end
                if not set[id] then
                    local ok2, ti = pcall(QM.TurnInSpots, id)
                    for _, sp in ipairs(ok2 and ti or {}) do if sp.map == map then set[id] = true break end end
                end
            end
        end
    end
    return set
end

local lastStatus, lastQuests, lastSeq = "", "", ""
local function spellIDOf(name)
    if type(name) == "number" then return name end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, name)
        if ok and type(info) == "table" and info.spellID then return info.spellID end
    end
    if GetSpellInfo then local _, _, _, _, _, _, id = GetSpellInfo(name); return id end
end
-- 30.11.: Folge (als Zauber-Nummern) und nächsten Schritt an den Anführer
local function sendSeq(force)
    if not MondhainMultiboxSequence then return end
    local list, pos = MondhainMultiboxSequence()
    local ids = {}
    for _, n in ipairs(list) do ids[#ids + 1] = tostring(spellIDOf(n) or 0) end
    local msg = "SEQ;" .. table.concat(ids, ",") .. ";" .. tostring(pos or 1)
    if force or msg ~= lastSeq then send(msg); lastSeq = msg end
end
local function sendStatus(force)
    if not IsInGroup() then return end
    local st = ("ST;%d;%d;%d;%s"):format(following and 1 or 0, freeSlots(), durability(),
        lootOpen and tostring(lootOpen) or "?")
    if force or st ~= lastStatus then send(st); lastStatus = st end
    local q = "Q;" .. table.concat(questIDs(), ",") .. ";" .. questLogFree()
    if force or q ~= lastQuests then send(q); lastQuests = q end
    sendSeq(force)
end

---------------------------------------------------------------------------
-- Beute-Erinnerung (Mitläufer): eigene/Gruppen-Kills merken, CanLootUnit fragen
---------------------------------------------------------------------------
local corpses = {}                         -- [guid] = Zeitpunkt
local lootWorks = true
local function lootScan()
    if not lootWorks or not CanLootUnit then lootOpen = nil return end
    local now, n = GetTime(), 0
    local secret = rawget(_G, "issecretvalue")
    for guid, t in pairs(corpses) do
        if now - t > 300 then corpses[guid] = nil
        else
            local ok, has = pcall(CanLootUnit, guid)
            if not ok then lootWorks = false; lootOpen = nil return end
            if secret and secret(has) then lootWorks = false; lootOpen = nil return end
            if has then n = n + 1 else corpses[guid] = nil end
        end
    end
    lootOpen = n
end
local lootPopup
local function showLootPopup(n)
    if not lootPopup then
        lootPopup = CreateFrame("Frame", "MondhainLootReminder", UIParent)
        lootPopup:SetSize(300, 24)
        lootPopup:SetPoint("TOP", UIParent, "TOP", 0, -180)
        lootPopup.t = lootPopup:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        lootPopup.t:SetPoint("CENTER")
    end
    if n and n > 0 then
        lootPopup.t:SetText(("Da glitzert noch was für dich (%d)"):format(n))
        lootPopup:Show()
    else
        lootPopup:Hide()
    end
end
-- Ben 01.12.: Kampflog liefert in Forever offenbar nichts → Leichen zusätzlich
-- über sichtbare Einheiten merken (Ziel, Fokus, Maus, Namensplaketten, Ziele der
-- Gruppe): ist eine davon tot und ein Gegner/NSC, kommt ihre GUID in die Liste
local diagLoot = { seen = 0, checked = 0, last = "-" }
local function noteDead(u)
    if not (u and UnitExists(u) and UnitIsDead(u)) or UnitIsPlayer(u) then return end
    local ok, guid = pcall(UnitGUID, u)
    local secret = rawget(_G, "issecretvalue")
    if not ok or type(guid) ~= "string" or (secret and secret(guid)) then return end
    if guid:find("^Creature") or guid:find("^Vehicle") then
        if not corpses[guid] then diagLoot.seen = diagLoot.seen + 1 end
        corpses[guid] = corpses[guid] or GetTime()
    end
end
local function scanUnits()
    for _, u in ipairs({ "target", "focus", "mouseover", "party1target", "party2target", "party3target", "party4target" }) do
        noteDead(u)
    end
    for i = 1, 40 do
        local u = "nameplate" .. i
        if UnitExists(u) then noteDead(u) end
    end
end
MondhainMultiboxLootDiag = function()
    local n = 0 for _ in pairs(corpses) do n = n + 1 end
    return ("Leichen gemerkt: %d (gesamt %d) · Beute offen: %s · Prüfung %s"):format(
        n, diagLoot.seen, tostring(lootOpen), lootWorks and "geht" or "gesperrt")
end

local function onCLEU()
    local ok, _, sub, _, srcGUID, _, _, _, dstGUID = pcall(CombatLogGetCurrentEventInfo)
    if not ok then return end
    if (sub == "PARTY_KILL" or sub == "UNIT_DIED") and type(dstGUID) == "string" and dstGUID:find("^Creature") then
        corpses[dstGUID] = GetTime()
    end
end

---------------------------------------------------------------------------
-- Anführer: Fenster „Fernsteuerung“
---------------------------------------------------------------------------
local panel
local function followerName()
    for name, p in pairs(peer) do
        if p.role == "follower" and GetTime() - (p.seen or 0) < 60 and unitOf(name) then return name, p end
    end
end

local function missingQuests(p, onlyZone, zoneName)
    local have = {}
    for _, id in ipairs(p.quests or {}) do have[id] = true end
    local zs = onlyZone and zoneQuestSet()
    if zoneName then
        zs = {}
        local QZ = rawget(_G, "MondhainQuestsOfZone")
        if QZ then
            for _, id in ipairs(QZ(zoneName)) do zs[id] = true end
        else
            local header
            for i = 1, C_QuestLog.GetNumQuestLogEntries() do
                local info = C_QuestLog.GetInfo(i)
                if info and info.isHeader then header = info.title
                elseif info and info.questID and header == zoneName then zs[info.questID] = true end
            end
        end
    end
    local out = {}
    for _, id in ipairs(questIDs()) do
        if not have[id] and (not zs or zs[id]) and C_QuestLog.IsPushableQuest and C_QuestLog.IsPushableQuest(id) then
            out[#out + 1] = id
        end
    end
    return out
end

-- teilt nacheinander; bricht ab, sobald das Questlog des Mitläufers voll ist
local shareRun = 0
local function share(ids, label)
    -- mit Mondhain: wartet nach jeder Quest, bis der Mitläufer geantwortet hat
    local MS = rawget(_G, "MondhainShareQuests")
    if MS then
        MS(ids, { label = label, check = function(i, _, n)
            local _, p = followerName()
            if p and p.logFree == 0 then
                say("|cffff5555Questlog des Mitläufers ist voll – Teilen abgebrochen|r (" .. (n - i + 1) .. " nicht geteilt).")
                return false
            end
        end })
        return
    end
    local i = 0
    shareRun = shareRun + 1
    local run = shareRun
    local function step()
        if run ~= shareRun then return end
        i = i + 1
        local id = ids[i]
        if not id then return end
        local _, p = followerName()
        if p and p.logFree == 0 then
            say("|cffff5555Questlog des Mitläufers ist voll – Teilen abgebrochen|r (" .. (#ids - i + 1) .. " nicht geteilt).")
            return
        end
        pcall(function()
            C_QuestLog.SetSelectedQuest(id)
            QuestLogPushQuest()
        end)
        C_Timer.After(1.5, step)
    end
    step()
end

local function line(i)
    panel.lines[i] = panel.lines[i] or panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local fs = panel.lines[i]
    fs:SetPoint("TOPLEFT", 10, -28 - (i - 1) * 17)
    fs:SetJustifyH("LEFT")
    fs:SetWidth(230)
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    return fs
end

local function updatePanel()
    if not panel then return end
    local name, p = followerName()
    if role() ~= "leader" or not IsInGroup() or rdb.panel == false
        or (MondhainMultiboxCollapsed and MondhainMultiboxCollapsed()) then panel:Hide() return end
    panel:Show()
    if not name then
        panel.title:SetText("Fernsteuerung")
        line(1):SetText("|cff888888warte auf Mitläufer …|r")
        line(2):SetText("|cff888888(auf seinem Rechner: Multibox-Modus an,|r")
        line(3):SetText("|cff888888 gleiche Mondhain-Version)|r")
        line(4):SetText(""); line(5):SetText("")
        panel.share:SetEnabled(false)
        for _, ic in ipairs(panel.seq) do ic:Hide() end
        return
    end
    panel.title:SetText("Fernsteuerung – " .. name)
    local ok = "|cff33ff33"
    local bad = "|cffff5555"
    line(1):SetText("Folgt: " .. (p.follow and (ok .. "ja|r") or (bad .. "nein|r")))
    line(2):SetText("Taschen frei: " .. ((p.bags or 0) <= 4 and bad or ok) .. (p.bags or "?") .. "|r")
    line(3):SetText("Haltbarkeit: " .. ((p.dura or 100) < 30 and bad or ok) .. (p.dura or "?") .. " %|r")
    -- Ben 01.12.: Text passte nicht in die Breite → kürzer, Log zur Beute-Zeile
    local lf = p.logFree and (p.logFree == 0 and ("  ·  Log " .. bad .. "voll|r") or ("  ·  Log " .. ok .. p.logFree .. "|r frei")) or ""
    line(4):SetText("Beute offen: " .. (p.loot == nil and "|cff888888?|r"
        or ((p.loot > 0 and bad or ok) .. p.loot .. "|r")) .. lf)
    local miss = missingQuests(p, true)
    line(5):SetText("Fehlende Quests hier: " .. (#miss > 0 and (bad .. #miss .. "|r") or (ok .. "0|r")))
    -- Ben 02.12.: welche Quests fehlen und warum – Tooltip über der Zeile
    if not panel.missHover then
        local hv = CreateFrame("Frame", nil, panel)
        hv:SetPoint("TOPLEFT", line(5), "TOPLEFT", -2, 2)
        hv:SetPoint("BOTTOMRIGHT", line(5), "BOTTOMRIGHT", 2, -2)
        hv:EnableMouse(true)
        hv:SetScript("OnEnter", function(self)
            local nm, pp = followerName()
            if not pp then return end
            local list = missingQuests(pp, true)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(nm .. " fehlt hier:", 1, 0.82, 0)
            if #list == 0 then GameTooltip:AddLine("nichts – alles da", 0.5, 1, 0.5) end
            local u = unitOf(nm)
            local hisLvl = u and UnitLevel(u) or nil
            for _, id in ipairs(list) do
                local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id) or ("Quest " .. id)
                local idx = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(id)
                local info = idx and C_QuestLog.GetInfo(idx)
                local qLvl = info and (info.difficultyLevel or info.level)
                local why
                if pp.logFree == 0 then why = "sein Questlog ist voll"
                elseif hisLvl and qLvl and hisLvl > 0 and hisLvl + 5 < qLvl then
                    why = ("Stufe zu niedrig (Quest %d, er %d)"):format(qLvl, hisLvl)
                else
                    why = "noch nicht geteilt – oder Vorquest fehlt / schon erledigt"
                end
                GameTooltip:AddDoubleLine(title, why, 1, 1, 1, 0.75, 0.75, 0.75)
            end
            GameTooltip:AddLine("„Teilen“ schickt ihm alle teilbaren.", 0.6, 0.6, 0.6)
            GameTooltip:Show()
        end)
        hv:SetScript("OnLeave", GameTooltip_Hide)
        panel.missHover = hv
    end
    panel.share:SetEnabled(#miss > 0)
    -- Zauberfolge
    local now = GetTime()
    for i, ic in ipairs(panel.seq) do
        local id = p.seq and p.seq[i]
        if id and id > 0 then
            local tex = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
                or (GetSpellTexture and GetSpellTexture(id))
            ic.tex:SetTexture(tex or 134400)
            if p.lastCast == id and p.lastCastAt and now - p.lastCastAt < 1.2 then
                ic:SetBackdropBorderColor(1, 1, 1, 1)            -- gerade gewirkt
            elseif i == (p.seqPos or 1) then
                ic:SetBackdropBorderColor(1, 0.82, 0, 1)         -- kommt als Nächstes
            else
                ic:SetBackdropBorderColor(0, 0, 0, 1)
            end
            ic.arrow:SetShown(i == (p.seqPos or 1))
            local c = p.cds and p.cds[id]
            -- Ben 01.12.: 1 s kürzer anzeigen – gleicht die Funk-Verzögerung aus
            local dur = c and math.max(0, c.dur - 1)
            if c and dur > 0 and now < c.start + dur then
                if ic.cdStart ~= c.start then ic.cd:SetCooldown(c.start, dur); ic.cdStart = c.start end
            else
                ic.cd:Clear(); ic.cdStart = nil
            end
            ic:Show()
        else
            ic:Hide()
        end
    end
end

local function buildPanel()
    panel = CreateFrame("Frame", "MondhainRemotePanel", UIParent, "BackdropTemplate")
    panel:SetSize(250, 196)
    -- Ben 01.12.: fest unter der Multibox-Leiste (eine Einheit mit Lasche);
    -- verschoben wird alles zusammen mit gedrückter rechter Maustaste
    local dock = _G.MondhainMultiboxHalter
    if dock then
        panel:SetPoint("TOPLEFT", _G.MondhainMultiboxBar or dock, "BOTTOMLEFT", 0, -6)
    else
        local pt = rdb.point
        if pt then panel:SetPoint(pt[1], UIParent, pt[3], pt[4], pt[5])
        else panel:SetPoint("LEFT", UIParent, "LEFT", 20, 120) end
    end
    panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    panel:SetBackdropColor(0.04, 0.035, 0.03, 0.88)
    panel:SetBackdropBorderColor(0.85, 0.68, 0.32, 0.8)
    panel:EnableMouse(true)
    panel:SetClampedToScreen(true)
    if MondhainMultiboxRightDrag and dock then
        MondhainMultiboxRightDrag(panel)
    else
        panel:SetMovable(true)
        panel:RegisterForDrag("LeftButton")
        panel:SetScript("OnDragStart", panel.StartMoving)
        panel:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local p, _, rp, x, y = self:GetPoint(1)
            rdb.point = { p, "UIParent", rp, x, y }
        end)
    end
    -- mit Mondhain: Rahmen im Gewand-Stil
    local API = rawget(_G, "MondhainAPI")
    if API and API.SkinPanel then
        pcall(API.SkinPanel, panel, 14)
        panel.mondhainSkin = true
    elseif API and API.WoodFrame then
        pcall(API.WoodFrame, panel, 14)
        panel.mondhainSkin = true
    end
    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.title:SetPoint("TOPLEFT", 10, -8)
    if panel.mondhainSkin and MondhainAPI.SkinTitle then pcall(MondhainAPI.SkinTitle, panel, panel.title) end
    panel.lines = {}
    local function btn(text, x, onClick, tipText)
        local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        b:SetSize(112, 22)
        b:SetPoint("BOTTOMLEFT", x, 8)
        b:SetText(text)
        b:SetScript("OnClick", onClick)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(tipText, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        return b
    end
    -- 30.11.: Steves Zauberfolge mit Abklingzeit-Uhr; gold = nächster Schritt,
    -- kurz aufleuchtend = gerade gewirkt
    panel.seq = {}
    for i = 1, 10 do
        local ic = CreateFrame("Frame", nil, panel, "BackdropTemplate")
        ic:SetSize(21, 21)
        ic:SetPoint("TOPLEFT", 10 + (i - 1) * 23, -138)     -- Ben 01.12.: Abstand zu den Quests
        ic:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        ic:SetBackdropBorderColor(0, 0, 0, 1)
        ic.tex = ic:CreateTexture(nil, "ARTWORK")
        ic.tex:SetPoint("TOPLEFT", 1, -1)
        ic.tex:SetPoint("BOTTOMRIGHT", -1, 1)
        ic.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        ic.cd = CreateFrame("Cooldown", nil, ic, "CooldownFrameTemplate")
        ic.cd:SetAllPoints(ic.tex)
        ic.cd:SetHideCountdownNumbers(false)
        -- grüner Pfeil über dem Schritt, auf dem die Folge gerade steht
        ic.arrow = ic:CreateTexture(nil, "OVERLAY")
        ic.arrow:SetSize(14, 14)
        ic.arrow:SetPoint("BOTTOM", ic, "TOP", 0, -1)
        ic.arrow:SetTexture("Interface\\Buttons\\UI-MicroStream-Green")
        ic.arrow:Hide()
        ic:Hide()
        panel.seq[i] = ic
    end
    -- Ben 01.12.: Folgen-Knopf raus (Taste 2 reicht); Platz für später
    local function shareFor(zoneName)
        local _, p = followerName()
        if not p then return end
        local list = missingQuests(p, not zoneName, zoneName)
        if #list == 0 then
            say(("In %s fehlt dem Mitläufer keine teilbare Quest."):format(zoneName and ("„" .. zoneName .. "“") or "dieser Zone"))
            return
        end
        if p.logFree then
            if p.logFree == 0 then say("|cffff5555Questlog des Mitläufers ist voll.|r") return end
            while #list > p.logFree do table.remove(list) end
        end
        share(list, zoneName)
    end
    panel.share = btn("Quests dieser Zone teilen", 10, function() shareFor(nil) end,
        "Teilt die Quests aus dieser Zone, die dem Mitläufer fehlen – er nimmt sie automatisch an. Stoppt, wenn sein Questlog voll ist")
    panel.share:SetWidth(206)
    -- ▾ daneben: andere Zone/Instanz aus dem Questlog wählen (Ben 01.12.: Dungeon-Quests)
    panel.shareMore = btn("", 218, function(self)
        if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
        local _, p = followerName()
        MenuUtil.CreateContextMenu(self, function(_, root)
            root:CreateTitle("Quests einer Zone teilen")
            local header, zones, order = nil, {}, {}
            for i = 1, C_QuestLog.GetNumQuestLogEntries() do
                local info = C_QuestLog.GetInfo(i)
                if info and info.isHeader then
                    header = info.title
                    if header and not zones[header] then zones[header] = true; order[#order + 1] = header end
                end
            end
            for _, z in ipairs(order) do
                local n = p and #missingQuests(p, false, z) or 0
                local b = root:CreateButton(("%s |cff%s(%d fehlen)|r"):format(z, n > 0 and "55ff55" or "888888", n),
                    function() shareFor(z) end)
                if n == 0 and b and b.SetEnabled then pcall(b.SetEnabled, b, false) end
            end
            if #order == 0 then root:CreateTitle("|cff888888Questlog ist leer|r") end
        end)
    end, "Andere Zone oder Instanz aus deinem Questlog wählen und deren Quests teilen")
    panel.shareMore:SetWidth(22)
    if API and API.SkinTextButton then
        pcall(API.SkinTextButton, panel.share)
        pcall(API.SkinTextButton, panel.shareMore)
    end
    do
        local a = panel.shareMore:CreateTexture(nil, "OVERLAY")
        a:SetSize(12, 12)
        a:SetPoint("CENTER", 0, -1)
        a:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
        a:SetRotation(-math.pi / 2)
    end
    panel:Hide()
end

local function alert(text)
    if RaidNotice_AddMessage and RaidWarningFrame then
        RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo and ChatTypeInfo["RAID_WARNING"] or { r = 1, g = 0.3, b = 0.1 })
    end
    PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959)
    say(text)
end

---------------------------------------------------------------------------
-- Nachrichten
---------------------------------------------------------------------------
local function onMessage(prefix, msg, _, sender)
    if prefix ~= PREFIX then return end
    diag.got = diag.got + 1
    diag.lastGot, diag.lastFrom = tostring(msg):sub(1, 30), tostring(sender)
    local name = short(sender)
    if name == short(UnitName("player")) then return end
    local p = peer[name] or {}
    peer[name] = p
    p.seen = GetTime()
    -- Ben 01.12.: wer mit Multibox schon mit uns in der Gruppe war, ist ein Partner –
    -- seine Einladungen werden später automatisch angenommen
    local mdb = MondhainMultiboxDB
    if mdb and IsInGroup() then
        mdb.partners = mdb.partners or {}
        if not mdb.partners[norm(name)] then
            mdb.partners[norm(name)] = name
            say(name .. " ist jetzt Multibox-Partner (Einladungen von ihm werden angenommen).")
        end
    end
    local kind, a, b, c, d = strsplit(";", msg)
    if kind == "HELLO" then
        local first = p.role == nil
        p.role = a
        if first then send("HELLO;" .. role(), sender) end
    elseif kind == "ST" then
        p.role = p.role or "follower"          -- Zustand senden nur Mitläufer
        local was = p.follow
        p.follow = a == "1"
        p.bags, p.dura = tonumber(b), tonumber(c)
        p.loot = tonumber(d)
        if was and not p.follow and role() == "leader" and rdb.followAlert ~= false
            and not UnitOnTaxi("player") then
            alert(name .. " folgt nicht mehr!")
        end
    elseif kind == "SEQ" then
        p.seq = {}
        for id in (a or ""):gmatch("%d+") do p.seq[#p.seq + 1] = tonumber(id) end
        p.seqPos = tonumber(b) or 1
    elseif kind == "C" then
        -- gewirkter Zauber + Abklingzeit (Sekunden)
        local id, cd = tonumber(a), tonumber(b) or 0
        if id then
            p.lastCast, p.lastCastAt = id, GetTime()
            p.cds = p.cds or {}
            if cd > 1.6 then p.cds[id] = { start = GetTime(), dur = cd } end
        end
    elseif kind == "Q" then
        p.role = p.role or "follower"
        p.quests = {}
        for id in (a or ""):gmatch("%d+") do p.quests[#p.quests + 1] = tonumber(id) end
        p.logFree = tonumber(b)
    elseif kind == "CMD" and role() == "follower" and trusted(name) then
        if a == "FOLLOW" then
            local u = unitOf(name)
            if u then
                pcall(FollowUnit, u)
                -- gesperrte Aufrufe werfen keinen Fehler → nachsehen
                C_Timer.After(1, function()
                    if not following then send("INFO;Folgen aus der Ferne klappt hier nicht – Taste 2", sender) end
                end)
            end
        end
    elseif kind == "MNT" then
        if role() == "follower" and trusted(name) then
            local up = a == "1"
            mntAt = GetTime()
            if MondhainMultiboxLeaderMounted ~= up then
                MondhainMultiboxLeaderMounted = up
                if up and not IsMounted() then say(name .. " sitzt auf – Taste 2 ruft dein Reittier, danach Taste 2 folgen.") end
                if MondhainMultiboxRefresh then MondhainMultiboxRefresh() end
            end
        end
    elseif kind == "INFO" then
        say(name .. ": " .. (a or ""))
    end
    updatePanel()
end

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------
local acc, beat = 0, 0
ev:SetScript("OnUpdate", function(_, el)
    acc = acc + el
    if acc < 2 then return end
    acc = 0
    if not rdb then return end
    beat = beat + 1
    if role() ~= myRole then myRole = role(); send("HELLO;" .. myRole) end
    -- Herzschlag (Ben 30.11.: Fenster verschwand, weil ohne Änderung nichts kam)
    if beat % 5 == 0 then send("HELLO;" .. myRole) end
    -- Ben 01.12.: Mitläufer rief das Reittier, obwohl der Anführer gar nicht saß
    -- (alte Meldung hängen geblieben) → Reittier-Zustand regelmäßig mitschicken
    if myRole == "leader" and IsInGroup() then
        local up = IsMounted() and "1" or "0"
        if up ~= lastMnt or beat % 3 == 0 then lastMnt = up; send("MNT;" .. up) end
    end
    -- Mitläufer: vom Anführer lange nichts gehört → nicht mehr von „sitzt auf“ ausgehen
    if myRole == "follower" and MondhainMultiboxLeaderMounted and (GetTime() - (mntAt or 0)) > 15 then
        MondhainMultiboxLeaderMounted = false
        if MondhainMultiboxRefresh then MondhainMultiboxRefresh() end
    end
    pcall(scanUnits)
    -- Beute-Erinnerung für beide (Ben 01.12.: „bei mir“ wurde nichts angezeigt)
    pcall(lootScan)
    if IsInGroup() then showLootPopup(lootOpen) else showLootPopup(nil) end
    if myRole == "follower" then
        sendStatus(beat % 5 == 0)
    end
    updatePanel()
end)

ev:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" then
        MondhainMultiboxDB = MondhainMultiboxDB or {}
        MondhainMultiboxDB.remote = MondhainMultiboxDB.remote or {}
        rdb = MondhainMultiboxDB.remote
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
        buildPanel()
        myRole = role()
        C_Timer.After(3, function() send("HELLO;" .. role()) end)
        -- Kampflog (für die Beute-Erinnerung) – in Forever evtl. gesperrt
        local ok = pcall(ev.RegisterEvent, ev, "COMBAT_LOG_EVENT_UNFILTERED")
        if not ok then lootWorks = false end
        return
    end
    if not rdb then return end
    if event == "CHAT_MSG_ADDON" then
        onMessage(...)
    elseif event == "GROUP_ROSTER_UPDATE" or event == "PARTY_LEADER_CHANGED" then
        myRole = role()
        send("HELLO;" .. myRole)
        if role() == "follower" then sendStatus(true) end
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        if role() == "follower" and lootWorks then onCLEU() end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, _, spellID = ...
        if unit == "player" and role() == "follower" and IsInGroup() then
            local ok, sid = pcall(function() return tonumber(spellID) end)
            if ok and sid then
                local cd = 0
                if GetSpellBaseCooldown then
                    local okC, ms = pcall(GetSpellBaseCooldown, sid)
                    if okC and type(ms) == "number" then cd = ms / 1000 end
                end
                send(("C;%d;%.1f"):format(sid, cd))
                C_Timer.After(0.2, function() sendSeq(false) end)
            end
        end
    elseif event == "AUTOFOLLOW_BEGIN" then
        following = true
        if role() == "follower" then sendStatus(false) end
    elseif event == "AUTOFOLLOW_END" then
        following = false
        if role() == "follower" then sendStatus(false) end
    elseif event == "UNIT_HEALTH" or event == "PLAYER_TARGET_CHANGED" or event == "UPDATE_MOUSEOVER_UNIT"
        or event == "NAME_PLATE_UNIT_REMOVED" or event == "UNIT_FLAGS" then
        local u = ...
        if event == "PLAYER_TARGET_CHANGED" then u = "target" elseif event == "UPDATE_MOUSEOVER_UNIT" then u = "mouseover" end
        pcall(noteDead, u)
    elseif event == "LOOT_CLOSED" then
        C_Timer.After(0.3, function() pcall(lootScan) end)
    elseif event == "PLAYER_MOUNT_DISPLAY_CHANGED" then
        if role() == "leader" and IsInGroup() then send("MNT;" .. (IsMounted() and "1" or "0")) end
    elseif event == "PARTY_INVITE_REQUEST" then
        local inviter = ...
        local mdb = MondhainMultiboxDB or {}
        local n = norm(inviter)
        local ok = mdb.autoInvite ~= false and n ~= "" and (
            (mdb.partners and mdb.partners[n]) or (mdb.leader and mdb.leader ~= "" and norm(mdb.leader) == n))
        if ok then
            pcall(AcceptGroup)
            StaticPopup_Hide("PARTY_INVITE")
            say("Einladung von " .. tostring(inviter) .. " angenommen (Multibox-Partner).")
        end
    elseif event == "QUEST_ACCEPTED" and role() ~= "follower" then
        -- Anführer: neue Quest automatisch teilen (Schalter /mbx teilen). Fehlt der
        -- Stand des Mitläufers (Verbindung hakt), wird trotzdem geteilt.
        if MondhainMultiboxAutoShare() and IsInGroup() then
            local a, b = ...
            local id = tonumber(b) or tonumber(a)
            if id then
                C_Timer.After(1, function()
                    if not (C_QuestLog.IsPushableQuest and C_QuestLog.IsPushableQuest(id)) then return end
                    local _, p = followerName()
                    if p and p.quests then
                        for _, q in ipairs(missingQuests(p)) do if q == id then share({ id }) return end end
                        return
                    end
                    share({ id })
                end)
            end
        end
    elseif role() == "follower" then
        -- Mitläufer: Anfragen vom Anführer selbst bestätigen
        -- Ben 01.12.: Mitläufer teilt nie selbst (sonst Ping-Pong mit dem Anführer)
        if event == "QUEST_DETAIL" then
            if UnitExists("npc") and UnitIsPlayer("npc") and trusted(UnitName("npc")) then
                local qid = GetQuestID and GetQuestID()
                if qid and qid > 0 then acceptedFromLeader[qid] = true end
                pcall(AcceptQuest)
            end
        elseif event == "QUEST_ACCEPT_CONFIRM" then
            local who = ...
            if trusted(who) then pcall(ConfirmAcceptQuest); StaticPopup_Hide("QUEST_ACCEPT") end
        elseif event == "RESURRECT_REQUEST" then
            local who = ...
            if trusted(who) then pcall(AcceptResurrect); StaticPopup_Hide("RESURRECT"); StaticPopup_Hide("RESURRECT_NO_SICKNESS") end
        elseif event == "CONFIRM_SUMMON" then
            if C_SummonInfo and C_SummonInfo.ConfirmSummon then
                local who = C_SummonInfo.GetSummonConfirmSummoner and C_SummonInfo.GetSummonConfirmSummoner()
                if trusted(who) then pcall(C_SummonInfo.ConfirmSummon); StaticPopup_Hide("CONFIRM_SUMMON") end
            end
        elseif event == "QUEST_LOG_UPDATE" then
            sendStatus(false)
        end
    end
end)
for _, e in ipairs({ "PLAYER_LOGIN", "CHAT_MSG_ADDON", "GROUP_ROSTER_UPDATE", "AUTOFOLLOW_BEGIN", "AUTOFOLLOW_END",
    "QUEST_ACCEPTED", "PARTY_INVITE_REQUEST", "QUEST_DETAIL", "QUEST_ACCEPT_CONFIRM", "RESURRECT_REQUEST",
    "CONFIRM_SUMMON", "QUEST_LOG_UPDATE", "UNIT_SPELLCAST_SUCCEEDED", "PARTY_LEADER_CHANGED", "PLAYER_MOUNT_DISPLAY_CHANGED",
    "UNIT_HEALTH", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "NAME_PLATE_UNIT_REMOVED", "UNIT_FLAGS", "LOOT_CLOSED" }) do
    ev:RegisterEvent(e)
end

-- /mbx fern (wird aus Multibox.lua weitergereicht)
MondhainMultiboxRemote = {
    Partners = function(arg)
        local mdb = MondhainMultiboxDB
        mdb.partners = mdb.partners or {}
        arg = arg and arg:gsub("^%s+", ""):gsub("%s+$", "") or ""
        if arg == "aus" or arg == "an" then
            mdb.autoInvite = (arg == "an")
            say("Einladungen von Partnern automatisch annehmen: " .. (mdb.autoInvite and "an" or "aus"))
        elseif arg ~= "" then
            local n = norm(arg)
            if mdb.partners[n] then mdb.partners[n] = nil; say(arg .. " ist kein Partner mehr.")
            else mdb.partners[n] = arg; say(arg .. " ist jetzt Partner.") end
        else
            local list = {}
            for _, v in pairs(mdb.partners) do list[#list + 1] = v end
            table.sort(list)
            say("Partner (Einladung wird angenommen" .. (mdb.autoInvite == false and ", gerade AUS" or "") .. "): "
                .. (#list > 0 and table.concat(list, ", ") or "noch niemand"))
            say("|cffffd100/mbx partner Name|r hinzufügen/entfernen · |cffffd100/mbx partner aus|r / |cffffd100an|r")
        end
    end,
    Update = function() updatePanel() end,
    Toggle = function()
        if not rdb then return end
        rdb.panel = (rdb.panel == false)
        say("Fernsteuerung " .. (rdb.panel and "an" or "aus"))
        updatePanel()
    end,
    Status = function()
        local name, p = followerName()
        say("Rolle: " .. (role() == "follower" and "Mitläufer (Gruppenleiter führt)" or "Anführer (hat die Krone)")
            .. (name and (" · Mitläufer: " .. name .. (p.follow and " (folgt)" or "")) or " · kein Partner mit Addon gefunden"))
        local known = {}
        for n, pp in pairs(peer) do known[#known + 1] = n .. "=" .. tostring(pp.role) end
        say(("Funk: gesendet %d (zuletzt: %s) · empfangen %d (zuletzt „%s“ von %s)"):format(
            diag.sent, diag.lastResult, diag.got, diag.lastGot, diag.lastFrom))
        say("Beute: " .. MondhainMultiboxLootDiag())
        say("Bekannt: " .. (#known > 0 and table.concat(known, ", ") or "niemand")
            .. " · Gruppe: " .. tostring(IsInGroup()) .. " · party1: " .. tostring(UnitName("party1")))
    end,
}
