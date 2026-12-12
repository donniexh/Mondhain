-- How to Quest – Quest-Gegenstände im Tooltip (Ben, Ideenliste)
-- Fährt man über einen Questgegenstand, steht darunter, zu welcher laufenden
-- Quest er gehört und wie weit man ist – oder dass ihn keine Quest mehr braucht.
--   Für Quest: Eberrippen sammeln (3/8)
--   Für Quest: Brief an Thrall – erfüllt, nach der Abgabe kann er weg
--   Keine laufende Quest braucht das – kann vermutlich weg
-- Questgegenstände, die selbst eine Quest beginnen, bekommen keinen „kann weg“-Hinweis.

local _, ns = ...
local mod = ns.NewModule("ItemTip")
ns.ItemTip = mod

-- Ziele aller laufenden Quests nach Gegenstandsnamen
local cache, cacheAt = nil, 0
local function objectives()
    if cache and GetTime() - cacheAt < 2 then return cache end
    cache, cacheAt = {}, GetTime()
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.questID and info.questID > 0 then
            for _, o in ipairs(C_QuestLog.GetQuestObjectives(info.questID) or {}) do
                if o.type == "item" and o.text then
                    local name = o.text:match("^(.-):%s*%d+%s*/%s*%d+") or o.text:match("^%d+%s*/%s*%d+%s+(.+)$") or o.text
                    name = name:gsub("^%s+", ""):gsub("%s+$", "")
                    local list = cache[name] or {}
                    list[#list + 1] = { id = info.questID, title = info.title, o = o,
                        ready = C_QuestLog.IsComplete and C_QuestLog.IsComplete(info.questID) }
                    cache[name] = list
                end
            end
        end
    end
    return cache
end

-- Namen angleichen: „Thomas' Ring“ (Gegenstand) ↔ „Thomas's Ring“ (Questziel)
local function norm(s)
    s = s:lower():gsub("’", "'"):gsub("´", "'")
    s = s:gsub("'s%f[^%a]", ""):gsub("'", ""):gsub("%s+", " ")
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Namen weich vergleichen (Mehrzahl im Ziel: „Eberrippen“ ↔ Gegenstand „Eberrippe“)
local function sameName(a, b)
    a, b = norm(a), norm(b)
    return a == b or b:find(a, 1, true) or a:find(b, 1, true)
        or (#a >= 6 and #b >= 6 and a:sub(1, #a - 1) == b:sub(1, #a - 1))
end
mod.SameName = sameName

-- Welche laufenden Quests brauchen einen Gegenstand dieses Namens? (Ben 10.12.: auch fürs Aufräumen)
local function hitsFor(itemName)
    if not itemName then return end
    local hits
    for oname, list in pairs(objectives()) do
        if sameName(itemName, oname) then
            hits = hits or {}
            for _, h in ipairs(list) do hits[#hits + 1] = h end
        end
    end
    return hits
end
mod.Hits = hitsFor
mod.Objectives = objectives

-- Zeigt der Tooltip selbst schon eine Quest an? („[58] Belles Ring (Fertig)“)
local function tooltipShowsQuest(tt)
    local data = tt.GetTooltipData and tt:GetTooltipData()
    local LT = Enum and Enum.TooltipDataLineType
    for _, ln in ipairs(data and data.lines or {}) do
        if LT and (ln.type == LT.QuestTitle or ln.type == LT.QuestObjective or ln.type == LT.QuestPlayer) then return true end
        if (ln.leftText or ""):find("^%[%d+%] ") then return true end
    end
    return false
end

local function addLines(tt, itemID)
    if not itemID or (ns.db and ns.db.itemTip == false) then return end
    local name, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
    if not name then return end
    local itemName = C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID) or name
    local hits = hitsFor(itemName)
    if hits then
        for _, h in ipairs(hits) do
            local o = h.o
            if h.ready or o.finished then
                tt:AddLine("|cffffd100Für Quest:|r " .. h.title .. " |cff55ff55– erfüllt, nach der Abgabe kann es weg|r", 1, 1, 1, true)
            else
                tt:AddLine(("|cffffd100Für Quest:|r %s |cffaaaaaa(%d/%d)|r"):format(h.title, o.numFulfilled or 0, o.numRequired or 0), 1, 1, 1, true)
            end
        end
        tt:Show()
    elseif classID == 12 and not tooltipShowsQuest(tt) then    -- Questgegenstand ohne laufende Quest
        local starts = false
        -- beginnt der Gegenstand eine Quest? (dann nicht „kann weg“)
        local data = tt.GetTooltipData and tt:GetTooltipData()
        for _, ln in ipairs(data and data.lines or {}) do
            local t = ln.leftText or ""
            if t:find("Dieser Gegenstand startet eine Quest") or t:find("This Item Begins a Quest") then starts = true end
        end
        if not starts then
            tt:AddLine("|cff999999Keine laufende Quest braucht das – kann vermutlich weg|r", 1, 1, 1, true)
            tt:Show()
        end
    end
end

function mod:OnEnable()
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
            if tt ~= GameTooltip and tt ~= ItemRefTooltip then return end
            pcall(addLines, tt, data and data.id)
        end)
    elseif GameTooltip and GameTooltip.HookScript then
        GameTooltip:HookScript("OnTooltipSetItem", function(tt)
            local _, link = tt:GetItem()
            local id = link and tonumber(link:match("item:(%d+)"))
            pcall(addLines, tt, id)
        end)
    end
    ns.RegisterEvent("QUEST_LOG_UPDATE", function() cache = nil end)
end

---------------------------------------------------------------------------
-- Ben 10.12.: Questgegenstände aufräumen – steckt hier mit drin, damit kein
-- Neustart nötig ist (neue Dateien in der .toc lädt WoW erst nach Neustart)
---------------------------------------------------------------------------
do
-- How to Quest – Questgegenstände aufräumen (Ben 10.12.)
--
-- 1) Aufräum-Fenster: listet Questgegenstände in den Taschen, die keine laufende
--    Quest mehr braucht (und die keine Quest beginnen). „Nächstes wegwerfen“
--    löscht pro Klick einen Platz – Blizzard erlaubt Löschen nur per Klick.
--    /htq gegenstaende oder Menü der Rundreise.
-- 2) Plätze je Quest: wie viele Taschenplätze eine Abgabe frei macht – die
--    Rundreise zeigt das an und zieht bei fast vollen Taschen solche Abgaben vor.
-- 3) Quest abgebrochen: bleiben Gegenstände übrig, öffnet sich das Fenster.

local mod = ns.NewModule("QuestItems")
ns.QuestItems = mod

local FULL_AT = 4                  -- ab so wenigen freien Plätzen gelten die Taschen als fast voll

local function bagSlots()
    -- Ben 10.12.: nur die vier Taschen + Rucksack (Reagenzientasche zählte mit: 14 statt 1 frei)
    return 0, NUM_BAG_SLOTS or 4
end

-- nie anbieten: Rufgegenstände zum wiederholten Abgeben (Geißelsteine der Argentumdämmerung …)
-- und alles, was per Rechtsklick auf „behalten“ gesetzt wurde
local PROTECT = { "Geißelstein", "Scourgestone" }
local function kept(id, name)
    local db = ns.db and ns.db.questItemsKeep
    if db and db[id] then return true end
    for _, w in ipairs(PROTECT) do if name and name:find(w, 1, true) then return true end end
end

local function slotInfo(bag, slot)
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if not info or not info.itemID then return end
    return info
end

function mod.FreeSlots()
    local free = 0
    local first, last = bagSlots()
    for bag = first, last do
        local n, fam = C_Container.GetContainerNumFreeSlots(bag)
        if (fam or 0) == 0 then free = free + (n or 0) end      -- nur normale Taschen
    end
    return free
end

function mod.BagsNearlyFull()
    return mod.FreeSlots() <= FULL_AT
end

local function itemName(id, info)
    return (info and info.itemName) or (C_Item.GetItemNameByID and C_Item.GetItemNameByID(id))
end

-- beginnt der Gegenstand eine Quest?
local function startsQuest(bag, slot)
    local qi = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot)
    return qi and qi.questID and not qi.isActive
end

---------------------------------------------------------------------------
-- Kandidaten: Questgegenstände, die keine laufende Quest braucht
---------------------------------------------------------------------------
function mod.Junk()
    local out = {}
    local tip = ns.ItemTip
    local first, last = bagSlots()
    for bag = first, last do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local info = slotInfo(bag, slot)
            if info then
                local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(info.itemID)
                local qi = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot)
                local isQuest = classID == 12 or (qi and qi.isQuestItem)
                if isQuest and not startsQuest(bag, slot) then
                    local name = itemName(info.itemID, info)
                    local needed = tip and tip.Hits and tip.Hits(name)
                    -- Name noch nicht geladen → lieber nicht anbieten
                    if name and not needed and not kept(info.itemID, name) and not (qi and qi.questID and qi.isActive) then
                        out[#out + 1] = { bag = bag, slot = slot, id = info.itemID, name = name,
                            icon = info.iconFileID, count = info.stackCount or 1, link = info.hyperlink }
                    end
                end
            end
        end
    end
    table.sort(out, function(a, b) return (a.name or "") < (b.name or "") end)
    return out
end

---------------------------------------------------------------------------
-- Plätze, die eine Abgabe frei macht (Gegenstände der Questziele)
---------------------------------------------------------------------------
local slotCache = {}
function mod.SlotsFor(questID)
    if not questID then return 0 end
    if slotCache[questID] then return slotCache[questID] end
    local n = mod.CountSlotsFor(questID)
    slotCache[questID] = n
    return n
end

function mod.CountSlotsFor(questID)
    local names = {}
    for _, o in ipairs(C_QuestLog.GetQuestObjectives(questID) or {}) do
        if o.type == "item" and o.text then
            local n = o.text:match("^(.-):%s*%d+%s*/%s*%d+") or o.text:match("^%d+%s*/%s*%d+%s+(.+)$") or o.text
            names[#names + 1] = n:gsub("^%s+", ""):gsub("%s+$", "")
        end
    end
    if #names == 0 then return 0 end
    local same = ns.ItemTip and ns.ItemTip.SameName
    local n = 0
    local first, last = bagSlots()
    for bag = first, last do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local info = slotInfo(bag, slot)
            local name = info and itemName(info.itemID, info)
            if name then
                for _, want in ipairs(names) do
                    if (same and same(name, want)) or name == want then n = n + 1 break end
                end
            end
        end
    end
    return n
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local win, rows, list = nil, {}, {}
local ROWS = 12

local function deleteOne(e)
    if InCombatLockdown() then ns.Print("im Kampf wird nichts weggeworfen.") return end
    local info = slotInfo(e.bag, e.slot)
    if not info or info.itemID ~= e.id then return false end   -- Platz hat sich geändert
    ClearCursor()
    C_Container.PickupContainerItem(e.bag, e.slot)
    if CursorHasItem() then
        DeleteCursorItem()
        ns.Print("weggeworfen: " .. (e.link or e.name) .. (e.count > 1 and (" ×" .. e.count) or ""))
        return true
    end
    ClearCursor()
    return false
end

local function refresh()
    if not win then return end
    list = mod.Junk()
    win.title:SetText(("Questgegenstände ohne Quest (%d)"):format(#list))
    for i = 1, ROWS do
        local r, e = rows[i], list[i]
        if e then
            r.icon:SetTexture(e.icon)
            r.text:SetText(e.name .. (e.count > 1 and (" |cffaaaaaa×" .. e.count .. "|r") or ""))
            r.entry = e
            r:Show()
        else
            r.entry = nil
            r:Hide()
        end
    end
    win.more:SetText(#list > ROWS and ("… und %d weitere"):format(#list - ROWS) or (#list == 0 and "Alles aufgeräumt." or ""))
    win.next:SetEnabled(#list > 0)
    win.free:SetText(("Freie Plätze: %d"):format(mod.FreeSlots()))
end

local function build()
    win = CreateFrame("Frame", "HowToQuestItems", UIParent, "BackdropTemplate")
    win:SetSize(300, 64 + ROWS * 20 + 34)
    win:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
    win:SetFrameStrata("DIALOG")
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    win:SetBackdropColor(0.04, 0.035, 0.03, 0.94)
    win:SetBackdropBorderColor(0.6, 0.5, 0.3, 1)
    if ns.StyleFrame then pcall(ns.StyleFrame, win, 14) end
    win:EnableMouse(true)
    win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    win:SetClampedToScreen(true)
    tinsert(UISpecialFrames, "HowToQuestItems")
    win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    win.title:SetPoint("TOPLEFT", 8, -7)
    if ns.Accent then win.title:SetTextColor(ns.Accent()) end
    local x = CreateFrame("Button", nil, win)
    x:SetSize(16, 16)
    x:SetPoint("TOPRIGHT", -5, -5)
    x:SetNormalFontObject("GameFontNormal")
    x:SetText("×")
    x:SetScript("OnClick", function() win:Hide() end)
    win.sub = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    win.sub:SetPoint("TOPLEFT", 8, -24)
    win.sub:SetPoint("RIGHT", -8, 0)
    win.sub:SetJustifyH("LEFT")
    win.sub:SetText("Keine laufende Quest braucht diese Gegenstände.")
    for i = 1, ROWS do
        local r = CreateFrame("Button", nil, win)
        r:SetSize(284, 18)
        r:SetPoint("TOPLEFT", 8, -40 - (i - 1) * 20)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(16, 16)
        r.icon:SetPoint("LEFT")
        r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.text:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.text:SetPoint("RIGHT", -24, 0)
        r.text:SetJustifyH("LEFT")
        r.del = CreateFrame("Button", nil, r)
        r.del:SetSize(16, 16)
        r.del:SetPoint("RIGHT")
        r.del:SetNormalFontObject("GameFontRedSmall")
        r.del:SetText("×")
        r.del:SetScript("OnClick", function()
            if r.entry then deleteOne(r.entry); C_Timer.After(0.3, refresh) end
        end)
        r.del:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine("Diesen wegwerfen"); GameTooltip:Show()
        end)
        r.del:SetScript("OnLeave", GameTooltip_Hide)
        -- Rechtsklick: behalten (taucht nie wieder auf)
        r:RegisterForClicks("RightButtonUp")
        r:SetScript("OnClick", function(self)
            if not self.entry then return end
            ns.db.questItemsKeep = ns.db.questItemsKeep or {}
            ns.db.questItemsKeep[self.entry.id] = true
            ns.Print("wird behalten: " .. (self.entry.link or self.entry.name) .. " (/htq gegenstaende zurueck = Liste leeren)")
            refresh()
        end)
        r:SetScript("OnEnter", function(self)
            if self.entry then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetBagItem(self.entry.bag, self.entry.slot)
                GameTooltip:AddLine("Rechtsklick: behalten, nie wieder anbieten", 0.6, 0.8, 1)
                GameTooltip:Show()
            end
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        rows[i] = r
    end
    win.more = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    win.more:SetPoint("TOPLEFT", 8, -42 - ROWS * 20)
    win.free = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    win.free:SetPoint("BOTTOMLEFT", 10, 12)
    win.next = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    win.next:SetSize(150, 22)
    win.next:SetPoint("BOTTOMRIGHT", -8, 8)
    win.next:SetText("Nächstes wegwerfen")
    win.next:SetScript("OnClick", function()
        local e = list[1]
        if e then deleteOne(e) end
        C_Timer.After(0.3, refresh)
    end)
    win:SetScript("OnShow", refresh)
    win:Hide()
end

function mod:Open(reason)
    if not win then build() end
    win.sub:SetText(reason or "Keine laufende Quest braucht diese Gegenstände.")
    win:Show()
    refresh()
end

function mod:Toggle()
    if win and win:IsShown() then win:Hide() else mod:Open() end
end
_G.HowToQuest.QuestItems = function() mod:Toggle() end

---------------------------------------------------------------------------
-- Quest abgebrochen → übrig gebliebene Gegenstände anbieten
---------------------------------------------------------------------------
local abandoning                -- { id, title }
local function noteAbandon()
    local id = C_QuestLog.GetAbandonQuest and C_QuestLog.GetAbandonQuest()
    if id and id > 0 then
        local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
        abandoning = { id = id, title = title, before = {} }
        for _, e in ipairs(mod.Junk()) do abandoning.before[e.bag .. ":" .. e.slot] = true end
    end
end

function mod:OnEnable()
    if C_QuestLog.SetAbandonQuest then hooksecurefunc(C_QuestLog, "SetAbandonQuest", function() pcall(noteAbandon) end) end
    ns.RegisterEvent("QUEST_REMOVED", function(_, id)
        local a = abandoning
        if not (a and a.id == id) then return end
        abandoning = nil
        if ns.db and ns.db.questItemsOnAbandon == false then return end
        C_Timer.After(1, function()
            local new = 0
            for _, e in ipairs(mod.Junk()) do
                if not a.before[e.bag .. ":" .. e.slot] then new = new + 1 end
            end
            if new > 0 then
                mod:Open(("„%s“ abgebrochen – %d Gegenstand/Gegenstände braucht jetzt keine Quest mehr."):format(a.title or "Quest", new))
            end
        end)
    end)
    ns.RegisterEvent("BAG_UPDATE_DELAYED", function()
        wipe(slotCache)
        if win and win:IsShown() then refresh() end
    end)
    ns.RegisterEvent("QUEST_LOG_UPDATE", function() wipe(slotCache) end)
end
end
