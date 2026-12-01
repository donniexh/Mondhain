-- How to Quest – Questlog aufräumen (Ben 30.11.)
-- Bricht graue Quests ab, auf denen noch kein Fortschritt ist.
--  · grau: Questfarbe „trivial“ (Classic-Formel wie im Levelplan)
--  · kein Fortschritt: nicht fertig, kein Ziel mit Zähler > 0 bzw. erledigt
-- Vorher fragt ein Fenster mit der Liste nach; /htq aufraeumen oder Menü.

local _, ns = ...
local mod = ns.NewModule("Cleanup")

local function greyLevel(pl)
    if pl <= 5 then return 0 end
    if pl <= 39 then return pl - 5 - math.floor(pl / 10) end
    if pl <= 59 then return pl - 1 - math.floor(pl / 5) end
    return pl - 9
end

local function hasProgress(id)
    if C_QuestLog.IsComplete and C_QuestLog.IsComplete(id) then return true end
    local objs = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(id)
    for _, o in ipairs(objs or {}) do
        if o.finished or (tonumber(o.numFulfilled) or 0) > 0 then return true end
    end
    return false
end

-- Kandidaten: { { id, title, level }, … }
function mod.Candidates()
    local pl = UnitLevel("player") or 1
    local grey = greyLevel(pl)
    local out = {}
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.questID and info.questID > 0 then
            local lvl = tonumber(info.level) or pl
            if lvl <= grey and not hasProgress(info.questID) then
                out[#out + 1] = { id = info.questID, title = info.title or ("Quest " .. info.questID), level = lvl }
            end
        end
    end
    table.sort(out, function(a, b) return a.level < b.level end)
    return out
end

local function abandon(id)
    if C_QuestLog.SetSelectedQuest and C_QuestLog.SetAbandonQuest and C_QuestLog.AbandonQuest then
        C_QuestLog.SetSelectedQuest(id)
        C_QuestLog.SetAbandonQuest()
        C_QuestLog.AbandonQuest()
        return true
    end
    -- ältere Schnittstelle
    local idx = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(id)
    if idx and SelectQuestLogEntry and SetAbandonQuest and AbandonQuest then
        SelectQuestLogEntry(idx)
        SetAbandonQuest()
        AbandonQuest()
        return true
    end
    return false
end

local pending
local function run()
    local list = pending
    pending = nil
    if not list or #list == 0 then return end
    local i, done = 0, 0
    local function step()
        i = i + 1
        local q = list[i]
        if not q then
            ns.Print(done .. " graue Quests abgebrochen.")
            ns.Changed()
            return
        end
        -- noch im Log und noch ohne Fortschritt?
        local still = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(q.id)
        if still and not hasProgress(q.id) then
            local ok, res = pcall(abandon, q.id)
            if ok and res then done = done + 1 end
        end
        C_Timer.After(0.3, step)      -- nacheinander, damit der Server nichts verschluckt
    end
    step()
end

StaticPopupDialogs["HOWTOQUEST_CLEANUP"] = {
    text = "%s",
    button1 = "Abbrechen lassen", button2 = "Nein",
    OnAccept = function() run() end,
    OnCancel = function() pending = nil end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

function mod:Start()
    local list = mod.Candidates()
    if #list == 0 then
        ns.Print("keine grauen Quests ohne Fortschritt im Questlog.")
        return
    end
    pending = list
    local lines = {}
    for i, q in ipairs(list) do
        if i > 12 then lines[#lines + 1] = ("… und %d weitere"):format(#list - 12) break end
        lines[#lines + 1] = ("[%d] %s"):format(q.level, q.title)
    end
    StaticPopup_Show("HOWTOQUEST_CLEANUP",
        ("%d graue Quests ohne Fortschritt abbrechen?\n\n%s"):format(#list, table.concat(lines, "\n")))
end

_G.HowToQuest.Cleanup = function() mod:Start() end
