-- How to Quest – Gemeinsame Quests (Ben 30.11.)
-- Ein eigenes Fenster: welche Quests hat die Gruppe zusammen, und wie weit ist
-- jeder? Jeder Client mit How to Quest schickt seinen Questlog-Stand an die
-- Gruppe (Nachrichten "G;…" auf dem Kanal "HTQ"), das Fenster zeigt pro Quest eine
-- Zeile und pro Spieler eine Spalte:
--   ✓ grün   fertig (abgabebereit)        3/8 gelb   Fortschritt
--   –  rot   hat die Quest nicht            (Klick auf „–“: Quest teilen, wenn du sie hast)
-- /htq gemeinsam  oder im How-to-Quest-Menü.

local _, ns = ...
local mod = ns.NewModule("Group")
ns.Group = mod

local PREFIX = "HTQ"
local others = {}        -- [Name] = { at = Zeit, quests = { [id] = { done, have, need } } }
local inbox = {}         -- [Name] = { parts = {}, n = Anzahl }
local win, rows = nil, {}
local sendPending = false

local function me() return UnitName("player") end
local function short(n) return (Ambiguate and Ambiguate(n, "short")) or (n and n:match("^[^-]+")) or n end

local function title(id)
    local t = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
    if t and t ~= "" then return t end
    local q = rawget(_G, "QuestDB")
    local ok, name = pcall(function() return q and q.QueryQuestSingle and q.QueryQuestSingle(id, "name") end)
    return (ok and name) or ("Quest " .. id)
end

-- eigener Stand: [id] = { done = bool, have = n, need = n }
local function myQuests()
    local out = {}
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.questID and info.questID > 0 then
            local id = info.questID
            local done = C_QuestLog.IsComplete and C_QuestLog.IsComplete(id) and true or false
            local have, need = 0, 0
            local objs = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(id)
            for _, o in ipairs(objs or {}) do
                local r = tonumber(o.numRequired) or 0
                local f = tonumber(o.numFulfilled) or 0
                if r > 0 then have, need = have + math.min(f, r), need + r
                else have, need = have + (o.finished and 1 or 0), need + 1 end
            end
            out[id] = { done = done, have = have, need = need, title = info.title }
        end
    end
    return out
end

-- freie Plätze im Questlog
local function freeSlots()
    local max = (C_QuestLog.GetMaxNumQuestsCanAccept and C_QuestLog.GetMaxNumQuestsCanAccept()) or 20
    local n = 0
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader then n = n + 1 end
    end
    return math.max(0, max - n)
end
mod.FreeSlots = freeSlots

-- Warnung bei vollem Questlog (Ben 01.12.) – eigenes und das der Mitspieler,
-- jeweils einmal, bis wieder Platz ist
local warned = {}
local function warnFull(who, free)
    local key = who or "ich"
    if free > 0 then warned[key] = nil return end
    if warned[key] then return end
    warned[key] = true
    local msg = who and (who .. ": Questlog ist voll!") or "Dein Questlog ist voll!"
    ns.Print("|cffff5555" .. msg .. "|r")
    if RaidNotice_AddMessage and RaidWarningFrame and ChatTypeInfo then
        pcall(RaidNotice_AddMessage, RaidWarningFrame, msg, ChatTypeInfo["RAID_WARNING"])
    end
    if PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then pcall(PlaySound, SOUNDKIT.RAID_WARNING) end
end

---------------------------------------------------------------------------
-- Senden / Empfangen
---------------------------------------------------------------------------
local function send(msg)
    if not (IsInGroup() and C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
    local ch = (IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and "INSTANCE_CHAT") or (IsInRaid() and "RAID") or "PARTY"
    pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, ch)
end

local function broadcast()
    sendPending = false
    if not IsInGroup() then return end
    local items = {}
    for id, q in pairs(myQuests()) do
        items[#items + 1] = ("%d:%d:%d:%d"):format(id, q.done and 1 or 0, q.have, q.need)
    end
    -- in Stücke unter 240 Zeichen
    local parts, cur = {}, ""
    for _, it in ipairs(items) do
        if #cur + #it + 1 > 230 then parts[#parts + 1] = cur; cur = "" end
        cur = cur == "" and it or (cur .. "~" .. it)
    end
    parts[#parts + 1] = cur
    for i, p in ipairs(parts) do send(("G;%d;%d;%s"):format(i, #parts, p)) end
    send("G;FREE;" .. freeSlots())
end

local function schedule()
    if sendPending then return end
    sendPending = true
    C_Timer.After(2, broadcast)
end
mod.Send = schedule
function mod:Others() return others end

local function onAddon(_, prefix, msg, _, sender)
    if prefix ~= PREFIX or type(msg) ~= "string" or msg:sub(1, 2) ~= "G;" then return end
    local who = short(sender)
    if who == me() then return end
    if msg == "G;REQ" then schedule() return end
    local fr = msg:match("^G;FREE;(%d+)$")
    if fr then
        others[who] = others[who] or { at = GetTime(), quests = {} }
        others[who].free = tonumber(fr)
        warnFull(who, others[who].free)
        if win and win:IsShown() then mod:Refresh() end
        return
    end
    local i, n, data = msg:match("^G;(%d+);(%d+);(.*)$")
    i, n = tonumber(i), tonumber(n)
    if not (i and n) then return end
    local box = inbox[who]
    if i == 1 or not box then box = { parts = {}, n = n }; inbox[who] = box end
    box.parts[i] = data
    for k = 1, box.n do if not box.parts[k] then return end end
    inbox[who] = nil
    local qs = {}
    for k = 1, box.n do
        for part in (box.parts[k] or ""):gmatch("[^~]+") do
            local id, d, h, nd = part:match("^(%d+):(%d):(%d+):(%d+)$")
            if id then qs[tonumber(id)] = { done = d == "1", have = tonumber(h), need = tonumber(nd) } end
        end
    end
    others[who] = { at = GetTime(), quests = qs, free = others[who] and others[who].free }
    if win and win:IsShown() then mod:Refresh() end
    local T = rawget(_G, "HowToQuest")
    if T and T.GroupChanged then pcall(T.GroupChanged, T) end
end

-- nur noch Mitspieler, die in der Gruppe sind
local function members()
    local list = {}
    for name in pairs(others) do
        local inGroup = UnitInParty and (UnitInParty(name) or UnitInRaid(name))
        if inGroup then list[#list + 1] = name else others[name] = nil end
    end
    table.sort(list)
    return list
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local ROW, NAMEW, COLW = 18, 230, 96

local function cellText(q)
    if not q then return "|cffff5555–|r" end
    if q.done then return "|cff55ff55fertig|r" end
    if (q.need or 0) == 0 then return "|cffffd100läuft|r" end
    return ("|cffffd100%d/%d|r"):format(q.have, q.need)
end

local function share(id)
    if not (C_QuestLog.SetSelectedQuest and QuestLogPushQuest) then return end
    C_QuestLog.SetSelectedQuest(id)
    QuestLogPushQuest()
end

local function build()
    local db = ns.db
    win = CreateFrame("Frame", "HowToQuestGroup", UIParent, "BackdropTemplate")
    win:SetSize(NAMEW + COLW * 2 + 24, 120)
    win:SetFrameStrata("MEDIUM")
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    win:SetBackdropColor(0.05, 0.04, 0.03, 0.92)
    win:SetBackdropBorderColor(0, 0, 0, 1)
    ns.StyleFrame(win, 16)
    local p = db.groupPoint
    if p then win:SetPoint(p[1], UIParent, p[3], p[4], p[5]) else win:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -320, -260) end
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local a, _, b, x, y = self:GetPoint()
        db.groupPoint = { a, "UIParent", b, x, y }
    end)
    local t = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOPLEFT", 10, -8)
    t:SetText("Gemeinsame Quests")
    t:SetTextColor(ns.Accent())
    local x = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    x:SetSize(22, 22)
    x:SetPoint("TOPRIGHT", -2, -2)
    x:SetScript("OnClick", function() win:Hide(); db.groupOpen = false end)
    win.head = {}
    win.hint = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    win.hint:SetPoint("BOTTOMLEFT", 10, 6)
    win.hint:SetText("Klick auf |cffff5555–|r: Quest teilen")
    win:SetScript("OnShow", function() send("G;REQ"); schedule(); mod:Refresh() end)
    win:Hide()
end

local function row(i)
    local r = rows[i]
    if r then return r end
    r = CreateFrame("Frame", nil, win)
    r:SetSize(NAMEW, ROW)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetPoint("LEFT", 0, 0)
    r.name:SetWidth(NAMEW - 6)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r.cells = {}
    rows[i] = r
    return r
end

local function cell(r, k)
    local c = r.cells[k]
    if c then return c end
    c = CreateFrame("Button", nil, r)
    c:SetSize(COLW, ROW)
    c.fs = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.fs:SetPoint("CENTER")
    c:SetScript("OnClick", function(self) if self.shareID then share(self.shareID) end end)
    c:SetScript("OnEnter", function(self)
        if not self.tip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tip)
        GameTooltip:Show()
    end)
    c:SetScript("OnLeave", GameTooltip_Hide)
    r.cells[k] = c
    return c
end

function mod:Refresh()
    if not (win and win:IsShown()) then return end
    local mine = myQuests()
    local names = members()
    local cols = { me() }
    for _, n in ipairs(names) do cols[#cols + 1] = n end
    -- Kopf
    for k, n in ipairs(cols) do
        local h = win.head[k]
        if not h then
            h = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            win.head[k] = h
        end
        h:ClearAllPoints()
        h:SetPoint("TOP", win, "TOPLEFT", 10 + NAMEW + (k - 0.5) * COLW, -28)
        h:SetWidth(COLW - 4)
        local free = (k == 1) and freeSlots() or (others[n] and others[n].free)
        local ft = free and (free == 0 and " |cffff5555(voll)|r" or (" |cff888888(" .. free .. " frei)|r")) or ""
        h:SetText((k == 1 and "Du" or n) .. ft)
        h:Show()
    end
    for k = #cols + 1, #win.head do win.head[k]:Hide() end
    -- Quests: alle aus deinem Log und denen der anderen; gemeinsame zuerst
    local ids, seen = {}, {}
    local function add(id) if not seen[id] then seen[id] = true; ids[#ids + 1] = id end end
    for id in pairs(mine) do add(id) end
    for _, n in ipairs(names) do for id in pairs(others[n].quests) do add(id) end end
    local function count(id)
        local c = mine[id] and 1 or 0
        for _, n in ipairs(names) do if others[n].quests[id] then c = c + 1 end end
        return c
    end
    table.sort(ids, function(a, b)
        local ca, cb = count(a), count(b)
        if ca ~= cb then return ca > cb end
        return title(a) < title(b)
    end)
    local y = -44
    for i, id in ipairs(ids) do
        local r = row(i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", win, "TOPLEFT", 10, y)
        local all = count(id) == #cols
        r.name:SetText((all and "|cffffffff" or "|cffaaaaaa") .. title(id) .. "|r")
        for k, n in ipairs(cols) do
            local q = (k == 1) and mine[id] or others[n].quests[id]
            local c = cell(r, k)
            c:ClearAllPoints()
            c:SetPoint("LEFT", r, "LEFT", NAMEW + (k - 1) * COLW, 0)
            c.fs:SetText(cellText(q))
            c.shareID = (not q and k > 1 and mine[id]) and id or nil
            c.tip = c.shareID and ("Quest mit " .. n .. " teilen") or nil
            c:Show()
        end
        for k = #cols + 1, #r.cells do r.cells[k]:Hide() end
        r:Show()
        y = y - ROW
    end
    for i = #ids + 1, #rows do rows[i]:Hide() end
    if #ids == 0 then
        win.hint:SetText(IsInGroup() and "Noch keine Daten – die anderen brauchen How to Quest." or "Du bist in keiner Gruppe.")
    else
        win.hint:SetText(#cols > 1 and "Klick auf |cffff5555–|r: Quest teilen" or "Warte auf die anderen (brauchen How to Quest) …")
    end
    win:SetSize(NAMEW + COLW * #cols + 24, math.max(90, -y + 26))
end

function mod:Toggle()
    if not win then build() end
    local show = not win:IsShown()
    win:SetShown(show)
    ns.db.groupOpen = show
end

-- Ben 30.11. 20:00: neue Quests automatisch mit der Gruppe teilen (Schalter, aus
-- als Standard). Läuft der Multibox-Fernsteuerer mit eigenem Teilen, macht der das.
local function multiboxShares()
    -- mit dem Multibox-Addon teilt nur der Anführer (Krone) – HTQ hält sich raus
    return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Mondhain_Multibox")
end
local fromPlayerAt = 0          -- geteilte Quest angenommen → nicht zurückteilen (Ping-Pong)
local function onDetail()
    if UnitExists("npc") and UnitIsPlayer("npc") then fromPlayerAt = GetTime() end
end
local function onAccepted(_, a, b)
    if not ns.db.autoShare or not IsInGroup() or multiboxShares() then return end
    if GetTime() - fromPlayerAt < 10 then return end
    local id = tonumber(b) or tonumber(a)
    if not id then return end
    C_Timer.After(1, function()
        if C_QuestLog.IsPushableQuest and C_QuestLog.IsPushableQuest(id) then share(id) end
    end)
end
function mod:ToggleAutoShare()
    ns.db.autoShare = not ns.db.autoShare
    ns.Print("Neue Quests automatisch mit der Gruppe teilen: " .. (ns.db.autoShare and "|cff55ff55an|r" or "|cffff5555aus|r"))
end

function mod:OnEnable()
    ns.RegisterEvent("QUEST_ACCEPTED", onAccepted)
    ns.RegisterEvent("QUEST_DETAIL", onDetail)
    ns.RegisterEvent("CHAT_MSG_ADDON", onAddon)
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
    ns.RegisterEvent("QUEST_LOG_UPDATE", function()
        warnFull(nil, freeSlots())
        schedule()
        if win and win:IsShown() then mod:Refresh() end
    end)
    ns.RegisterEvent("GROUP_ROSTER_UPDATE", function()
        schedule()
        if win and win:IsShown() then mod:Refresh() end
    end)
    C_Timer.After(5, function()
        if IsInGroup() then send("G;REQ"); schedule() end
        if ns.db.groupOpen then mod:Toggle() end
    end)
end
