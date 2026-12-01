-- How to Quest – Quest-Gegenstände im Tooltip (Ben, Ideenliste)
-- Fährt man über einen Questgegenstand, steht darunter, zu welcher laufenden
-- Quest er gehört und wie weit man ist – oder dass ihn keine Quest mehr braucht.
--   Für Quest: Eberrippen sammeln (3/8)
--   Für Quest: Brief an Thrall – erfüllt, nach der Abgabe kann er weg
--   Keine laufende Quest braucht das – kann vermutlich weg
-- Questgegenstände, die selbst eine Quest beginnen, bekommen keinen „kann weg“-Hinweis.

local _, ns = ...
local mod = ns.NewModule("ItemTip")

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

local function addLines(tt, itemID)
    if not itemID or (ns.db and ns.db.itemTip == false) then return end
    local name, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
    if not name then return end
    local itemName = C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID) or name
    -- Namen weich vergleichen (Mehrzahl im Ziel: „Eberrippen“ ↔ Gegenstand „Eberrippe“)
    local hits
    if itemName then
        local a = itemName:lower()
        for oname, list in pairs(objectives()) do
            local b = oname:lower()
            if a == b or b:find(a, 1, true) or a:find(b, 1, true)
                or (#a >= 6 and #b >= 6 and a:sub(1, #a - 1) == b:sub(1, #a - 1)) then
                hits = hits or {}
                for _, h in ipairs(list) do hits[#hits + 1] = h end
            end
        end
    end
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
    elseif classID == 12 then                                  -- Questgegenstand ohne laufende Quest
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
