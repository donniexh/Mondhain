-- How to Quest – Bedienung
--  · /htq            Menü-Hilfe        · /htq rundreise  fertige Quests abgeben
--  · /htq levelplan  diese Zone        · /htq neu        neu berechnen
--  · /htq stop       beenden           · /htq pfeil      Richtungspfeil an/aus
--  · /htq bericht    Bericht zum Kopieren · /htq knopf   eigenen Knopf zeigen/verstecken
--  · /htq reset      Fenster, Pfeil und Knopf an den Standardplatz
--  · /htq aufraeumen graue Quests ohne Fortschritt abbrechen (mit Nachfrage)
--  · /htq hier      Meine Quests, nur die in diesem Gebiet
--  · /htq gemeinsam  Fenster „Gemeinsame Quests“ (Stand jedes Mitspielers)
--  · /htq teilen     neue Quests automatisch mit der Gruppe teilen an/aus
-- Mit Mondhain sitzt der Knopf im Mondhain-Questtracker (Kartensymbol);
-- ohne Mondhain gibt es einen eigenen, frei verschiebbaren Knopf.

local _, ns = ...
local mod = ns.NewModule("Launcher")

local function T() return ns.Tour end

local function openMenu(owner)
    local t = T()
    if not t then return end
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(owner, function(_, root)
            root:CreateTitle("How to Quest")
            if t:Active() then
                root:CreateButton("Route neu berechnen", function() t:Start() end)
                if IsInGroup() then root:CreateButton("Plan an die Gruppe senden", function() t:Broadcast() end) end
                root:CreateButton("Beenden", function() t:Stop() end)
            else
                root:CreateButton("Rundreise: fertige Quests abgeben", function() t:Start("turnin") end)
                root:CreateButton("Levelplan: diese Zone (annehmen + abgeben)", function() t:Start("zone") end)
                root:CreateButton("Meine Quests: alle aus dem Questlog (erledigen + abgeben)", function() t:Start("log") end)
                root:CreateButton("Meine Quests: nur in diesem Gebiet", function() t:Start("logzone") end)
                root:CreateButton("Levelplan: beste Zone (Erfahrung pro Stunde)", function() t:Start("best") end)
                -- Ben 01.12.: Ketten aus Dungeon Journal einsammeln
                local list = t.DungeonList and t.DungeonList()
                if list and #list > 0 then
                    local sub = root:CreateButton("Dungeon vorbereiten (Quests einsammeln)")
                    for _, dg in ipairs(list) do
                        sub:CreateButton(("%s |cff888888(%s)|r"):format(dg.name, dg.level or "?"), function() t:StartDungeon(dg.key) end)
                    end
                elseif list == nil then
                    local b = root:CreateButton("Dungeon vorbereiten (braucht Dungeon Journal)", function() end)
                    if b and b.SetEnabled then pcall(b.SetEnabled, b, false) end
                end
            end
            -- Ben 02.12.: Meldungen stehen im Verlauf statt im Chat
            root:CreateButton("Verlauf der Meldungen", function() if ns.ToggleLog then ns.ToggleLog() end end)
            -- Ben 01.12.: die letzten Reisen wieder aufnehmen
            local hist = t.History and t:History() or {}
            if #hist > 0 then
                local sub = root:CreateButton("Letzte Reisen")
                for i, e in ipairs(hist) do
                    sub:CreateButton(("%s |cff888888(%s, %d Stopps)|r"):format(e.label or "?", e.at or "", e.n or 0),
                        function() t:RestoreHistory(i) end)
                end
            end
            root:CreateDivider()
            root:CreateButton("Gemeinsame Quests (Stand der Gruppe)", function() if ns.Group then ns.Group:Toggle() end end)
            root:CreateCheckbox("Plan an Gruppenlevel anpassen", function() return ns.db.groupLevel ~= false end,
                function() ns.db.groupLevel = (ns.db.groupLevel == false); ns.Print("Plan an Gruppenlevel anpassen: " .. (ns.db.groupLevel ~= false and "an" or "aus")) end)
            root:CreateCheckbox("Quest-Zahlen auf der Kontinentkarte", function() return ns.db.mapBadges ~= false end,
                function() ns.db.mapBadges = (ns.db.mapBadges == false); if ns.ZoneBadges then ns.ZoneBadges.Refresh() end end)
            root:CreateCheckbox("Neue Quests automatisch teilen", function() return ns.db.autoShare end,
                function() if ns.Group then ns.Group:ToggleAutoShare() end end)
            root:CreateButton("Questlog aufräumen (graue ohne Fortschritt)", function() _G.HowToQuest.Cleanup() end)
            root:CreateButton("Questgegenstände aufräumen", function() if ns.QuestItems then ns.QuestItems:Open() end end)
            root:CreateCheckbox("Beim Abbrechen Gegenstände anbieten", function() return ns.db.questItemsOnAbandon ~= false end,
                function() ns.db.questItemsOnAbandon = (ns.db.questItemsOnAbandon == false) end)
        end)
    else
        t:Start()
    end
end
mod.OpenMenu = openMenu
_G.HowToQuest.OpenMenu = function(_, owner) openMenu(owner) end

local function mondhainLoaded()
    local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return f and f("Mondhain")
end

local btn
local function buildButton()
    local db = T():DB()
    btn = CreateFrame("Button", "HowToQuestButton", UIParent, "BackdropTemplate")
    btn:SetSize(30, 30)
    btn:SetFrameStrata("MEDIUM")
    btn:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    btn:SetBackdropBorderColor(ns.Accent(0.8))
    ns.StyleFrame(btn, 10)
    local ic = btn:CreateTexture(nil, "ARTWORK")
    ic:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ic:SetPoint("TOPLEFT", 1, -1)
    ic:SetPoint("BOTTOMRIGHT", -1, 1)
    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture("Interface\\Buttons\\WHITE8x8")
    hl:SetAllPoints()
    hl:SetVertexColor(1, 0.85, 0.4, 0.25)
    if db.buttonPoint then
        btn:SetPoint(db.buttonPoint[1], UIParent, db.buttonPoint[3], db.buttonPoint[4], db.buttonPoint[5])
    else
        btn:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -60, -220)
    end
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetMovable(true)
    btn:SetClampedToScreen(true)
    btn:RegisterForDrag("LeftButton")
    btn:SetScript("OnDragStart", function(self) self:StartMoving() end)
    btn:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint(1)
        db.buttonPoint = { p, "UIParent", rp, x, y }
    end)
    btn:SetScript("OnClick", function(self, button)
        if button == "RightButton" then T():Stop() else openMenu(self) end
    end)
    btn:SetScript("OnEnter", function(self)
        local t = T()
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("How to Quest", 1, 0.82, 0)
        local n, sel = t.Wanted()
        GameTooltip:AddLine(sel and (n .. " ausgewählte fertige Quests") or (n .. " fertige Quests"), 1, 1, 1)
        GameTooltip:AddLine("Linksklick: Rundreise oder Levelplan", 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Rechtsklick: beenden · ziehen: verschieben", 0.8, 0.8, 0.8)
        if not t.HasNavigator() then
            GameTooltip:AddLine("Tipp: mit Shortest Path Forever inkl. Flug, Schiff, Ruhestein", 1, 0.5, 0.3, true)
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", GameTooltip_Hide)
end

function mod:UpdateButton()
    local db = T():DB()
    local want = (db.button == true) or (db.button == nil and not mondhainLoaded())
    if want and not btn then buildButton() end
    if btn then btn:SetShown(want) end
end

function mod:OnEnable()
    C_Timer.After(1, function() mod:UpdateButton() end)
end

SLASH_HOWTOQUEST1 = "/htq"
SLASH_HOWTOQUEST2 = "/howtoquest"
SlashCmdList.HOWTOQUEST = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local t = T()
    if not t then return end
    if msg == "rundreise" or msg == "tour" then t:Start("turnin")
    elseif msg == "levelplan" or msg == "lp" or msg == "zone" then t:Start("zone")
    elseif msg == "quests" or msg == "meine" or msg == "log" then t:Start("log")
    elseif msg == "hier" or msg == "gebiet" then t:Start("logzone")
    elseif msg == "beste" or msg == "best" then t:Start("best")
    elseif msg == "senden" or msg == "send" then t:Broadcast()
    elseif msg == "verlauf" or msg:match("^verlauf %d$") then
        local n = tonumber(msg:match("%d"))
        local hist = t:History()
        if n then t:RestoreHistory(n) return end
        if #hist == 0 then ns.Print("noch keine Reise im Verlauf.") return end
        ns.Print("Letzte Reisen (|cffffd100/htq verlauf 1|r usw. nimmt sie wieder auf):")
        for i, e in ipairs(hist) do print(("   %d. %s (%s, %d Stopps)"):format(i, e.label or "?", e.at or "", e.n or 0)) end
    elseif msg:match("^dungeon") then
        local q = msg:match("^dungeon%s+(.+)$")
        local list = t.DungeonList and t.DungeonList()
        if not list then ns.Print("Dungeon Journal fehlt.") return end
        if not q then
            ns.Print("Dungeons für deine Stufe:")
            for _, dg in ipairs(list) do print("   " .. dg.name .. " (" .. (dg.level or "?") .. ")") end
            ns.Print("|cffffd100/htq dungeon Name|r (Teil des Namens reicht) startet die Vorbereitung.")
            return
        end
        local f = t.FDJ and t.FDJ()
        for _, key in ipairs((f and f.ORDER) or {}) do
            if key:lower():find(q, 1, true) or t.DungeonName(key):lower():find(q, 1, true) then t:StartDungeon(key) return end
        end
        ns.Print("Kein Dungeon gefunden zu „" .. q .. "“.")
    elseif msg == "abzeichen" or msg == "karte" then
        ns.db.mapBadges = (ns.db.mapBadges == false)
        ns.Print("Quest-Zahlen auf der Kontinentkarte: " .. (ns.db.mapBadges ~= false and "an" or "aus"))
        if ns.ZoneBadges then ns.ZoneBadges.Refresh() end
    elseif msg == "gemeinsam" or msg == "gruppe" then if ns.Group then ns.Group:Toggle() end
    elseif msg == "teilen" then if ns.Group then ns.Group:ToggleAutoShare() end
    elseif msg == "neu" then t:Start()
    elseif msg == "stop" or msg == "aus" then t:Stop()
    elseif msg == "pfeil" then t:ToggleArrow()
    elseif msg == "bericht" then t:Report()
    elseif msg == "aufraeumen" or msg == "aufräumen" or msg == "clean" then _G.HowToQuest.Cleanup()
    elseif msg == "gegenstaende zurueck" or msg == "gegenstände zurück" then
        ns.db.questItemsKeep = nil
        ns.Print("Behalten-Liste der Questgegenstände geleert.")
    elseif msg == "gegenstaende" or msg == "gegenstände" or msg == "items" then if ns.QuestItems then ns.QuestItems:Toggle() end
    elseif msg == "knopf" then
        local db = t:DB()
        local shown = btn and btn:IsShown()
        db.button = not shown
        mod:UpdateButton()
    elseif msg == "reset" then
        local db = t:DB()
        db.point, db.arrowPoint, db.buttonPoint = nil, nil, nil
        local f = _G.HowToQuestTracker
        if f then f:ClearAllPoints(); f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -60, -260) end
        f = _G.HowToQuestArrow
        if f then f:ClearAllPoints(); f:SetPoint("TOP", UIParent, "TOP", 0, -110) end
        if btn then btn:ClearAllPoints(); btn:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -60, -220) end
        ns.Print("Fenster, Pfeil und Knopf zurückgesetzt.")
    else
        ns.Print("Befehle: /htq rundreise · levelplan · neu · stop · aufraeumen · gegenstaende · pfeil · bericht · knopf · reset")
    end
end
