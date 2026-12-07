-- Mondhain – Optionen (/mh, Linksklick auf den Menüknopf)
--
-- Erster Blick: eine Bildübersicht („Wohin willst du?“). Jede Kachel ist ein
-- Bereich. Ein Klick öffnet nur die Einstellungen dieses Bereichs – mit einem
-- Satz Erklärung und einem Zurück-Knopf. Wie Türen im Hain: erst den Weg
-- wählen, dann eintreten.

local _, ns = ...
local mod = ns.NewModule("Options")

local WHITE = "Interface\\Buttons\\WHITE8x8"
local ORANGE = { 1, 0.49, 0.04 }
local W = 724           -- Breite des Fensters
local COL_W = 560       -- Breite der Einstellungen auf einer Seite
local PAGE_X = 70       -- linker Rand der Einstellungen
local RELOAD = " |cff888888(nach /reload)|r"

local panel, home, current
local pages = {}

---------------------------------------------------------------------------
-- Bausteine für die Seiten
---------------------------------------------------------------------------
local function newPage()
    local p = CreateFrame("Frame", nil, panel)
    p:SetAllPoints()
    p.refreshers = {}
    p:Hide()
    return p
end

-- xoff: für zweispaltige Listen (zweite Spalte = COL_W / 2)
local function checkbox(p, y, label, get, set, xoff)
    local c = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    c:SetSize(26, 26)
    c:SetPoint("TOPLEFT", PAGE_X + (xoff or 0), y)
    local t = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("LEFT", c, "RIGHT", 6, 0)
    t:SetWidth(xoff and (COL_W / 2 - 40) or (COL_W - 40))
    t:SetJustifyH("LEFT")
    t:SetText(label)
    c:SetScript("OnClick", function(self)
        if set(self:GetChecked()) == false then self:SetChecked(get()) end
    end)
    p.refreshers[#p.refreshers + 1] = function() c:SetChecked(get()) end
    return y - 30
end

local function stepper(p, y, label, get, set, min, max, step)
    step = step or 1
    local t = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("TOPLEFT", PAGE_X + 6, y - 4)
    t:SetText(label)
    local plusB = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    plusB:SetSize(26, 22)
    plusB:SetPoint("TOPLEFT", PAGE_X + COL_W - 60, y)
    plusB:SetText("+")
    local value = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    value:SetPoint("RIGHT", plusB, "LEFT", -8, 0)
    value:SetWidth(34)
    local minusB = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    minusB:SetSize(26, 22)
    minusB:SetPoint("RIGHT", value, "LEFT", -8, 0)
    minusB:SetText("-")
    local function refresh() value:SetText(tostring(get() or "?")) end
    local function change(d)
        local n = (get() or min) + d
        if n < min or n > max then return end
        set(n)
        refresh()
    end
    minusB:SetScript("OnClick", function() change(-step) end)
    plusB:SetScript("OnClick", function() change(step) end)
    p.refreshers[#p.refreshers + 1] = refresh
    return y - 30
end

local function button(p, y, label, onClick)
    local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    b:SetSize(260, 26)
    b:SetPoint("TOPLEFT", PAGE_X + 4, y)
    b:SetText(label)
    b:SetScript("OnClick", onClick)
    return y - 34
end

local function heading(p, y, text)
    local t = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOPLEFT", PAGE_X, y)
    t:SetText(text)
    t:SetTextColor(unpack(ORANGE))
    return y - 22
end

-- Kopf einer Seite: Zurück, Bild, Titel, ein Satz Erklärung
local function pageHeader(p, icon, title, text)
    local back = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    back:SetSize(90, 24)
    back:SetPoint("TOPLEFT", 14, -14)
    back:SetText("< Zurück")
    back:SetScript("OnClick", function() mod:ShowHome() end)

    local ic = p:CreateTexture(nil, "ARTWORK")
    ic:SetSize(44, 44)
    ic:SetPoint("TOPLEFT", PAGE_X - 4, -50)
    ic:SetTexture(icon)
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local t = p:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", ic, "TOPRIGHT", 12, -2)
    t:SetText(title)
    t:SetTextColor(unpack(ORANGE))

    local d = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -6)
    d:SetWidth(COL_W - 56)
    d:SetJustifyH("LEFT")
    d:SetText(text)
    d:SetTextColor(0.78, 0.76, 0.70)

    local line = p:CreateTexture(nil, "ARTWORK")
    line:SetTexture(WHITE)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", PAGE_X - 4, -110)
    line:SetWidth(COL_W)
    line:SetVertexColor(1, 0.49, 0.04, 0.35)
    return -124
end

---------------------------------------------------------------------------
-- Die Bereiche
---------------------------------------------------------------------------
local AREAS = {
    {
        key = "bars", title = "Aktionsleisten", icon = "Interface\\Icons\\Ability_Druid_Ravage",
        short = "Tasten in der Mitte, Parkleiste, Wandeltasten",
        build = function(p)
            local adb, bars = ns.db.actionBars, ns.ActionBars
            local y = pageHeader(p, "Interface\\Icons\\Ability_Druid_Ravage", "Aktionsleisten",
                "Wie viele Tasten jede Leiste hat. Leiste 1 wechselt immer mit der Gestalt, in den anderen kannst du einzelne Tasten zu Wandeltasten machen.")
            local function count(label, key)
                y = stepper(p, y, label, function() return adb.counts[key] end, function(n)
                    if adb.enabled and bars then bars:SetCount(key, n) else adb.counts[key] = n end
                end, 1, 12)
            end
            y = heading(p, y, "Tasten je Leiste")
            count("Leiste 1 (wechselt mit der Gestalt)", "bar1")
            count("Leiste 2", "bar2")
            count("Leiste 3", "bar3")
            count("Parkleiste (über dem Chat)", "park")
            y = y - 6
            y = heading(p, y, "Mehr")
            y = checkbox(p, y, "Parkleiste anzeigen", function() return adb.park.enabled end, function(v)
                if not adb.enabled then adb.park.enabled = v and true or false return end
                return bars:SetBarEnabled("park", v and true or false)
            end)
            y = checkbox(p, y, "Blizzards eigene Leisten ausblenden" .. RELOAD,
                function() return adb.hideBlizzard end, function(v) adb.hideBlizzard = v and true or false end)
            y = button(p, y, "Wandeltasten festlegen", function()
                panel:Hide()
                if bars then bars:SetWandelMode(true) end
            end)
            y = button(p, y, "Mouseover-Zauber festlegen", function()
                panel:Hide()
                if bars then bars:SetMouseoverMode(true) end
            end)

            -- Wie Wandeltasten aussehen
            local look = adb.wandelLook
            local function repaint() if bars and adb.enabled then bars:RepaintWandel() end end
            y = y - 4
            y = heading(p, y, "Wandeltasten kennzeichnen")
            local markBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            markBtn:SetSize(260, 26)
            markBtn:SetPoint("TOPLEFT", PAGE_X + 4, y)
            local function markText()
                local label = "Rahmen"
                for _, m in ipairs(bars.MARKS) do if m.key == look.mark then label = m.label end end
                markBtn:SetText("Markierung: " .. label)
            end
            markBtn:SetScript("OnClick", function()
                local list, idx = bars.MARKS, 1
                for i, m in ipairs(list) do if m.key == look.mark then idx = i end end
                look.mark = list[idx % #list + 1].key
                markText()
                repaint()
            end)
            p.refreshers[#p.refreshers + 1] = markText
            y = y - 34
            y = stepper(p, y, "Dicke (Pixel)", function() return look.thickness end,
                function(n) look.thickness = n; repaint() end, 1, 4)
            y = checkbox(p, y, "Beim Gestaltwechsel aufleuchten", function() return look.flash end,
                function(v) look.flash = v and true or false end)
            y = stepper(p, y, "Aufleuchten: Helligkeit (%)", function() return look.flashAlpha end,
                function(n) look.flashAlpha = n end, 20, 100, 5)
            y = stepper(p, y, "Aufleuchten: Dauer (Zehntelsekunden)", function() return look.flashTime end,
                function(n) look.flashTime = n end, 3, 20)
            y = button(p, y, "Aufleuchten ausprobieren", function()
                if bars and adb.enabled then bars:PreviewFlash() end
            end)
            y = y - 4
            y = heading(p, y, "Tastenkürzel")
            y = checkbox(p, y, "Tastenkürzel auf den Tasten zeigen" .. RELOAD,
                function() return adb.hotkeys ~= false end, function(v) adb.hotkeys = v and true or false end)
            y = stepper(p, y, "Schriftgröße der Kürzel" .. RELOAD, function() return adb.hotkeySize or 9 end,
                function(n) adb.hotkeySize = n end, 7, 14)
            return y
        end,
    },
    {
        key = "center", title = "Mitte", icon = "Interface\\Icons\\Spell_Nature_ProtectionformNature",
        short = "Grund hinter den Leisten, Schwung und Zauber, EP",
        build = function(p)
            local c = ns.db.centerBlock
            local y = pageHeader(p, "Interface\\Icons\\Spell_Nature_ProtectionformNature", "Mitte",
                "Ein ruhiger, dunkler Grund fasst die drei Leisten zu einem Block zusammen. Schwung- und Zauberleiste sitzen direkt darüber.")
            y = checkbox(p, y, "Grund hinter den Leisten" .. RELOAD, function() return c.enabled end,
                function(v) c.enabled = v and true or false end)
            y = stepper(p, y, "Deckkraft des Grunds (%)", function() return c.alpha end,
                function(n) if ns.CenterBlock and ns.CenterBlock.SetAlpha and ns.db.centerBlock.enabled then
                    ns.CenterBlock:SetAlpha(n) else c.alpha = n end end, 0, 100, 5)
            y = checkbox(p, y, "Wurzel um den Block" .. RELOAD, function() return c.wrap end,
                function(v) c.wrap = v and true or false end)
            y = y - 6
            y = heading(p, y, "Schwung und Zauber")
            y = checkbox(p, y, "Direkt über den Leisten stapeln", function() return c.stack end,
                function(v) c.stack = v and true or false end)
            y = checkbox(p, y, "So breit wie die Leisten" .. RELOAD, function() return c.matchWidth end,
                function(v) c.matchWidth = v and true or false end)
            y = checkbox(p, y, "Schwungtimer nur im Kampf", function() return c.swingCombatOnly end,
                function(v) c.swingCombatOnly = v and true or false end)
            y = button(p, y, "Alle wieder an den Block hängen", function()
                for _, k in ipairs({ "swingMain", "cast", "swingOff", "swingRanged" }) do
                    if ns.db.blizz[k] then ns.db.blizz[k].free = nil end
                end
                c.stack = true
            end)
            y = y - 6
            y = heading(p, y, "Erfahrung")
            y = checkbox(p, y, "EP-Balken unten im Grund" .. RELOAD, function() return c.xp end,
                function(v) c.xp = v and true or false end)
            return y
        end,
    },
    {
        key = "forms", title = "Gestalten", icon = "Interface\\Icons\\Ability_Racial_BearForm",
        short = "Gestalten, Auren, Haltungen",
        build = function(p)
            local y = pageHeader(p, "Interface\\Icons\\Ability_Racial_BearForm", "Gestalten",
                "Die kleine Leiste mit deinen Gestalten (Druide), Auren (Paladin) oder Haltungen. Die aktive leuchtet. Sie sitzt unten mittig in der rechten Tafel; verschiebst du sie selbst, bleibt sie dort.")
            y = checkbox(p, y, "Gestaltleiste anzeigen" .. RELOAD,
                function() return ns.db.stanceBar.enabled end, function(v) ns.db.stanceBar.enabled = v and true or false end)
            y = checkbox(p, y, "Reisegestalt-Taste nimmt im Wasser die Wassergestalt",
                function() return ns.db.stanceBar.smartTravel ~= false end,
                function(v)
                    ns.db.stanceBar.smartTravel = v and true or false
                    if ns.StanceBar and ns.StanceBar.Rebuild then ns.StanceBar:Rebuild() end
                end)
            y = checkbox(p, y, "Alten Gestalt-Balken zusätzlich zeigen" .. RELOAD,
                function() return ns.db.formIndicator.enabled end, function(v) ns.db.formIndicator.enabled = v and true or false end)
            y = button(p, y, "Zurück an ihren Platz (rechte Tafel, unten mittig)", function()
                if ns.StanceBar then ns.StanceBar:BackToBoard() end
            end)
            return y
        end,
    },
    {
        key = "items", title = "Vorratsleiste", icon = "Interface\\Icons\\INV_Potion_54",
        short = "Deine eigene Leiste mit Tränken, Steinen, Essen",
        build = function(p)
            local idb = ns.db.itemBar
            local IB = ns.ItemBar
            local function rebuild() if IB then IB:Rebuild() end end
            local y = pageHeader(p, "Interface\\Icons\\INV_Potion_54", "Vorratsleiste",
                "Du bestimmst, was hineinkommt. Ist etwas aufgebraucht, bleibt das Fach grau stehen, bis du wieder welche hast.")

            -- Eintragen: Item-ID, Name oder Shift-Klick auf einen Gegenstand
            y = heading(p, y, "Gegenstand hinzufügen")
            local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
            box:SetSize(250, 24)
            box:SetPoint("TOPLEFT", PAGE_X + 10, y)
            box:SetAutoFocus(false)
            local hint = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            hint:SetPoint("LEFT", box, "LEFT", 4, 0)
            hint:SetText("Item-ID, Name oder Shift-Klick")
            local add = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            add:SetSize(110, 24)
            add:SetPoint("LEFT", box, "RIGHT", 10, 0)
            add:SetText("Hinzufügen")
            local msg = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            msg:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -4, -6)
            msg:SetWidth(COL_W - 20)
            msg:SetJustifyH("LEFT")

            local grid -- unten
            local function doAdd()
                local ok, res = IB:AddItem(box:GetText())
                if ok then
                    msg:SetText("|cff59e659Hinzugefügt:|r " .. (IB:ItemName(res) or ("Item " .. res)))
                    box:SetText("")
                else
                    msg:SetText("|cffff7777" .. res .. "|r")
                end
                box:ClearFocus()
                if grid then grid.refresh() end
            end
            add:SetScript("OnClick", doAdd)
            box:SetScript("OnEnterPressed", doAdd)
            box:SetScript("OnEscapePressed", box.ClearFocus)
            box:SetScript("OnTextChanged", function(self) hint:SetShown(self:GetText() == "") end)
            -- Shift-Klick auf einen Gegenstand, während das Feld aktiv ist
            local function takeLink(link)
                if box:HasFocus() and type(link) == "string" and link:find("item:") then box:SetText(link) end
            end
            if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", takeLink) end
            if HandleModifiedItemClick then hooksecurefunc("HandleModifiedItemClick", takeLink) end
            y = y - 52

            -- Was schon drin ist (Klick = entfernen)
            y = heading(p, y, "In deiner Leiste  |cff888888(Klick auf ein Fach: entfernen)|r")
            local ICON, PER_ROW, ROWS = 36, 12, 2
            grid = CreateFrame("Frame", nil, p)
            grid:SetPoint("TOPLEFT", PAGE_X + 6, y)
            grid:SetSize(PER_ROW * (ICON + 6), ROWS * (ICON + 6))
            grid.cells = {}
            local empty = grid:CreateFontString(nil, "OVERLAY", "GameFontDisable")
            empty:SetPoint("TOPLEFT", 2, -10)
            empty:SetText("Noch leer – trag oben etwas ein.")
            grid.refresh = function()
                local list = IB:GetPinnedList()
                empty:SetShown(#list == 0)
                for i = 1, PER_ROW * ROWS do
                    local c = grid.cells[i]
                    local id = list[i]
                    if id and not c then
                        c = CreateFrame("Button", nil, grid)
                        ns.SkinButton(c, ICON)
                        c:SetPoint("TOPLEFT", ((i - 1) % PER_ROW) * (ICON + 6), -math.floor((i - 1) / PER_ROW) * (ICON + 6))
                        c:SetScript("OnClick", function(self) IB:RemoveItem(self.itemID); grid.refresh() end)
                        c:SetScript("OnEnter", function(self)
                            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                            GameTooltip:SetItemByID(self.itemID)
                            GameTooltip:AddLine("Klick: aus der Leiste nehmen", 1, 0.5, 0.5)
                            GameTooltip:Show()
                        end)
                        c:SetScript("OnLeave", GameTooltip_Hide)
                        grid.cells[i] = c
                    end
                    if c then
                        c.itemID = id
                        if id then
                            c.icon:SetTexture(C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or select(5, C_Item.GetItemInfoInstant(id)))
                            c:Show()
                        else
                            c:Hide()
                        end
                    end
                end
            end
            p.refreshers[#p.refreshers + 1] = grid.refresh
            y = y - ROWS * (ICON + 6) - 8

            -- Optional: automatisch aus den Taschen auffüllen (zweispaltig)
            y = heading(p, y, "Zusätzlich automatisch auffüllen  |cff888888(optional)|r")
            local half = COL_W / 2
            local i = 0
            local rowY = y
            for _, c in ipairs(IB.CATS) do
                if c.key ~= "pinned" then
                    local col = i % 2
                    if col == 0 and i > 0 then rowY = rowY - 28 end
                    checkbox(p, rowY, c.label, function() return idb.cats[c.key] end, function(v)
                        if InCombatLockdown() then return false end
                        idb.cats[c.key] = v and true or false
                        rebuild()
                    end, col * half)
                    i = i + 1
                end
            end
            y = rowY - 34

            y = heading(p, y, "Aussehen")
            y = checkbox(p, y, "Senkrecht (4 übereinander, dann nächste Spalte)", function() return idb.vertical end, function(v)
                if InCombatLockdown() then return false end
                idb.vertical = v and true or false
                rebuild()
            end)
            y = checkbox(p, y, "Item-ID im Tooltip zeigen", function() return idb.showID end,
                function(v) idb.showID = v and true or false end)
            y = stepper(p, y, "Höchstens so viele Fächer (4 je Reihe)", function() return math.min(idb.max or 12, 12) end, function(n)
                if InCombatLockdown() then return end
                idb.max = n
                rebuild()
            end, 1, 12)
            return y
        end,
    },
    {
        key = "map", title = "Karte", icon = "Interface\\Icons\\INV_Misc_Map_01",
        short = "Größe der Karte, Addon-Knöpfe daneben",
        build = function(p)
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Map_01", "Karte",
                "Die eckige Minikarte unten links. Oben links die Lupe (Kräutersuche usw.), unten links der Beutel mit deinen Addons.")
            y = stepper(p, y, "Größe der Karte", function() return ns.db.minimapFrame.size end, function(n)
                if ns.Minimap then ns.Minimap:SetSize(n) else ns.db.minimapFrame.size = n end
            end, 120, 320, 10)
            y = checkbox(p, y, "Addon-Beutel unten links in der Karte" .. RELOAD,
                function() return ns.db.buttonBag.enabled end, function(v) ns.db.buttonBag.enabled = v and true or false end)
            y = checkbox(p, y, "Einzelne runde Addon-Knöpfe verstecken" .. RELOAD,
                function() return ns.db.buttonBag.hideButtons end, function(v) ns.db.buttonBag.hideButtons = v and true or false end)
            y = checkbox(p, y, "Tafeln links und rechts der Karte" .. RELOAD,
                function() return ns.db.minimapFrame.boards end, function(v) ns.db.minimapFrame.boards = v and true or false end)
            y = stepper(p, y, "Breite der Tafeln" .. RELOAD, function() return ns.db.minimapFrame.boardWidth end,
                function(n) ns.db.minimapFrame.boardWidth = n end, 80, 300, 10)
            y = button(p, y, "Tafeln zurück an ihren Platz", function()
                ns.db.minimapFrame.boardLeft = {}
                ns.db.minimapFrame.boardRight = {}
                ReloadUI()
            end)
            y = checkbox(p, y, "Eckige Mondhain-Karte benutzen" .. RELOAD,
                function() return ns.db.minimapFrame.enabled end, function(v) ns.db.minimapFrame.enabled = v and true or false end)
            return y
        end,
    },
    {
        key = "chat", title = "Chat", icon = "Interface\\Icons\\INV_Misc_Note_01",
        short = "Größe und Reiter",
        build = function(p)
            local cdb = ns.db.chat
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Note_01", "Chat",
                "Der schlanke Chat ohne Kasten. Er wächst nach oben und nach rechts, die Ecke links unten bleibt stehen.")
            y = stepper(p, y, "Breite", function() return cdb.width end,
                function(n) if ns.Chat then ns.Chat:SetSize(n, nil) else cdb.width = n end end, 200, 800, 10)
            y = stepper(p, y, "Höhe", function() return cdb.height end,
                function(n) if ns.Chat then ns.Chat:SetSize(nil, n) else cdb.height = n end end, 80, 500, 10)
            y = stepper(p, y, "Hintergrund (Deckkraft in %)", function() return cdb.bgAlpha end,
                function(n)
                    cdb.bgAlpha = n
                    if ns.Chat then ns.Chat:UpdateBackground() end
                end, 0, 90, 5)
            local colorBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            colorBtn:SetSize(260, 26)
            colorBtn:SetPoint("TOPLEFT", PAGE_X + 4, y)
            local function colorText() colorBtn:SetText("Farbe: " .. (ns.Chat and ns.Chat:ColorLabel() or "Schwarz")) end
            colorBtn:SetScript("OnClick", function()
                if ns.Chat then ns.Chat:NextColor() end
                colorText()
            end)
            p.refreshers[#p.refreshers + 1] = colorText
            y = y - 34
            y = button(p, y, "Reiter neu einrichten", function()
                if ns.Chat then ns.Chat:SetupTabs() end
            end)
            y = checkbox(p, y, "Schlanken Chat benutzen" .. RELOAD,
                function() return cdb.enabled end, function(v) cdb.enabled = v and true or false end)
            return y
        end,
    },
    {
        key = "quests", title = "Quests", icon = "Interface\\Icons\\INV_Misc_Book_09",
        short = "Questtracker unten rechts",
        build = function(p)
            local qdb = ns.db.questTracker
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Book_09", "Quests",
                "Der Questtracker unten rechts. Größe änderst du an der Ecke unten rechts, Zone und Sortierung oben links im Tracker.")
            y = checkbox(p, y, "Blizzards Questtracker ausblenden" .. RELOAD,
                function() return qdb.hideBlizzard end, function(v) qdb.hideBlizzard = v and true or false end)
            y = checkbox(p, y, "Alle Quests zeigen, nach Gebiet gruppiert (wie bei Questie)",
                function() return qdb.showAll end, function(v)
                    qdb.showAll = v and true or false
                    if ns.QuestTracker and ns.QuestTracker.Refresh then ns.QuestTracker:Refresh() end
                end)
            y = checkbox(p, y, "Questies eigene Questliste ausblenden",
                function() return qdb.hideQuestieTracker ~= false end, function(v) qdb.hideQuestieTracker = v and true or false end)
            return y
        end,
    },
    {
        key = "layout", title = "Anordnung", icon = "Interface\\Icons\\INV_Misc_Wrench_01",
        short = "Alles verschieben, Grundaufstellung",
        build = function(p)
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Wrench_01", "Anordnung",
                "Alles an seinen Platz ziehen. Mausrad über einem Teil macht es größer oder kleiner.")
            y = button(p, y, "Verschieben & Größe", function()
                panel:Hide()
                ns.SetUnlocked(true)
            end)
            y = button(p, y, "Grundaufstellung (lädt neu)", function()
                if InCombatLockdown() then ns.Print("Im Kampf nicht möglich.") return end
                ns.ApplyDefaultLayout()
                ReloadUI()
            end)
            y = y - 6
            y = checkbox(p, y, "Mikromenü, Taschen, Erfahrung usw. mit verwalten" .. RELOAD,
                function() return ns.db.manageBlizz end, function(v) ns.db.manageBlizz = v and true or false end)
            y = checkbox(p, y, "Holzrahmen um die Fenster", function() return ns.db.woodFrames ~= false end,
                function(v) ns.db.woodFrames = v and true or false; ns.SetWoodShown(ns.db.woodFrames) end)
            y = checkbox(p, y, "IDs im Tooltip (Zauber, Stärkungen, Gegenstände)",
                function() return ns.db.tooltip.ids ~= false end, function(v) ns.db.tooltip.ids = v and true or false end)
            y = checkbox(p, y, "Menüknopf unten rechts" .. RELOAD,
                function() return ns.db.menuButton.enabled end, function(v) ns.db.menuButton.enabled = v and true or false end)
            y = checkbox(p, y, "Händlerliste mit Suche und Filter (statt Seiten)" .. RELOAD,
                function() return ns.db.merchant.enabled end, function(v) ns.db.merchant.enabled = v and true or false end)
            return y
        end,
    },
    {
        key = "units", title = "Einheiten", icon = "Interface\\Icons\\Ability_Hunter_SniperShot",
        short = "Spieler, Ziel, Ziel des Ziels, Fokus",
        build = function(p)
            local u = ns.db.unitFrames
            local y = pageHeader(p, "Interface\\Icons\\Ability_Hunter_SniperShot", "Einheiten",
                "Spieler links und Ziel rechts neben den Leisten. Verschieben geht wie bei allem anderen über „Verschieben & Größe“.")
            y = checkbox(p, y, "Ziel spiegelgleich zum Spieler (gleiche Höhe)",
                function() return u.mirror ~= false end, function(v)
                    u.mirror = v and true or false
                    if v and ns.UnitFrames then ns.UnitFrames:Mirror("player", "target") end
                end)
            y = y - 6
            y = heading(p, y, "Porträts")
            y = checkbox(p, y, "Porträt beim Spieler" .. RELOAD,
                function() return u.player.portrait end, function(v) u.player.portrait = v and true or false end)
            y = checkbox(p, y, "Porträt beim Ziel" .. RELOAD,
                function() return u.target.portrait end, function(v) u.target.portrait = v and true or false end)
            y = y - 6
            y = heading(p, y, "Aussehen  |cff888888(wirkt sofort)|r")
            local l = u.look
            local function apply() if ns.UnitFrames then ns.UnitFrames:ApplyLook() end end
            y = stepper(p, y, "Farbstärke der Balken (%)", function() return l.colorPct end,
                function(n) l.colorPct = n; apply() end, 20, 100, 5)
            y = stepper(p, y, "Hintergrund hinter den Balken (%)", function() return l.barBgAlpha end,
                function(n) l.barBgAlpha = n; apply() end, 0, 100, 5)
            y = stepper(p, y, "Hintergrund des Fensters (%)", function() return l.frameAlpha end,
                function(n) l.frameAlpha = n; apply() end, 0, 100, 5)
            y = stepper(p, y, "Schriftgröße", function() return l.fontSize end,
                function(n) l.fontSize = n; apply() end, 9, 18)
            y = checkbox(p, y, "Dunkle Kontur um die Schrift", function() return l.outline end,
                function(v) l.outline = v and true or false; apply() end)
            y = y - 6
            y = heading(p, y, "Auren am Ziel  |cff888888(wirkt sofort)|r")
            local ta = u.targetAuras
            local function applyA() if ns.UnitFrames and ns.UnitFrames.RefreshAuras then ns.UnitFrames:RefreshAuras() end end
            y = checkbox(p, y, "Blizzards Symbole übernehmen (aktualisieren sich auch im Kampf)",
                function() return ta.blizzard ~= false end, function(v) ta.blizzard = v and true or false; applyA() end)
            y = stepper(p, y, "Größe der Stärkungen (Pixel)", function() return ta.size or 22 end,
                function(n) ta.size = n; applyA() end, 12, 48, 2)
            y = stepper(p, y, "Größe meiner Schwächungen (Pixel)" .. RELOAD, function() return ta.mineSize or 30 end,
                function(n) ta.mineSize = n end, 16, 48, 2)
            y = stepper(p, y, "Größe fremder Schwächungen (Pixel)" .. RELOAD, function() return ta.otherSize or 22 end,
                function(n) ta.otherSize = n end, 12, 40, 2)
            y = stepper(p, y, "Höchstens so viele Symbole", function() return ta.max or 16 end,
                function(n) ta.max = n; applyA() end, 4, 32, 1)
            y = checkbox(p, y, "Schwächungen zeigen", function() return ta.debuffs ~= false end,
                function(v) ta.debuffs = v and true or false; applyA() end)
            y = checkbox(p, y, "  nur meine eigenen (im Kampf entscheidet Blizzard)", function() return ta.onlyMine end,
                function(v) ta.onlyMine = v and true or false; applyA() end)
            y = checkbox(p, y, "Stärkungen zeigen", function() return ta.buffs ~= false end,
                function(v) ta.buffs = v and true or false; applyA() end)
            y = checkbox(p, y, "  bei Gegnern nur bannbare (Magie)", function() return ta.enemyDispel end,
                function(v) ta.enemyDispel = v and true or false; applyA() end)
            y = y - 6
            y = heading(p, y, "Reichweite")
            ns.db.range = ns.db.range or {}
            local rg = ns.db.range
            y = checkbox(p, y, "Außer Reichweite blass (Ziel, Fokus, Ziel des Ziels, Begleiter) – /reload",
                function() return rg.enabled ~= false end, function(v) rg.enabled = v and true or false end)
            y = checkbox(p, y, "Entfernung am Zielfenster anzeigen („≤ 30 m“)",
                function() return rg.text == true end, function(v) rg.text = v and true or false end)
            y = heading(p, y, "Weitere Fenster")
            y = checkbox(p, y, "Ziel des Ziels" .. RELOAD,
                function() return u.targettarget.enabled end, function(v) u.targettarget.enabled = v and true or false end)
            y = checkbox(p, y, "Fokus" .. RELOAD,
                function() return u.focus.enabled end, function(v) u.focus.enabled = v and true or false end)
            y = checkbox(p, y, "Begleiter" .. RELOAD,
                function() return u.pet.enabled end, function(v) u.pet.enabled = v and true or false end)
            y = y - 6
            y = heading(p, y, "Mehr")
            y = checkbox(p, y, "PvP-Wappen am Rahmen, wenn jemand PvP-markiert ist",
                function() return u.pvpIcon ~= false end,
                function(v) u.pvpIcon = v and true or false; if ns.UnitFrames and ns.UnitFrames.RefreshPvP then ns.UnitFrames:RefreshPvP() end end)
            y = checkbox(p, y, "Blizzards eigene Spieler-/Zielfenster ausblenden" .. RELOAD,
                function() return u.hideBlizzard end, function(v) u.hideBlizzard = v and true or false end)
            y = checkbox(p, y, "Mondhain-Einheitenfenster benutzen" .. RELOAD,
                function() return u.enabled end, function(v) u.enabled = v and true or false end)
            y = checkbox(p, y, "Klick ins Leere hebt das Ziel auf (statt Esc)",
                function() return ns.db.deselectOnClick ~= false end,
                function(v) ns.db.deselectOnClick = v and true or false; pcall(ns.ApplyDeselect) end)
            y = checkbox(p, y, "Rote Spam-Fehler ausblenden (nicht genug Energie, noch nicht bereit …)",
                function() return ns.db.hideSpamErrors ~= false end,
                function(v) ns.db.hideSpamErrors = v and true or false; pcall(ns.ApplyErrorFilter) end)
            return y
        end,
    },
    {
        key = "group", title = "Gruppe", icon = "Interface\\Icons\\Spell_Nature_Rejuvenation",
        short = "Gruppen- und Schlachtzugsrahmen, Klickzauber",
        build = function(p)
            local g = ns.db.groupFrames
            local G = ns.GroupFrames
            local y = pageHeader(p, "Interface\\Icons\\Spell_Nature_Rejuvenation", "Gruppe",
                "Linksklick auf einen Rahmen visiert an. Was die anderen Maustasten wirken, legst du hier fest.")
            y = checkbox(p, y, "Auch allein anzeigen (zum Einrichten)", function() return g.showSolo end,
                function(v) if G then return G:SetShowSolo(v and true or false) end end)
            -- Testmodus: ausgedachte Mitglieder
            local function testBtn(kind, label, xoff)
                local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
                b:SetSize(200, 26)
                b:SetPoint("TOPLEFT", PAGE_X + 4 + xoff, y)
                local function txt() b:SetText((G:IsTest(kind) and "Test aus: " or "Test an: ") .. label) end
                b:SetScript("OnClick", function()
                    if InCombatLockdown() then return end
                    G:SetTest(kind, not G:IsTest(kind))
                    txt()
                end)
                p.refreshers[#p.refreshers + 1] = txt
            end
            testBtn("party", "Gruppe", 0)
            testBtn("raid", "Schlachtzug", 210)
            y = y - 34
            y = y - 4
            y = heading(p, y, "Klickzauber  |cff888888(Zauber aus dem Zauberbuch aufs Feld ziehen oder Namen tippen)|r")
            for _, row in ipairs(G.CLICK_ROWS) do
                local t = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                t:SetPoint("TOPLEFT", PAGE_X + 6, y - 5)
                t:SetText(row.label)
                local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
                box:SetSize(250, 22)
                box:SetPoint("TOPLEFT", PAGE_X + 200, y)
                box:SetAutoFocus(false)
                local function save()
                    local txt = (box:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
                    g.clicks[row.key] = (txt ~= "") and txt or nil
                end
                local function takeSpell()
                    local kind, a, b, spellID = GetCursorInfo()
                    if kind ~= "spell" then return end
                    local name = spellID and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
                    if not name and a and C_SpellBook and C_SpellBook.GetSpellBookItemName then
                        name = C_SpellBook.GetSpellBookItemName(a, b)
                    end
                    if not name and a and GetSpellBookItemName then name = GetSpellBookItemName(a, b) end
                    ClearCursor()
                    if name then box:SetText(name); save() end
                end
                box:SetScript("OnReceiveDrag", takeSpell)
                box:HookScript("OnMouseDown", takeSpell)
                box:SetScript("OnEnterPressed", function(self) save(); self:ClearFocus() end)
                box:SetScript("OnEditFocusLost", save)
                box:SetScript("OnEscapePressed", box.ClearFocus)
                p.refreshers[#p.refreshers + 1] = function() box:SetText(g.clicks[row.key] or "") end
                y = y - 26
            end
            y = y - 4
            y = button(p, y, "Übernehmen (lädt neu)", function()
                if InCombatLockdown() then ns.Print("Im Kampf nicht möglich.") return end
                ReloadUI()
            end)
            y = heading(p, y, "Mehr")
            y = checkbox(p, y, "Blizzards Gruppen-/Schlachtzugsrahmen ausblenden" .. RELOAD,
                function() return g.hideBlizzard end, function(v) g.hideBlizzard = v and true or false end)
            y = checkbox(p, y, "Mondhain-Gruppenfenster benutzen" .. RELOAD,
                function() return g.enabled end, function(v) g.enabled = v and true or false end)
            -- Ben 28.11.: Markierungen und Schlachtgruppen-Steuerung
            local rt = ns.db.raidTools or {}
            ns.db.raidTools = rt
            local function rtApply() if ns.RaidTools and ns.RaidTools.Apply then ns.RaidTools.Apply() end end
            y = heading(p, y, "Markierungen & Steuerung")
            y = checkbox(p, y, "Markierungsleiste (Klick: Ziel, Umschalt+Klick: Boden)", function() return rt.barOn ~= false end,
                function(v) rt.barOn = v and true or false; rtApply() end)
            y = checkbox(p, y, "      auch ohne Gruppe zeigen", function() return rt.barSolo == true end,
                function(v) rt.barSolo = v and true or false; rtApply() end)
            y = checkbox(p, y, "Schlachtgruppen-Steuerung (Lasche oben)", function() return rt.panelOn ~= false end,
                function(v) rt.panelOn = v and true or false; rtApply() end)
            y = stepper(p, y, "Countdown in Sekunden" .. RELOAD, function() return rt.countdown or 10 end,
                function(v) rt.countdown = v end, 3, 30, 1)
            y = checkbox(p, y, "Haupttank-Fenster im Schlachtzug (Tank + Ziel)" .. RELOAD,
                function() return not (ns.db.mainTanks and ns.db.mainTanks.enabled == false) end,
                function(v) ns.db.mainTanks = ns.db.mainTanks or {}; ns.db.mainTanks.enabled = v end)
            return y
        end,
    },
    {
        key = "auras", title = "Stärkungen", icon = "Interface\\Icons\\Spell_Nature_Regeneration",
        short = "Deine Stärkungen und Schwächungen oben rechts",
        build = function(p)
            local a = ns.db.auras
            local function refresh() if ns.PlayerAuras then ns.PlayerAuras:Refresh() end end
            local y = pageHeader(p, "Interface\\Icons\\Spell_Nature_Regeneration", "Stärkungen",
                "Oben rechts: Stärkungen, darunter Schwächungen. Rechtsklick auf eine Stärkung entfernt sie (nur außerhalb des Kampfes).")
            y = stepper(p, y, "Größe der Symbole", function() return a.size end,
                function(n) a.size = n; refresh() end, 16, 64, 2)
            y = stepper(p, y, "Symbole pro Reihe", function() return a.perRow end,
                function(n) a.perRow = n; refresh() end, 4, 20)
            y = checkbox(p, y, "Restzeit unter dem Symbol", function() return a.showTime end,
                function(v) a.showTime = v and true or false; refresh() end)
            local tb = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            tb:SetSize(260, 26)
            tb:SetPoint("TOPLEFT", PAGE_X + 4, y)
            local PA = ns.PlayerAuras
            local function tbText() tb:SetText(PA:IsTest() and "Test aus" or "Test an: je zwei Reihen") end
            tb:SetScript("OnClick", function()
                if InCombatLockdown() then return end
                PA:SetTest(not PA:IsTest())
                tbText()
            end)
            p.refreshers[#p.refreshers + 1] = tbText
            y = y - 34
            y = checkbox(p, y, "Blizzards eigene Stärkungsleiste ausblenden" .. RELOAD,
                function() return a.hideBlizzard end, function(v) a.hideBlizzard = v and true or false end)
            y = checkbox(p, y, "Mondhain-Stärkungen benutzen" .. RELOAD,
                function() return a.enabled end, function(v) a.enabled = v and true or false end)
            -- Ben 04.12.: Buff-Knopf gehört Mondhain (eigenständig, ohne Multibox)
            local BB = ns.BuffButton
            if BB then
                y = y - 8
                y = heading(p, y, "Buff-Knopf")
                y = checkbox(p, y, "Buff-Knopf zeigen", function() return BB:IsShown() end,
                    function(v) return BB:SetShown(v) end)
                y = button(p, y, "Buffs verteilen …", function() BB:TogglePanel() end)
                y = button(p, y, "Buff-Knopf in die Bildmitte holen", function() BB:Center() end)
            end
            return y
        end,
    },
    {
        key = "branch", title = "Ast", icon = "Interface\\Icons\\Ability_Druid_ManaTree",
        short = "Teldrassil-Ast über allem am unteren Rand",
        build = function(p)
            local b = ns.db.branch
            local function refresh() if ns.Branch and ns.Branch.Refresh then ns.Branch:Refresh() end end
            local y = pageHeader(p, "Interface\\Icons\\Ability_Druid_ManaTree", "Ast",
                "Ein durchgehender Ast von links nach rechts legt sich über Chat, Tafeln, Karte, Leisten und Quests. Darunter ist alles Stamm. Spieler und Ziel bleiben draußen.")
            y = checkbox(p, y, "Teldrassil-Ast (ersetzt die Wurzel)" .. RELOAD, function() return b.enabled end,
                function(v) b.enabled = v and true or false end)
            y = stepper(p, y, "Dicke des Asts", function() return b.thickness end,
                function(n) b.thickness = n; refresh() end, 16, 60, 2)
            y = stepper(p, y, "Höhen und Tiefen", function() return b.wave end,
                function(n) b.wave = n; refresh() end, 0, 14, 1)
            y = stepper(p, y, "Deckkraft des Stamms (%)", function() return b.fillAlpha end,
                function(n) b.fillAlpha = n; refresh() end, 0, 100, 5)
            y = stepper(p, y, "Helligkeit der Rinde (%)", function() return b.fillBright end,
                function(n) b.fillBright = n; refresh() end, 30, 130, 5)
            -- Farbstimmung durchschalten
            local palBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            palBtn:SetSize(260, 26)
            palBtn:SetPoint("TOPLEFT", PAGE_X + 4, y)
            local function palText()
                local P = ns.Branch and ns.Branch.PALETTES
                local e = P and P[b.palette or "mahagoni"]
                palBtn:SetText("Farbstimmung: " .. (e and e.label or "Mahagoni"))
            end
            -- Ben 01.12.: Auswahlliste statt Durchklicken
            local function arrow(btn)
                local a = btn:CreateTexture(nil, "OVERLAY")
                a:SetSize(12, 12)
                a:SetPoint("RIGHT", -10, 0)
                a:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
                a:SetRotation(-math.pi / 2)
                btn.ddArrow = a
            end
            arrow(palBtn)
            palBtn:SetScript("OnClick", function(self)
                local order = ns.Branch and ns.Branch.PALETTE_ORDER
                local P = ns.Branch and ns.Branch.PALETTES
                if not (order and P and MenuUtil and MenuUtil.CreateContextMenu) then return end
                MenuUtil.CreateContextMenu(self, function(_, root)
                    root:CreateTitle("Farbstimmung")
                    local gewand
                    for _, k in ipairs(order) do
                        local e = P[k]
                        if e then
                            -- Gewänder (aus Zusatz-Addons) unter eigener Überschrift
                            if e.arch and not gewand then gewand = true; root:CreateDivider(); root:CreateTitle("Gewänder") end
                            root:CreateRadio(e.label or k, function() return (b.palette or "mahagoni") == k end, function()
                                b.palette = k
                                b.palettePicked = true
                                palText()
                                if palBtn.onPick then palBtn.onPick() end
                                refresh()
                            end)
                        end
                    end
                end)
            end)
            p.refreshers[#p.refreshers + 1] = palText
            y = y - 34
            -- Mittelstück des Gewands (z. B. Paladin: Silberne Hand, Hammer, Libram)
            local crestBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            crestBtn:SetSize(260, 26)
            crestBtn:SetPoint("TOPLEFT", PAGE_X + 4, y)
            local function crestList()
                local P = ns.Branch and ns.Branch.PALETTES
                local e = P and P[b.palette or "mahagoni"]
                local a = e and type(e.arch) == "table" and e.arch
                return a and type(a.crests) == "table" and #a.crests > 0 and a.crests or nil
            end
            local function crestText()
                local list = crestList()
                if not list then
                    crestBtn:SetText("Mittelstück: – (nur mit Gewand)")
                    crestBtn:Disable()
                    return
                end
                crestBtn:Enable()
                local cur = list[1]
                for _, c in ipairs(list) do if c.key == b.crest then cur = c end end
                crestBtn:SetText("Mittelstück: " .. (cur.label or cur.key))
            end
            arrow(crestBtn)
            crestBtn:SetScript("OnClick", function(self)
                local list = crestList()
                if not (list and MenuUtil and MenuUtil.CreateContextMenu) then return end
                MenuUtil.CreateContextMenu(self, function(_, root)
                    root:CreateTitle("Mittelstück")
                    for i, c in ipairs(list) do
                        root:CreateRadio(c.label or c.key, function()
                            return b.crest == c.key or (b.crest == nil and i == 1)
                        end, function()
                            b.crest = c.key
                            crestText()
                            refresh()
                        end)
                    end
                end)
            end)
            palBtn.onPick = crestText
            p.refreshers[#p.refreshers + 1] = crestText
            y = y - 34
            y = y - 6
            y = heading(p, y, "Schmuck")
            y = checkbox(p, y, "Schatten und Glanzkante (Tiefe)", function() return b.depth ~= false end,
                function(v) b.depth = v and true or false; refresh() end)
            y = checkbox(p, y, "Ranken mit Schnörkeln", function() return b.tendrils ~= false end,
                function(v) b.tendrils = v and true or false; refresh() end)
            y = checkbox(p, y, "Mondsichel / Mittelstück auf der Krone", function() return b.moon ~= false end,
                function(v) b.moon = v and true or false; refresh() end)
            y = checkbox(p, y, "Erfahrungs-Ast über den Quests (Liane wächst mit den EP)" .. RELOAD,
                function() return b.xpBranch ~= false end, function(v) b.xpBranch = v and true or false end)
            y = checkbox(p, y, "Ruf-Ast darüber (blaue Liane, verfolgte Fraktion)" .. RELOAD,
                function() return b.repBranch ~= false end, function(v) b.repBranch = v and true or false end)
            y = checkbox(p, y, "Zauber-Ast statt Zauberleiste (rechts der Karte)" .. RELOAD,
                function() return b.castBranch ~= false end, function(v) b.castBranch = v and true or false end)
            y = checkbox(p, y, "Efeu-Büschel am Ast", function() return b.leaves ~= false end,
                function(v) b.leaves = v and true or false; refresh() end)
            y = checkbox(p, y, "Irrlichter", function() return b.wisps ~= false end,
                function(v) b.wisps = v and true or false; refresh() end)
            return y
        end,
    },
    {
        key = "root", title = "Wurzel", icon = "Interface\\Icons\\Spell_Nature_StrangleVines",
        short = "Wurzel am Boden, EP-Ranke",
        build = function(p)
            local r = ns.db.root
            local y = pageHeader(p, "Interface\\Icons\\Spell_Nature_StrangleVines", "Wurzel",
                "Die alte Wurzel am unteren Rand. Wirkt nur, wenn der Ast (Seite „Ast“) aus ist.")
            y = stepper(p, y, "Dicke des Strangs" .. RELOAD, function() return r.thickness end,
                function(n) r.thickness = n end, 12, 48, 2)
            y = checkbox(p, y, "Wurzelbogen über die Leisten" .. RELOAD, function() return r.arch end,
                function(v) r.arch = v and true or false end)
            y = stepper(p, y, "Höhe des Bogens" .. RELOAD, function() return r.archHeight end,
                function(n) r.archHeight = n end, 80, 260, 5)
            y = checkbox(p, y, "Wurzelbett auch rechts" .. RELOAD, function() return r.bedRight end,
                function(v) r.bedRight = v and true or false end)
            y = stepper(p, y, "Höhe rechts" .. RELOAD, function() return r.bedHeightRight end,
                function(n) r.bedHeightRight = n end, 80, 400, 10)
            y = checkbox(p, y, "Wurzelbett links hinter Chat und Karte" .. RELOAD, function() return r.bed end,
                function(v) r.bed = v and true or false end)
            y = stepper(p, y, "Höhe des Wurzelbetts" .. RELOAD, function() return r.bedHeight end,
                function(n) r.bedHeight = n end, 100, 400, 10)
            y = checkbox(p, y, "Wurzel um den Questtracker" .. RELOAD, function() return r.questWrap end,
                function(v) r.questWrap = v and true or false end)
            y = checkbox(p, y, "Wurzel um die Tafeln" .. RELOAD, function() return r.wrapBoards end,
                function(v) r.wrapBoards = v and true or false end)
            y = stepper(p, y, "Dicke der Umrankung" .. RELOAD, function() return r.wrapThickness end,
                function(n) r.wrapThickness = n end, 12, 48, 2)
            y = checkbox(p, y, "Knoten um die Kartenecke" .. RELOAD, function() return r.knot end,
                function(v) r.knot = v and true or false end)
            y = checkbox(p, y, "Triebe hinter Spieler und Ziel" .. RELOAD, function() return r.shoots end,
                function(v) r.shoots = v and true or false end)
            y = checkbox(p, y, "EP-Ranke in der Mulde" .. RELOAD, function() return r.xp end,
                function(v) r.xp = v and true or false end)
            y = checkbox(p, y, "Blizzards EP-Balken ausblenden" .. RELOAD, function() return r.hideXPBar end,
                function(v) r.hideXPBar = v and true or false end)
            y = checkbox(p, y, "Wurzel anzeigen" .. RELOAD, function() return r.enabled end,
                function(v) r.enabled = v and true or false end)
            y = button(p, y, "Neu laden", function()
                if InCombatLockdown() then return end
                ReloadUI()
            end)
            return y
        end,
    },
    {
        key = "combat", title = "Kampf", icon = "Interface\\Icons\\Ability_Druid_Rake",
        short = "Anzeige bei Kampfbeginn und -ende",
        build = function(p)
            local c = ns.db.combatAlert
            local CA = ns.CombatAlert
            local y = pageHeader(p, "Interface\\Icons\\Ability_Druid_Rake", "Kampf",
                "Kurze Anzeige mitten im Bild, wenn ein Kampf beginnt oder endet – und gekreuzte Schwerter am Spielerfenster, solange du kämpfst.")
            y = checkbox(p, y, "Anzeige mitten im Bild" .. RELOAD, function() return c.enabled end,
                function(v) c.enabled = v and true or false end)
            y = checkbox(p, y, "Schwerter am Spielerfenster im Kampf", function() return ns.db.unitFrames.combatIcon ~= false end,
                function(v) ns.db.unitFrames.combatIcon = v and true or false end)
            y = checkbox(p, y, "Ton bei Kampfbeginn", function() return c.sound end,
                function(v) c.sound = v and true or false end)
            y = y - 4
            y = heading(p, y, "Texte")
            local function textRow(label, key)
                local t = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                t:SetPoint("TOPLEFT", PAGE_X + 6, y - 5)
                t:SetText(label)
                local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
                box:SetSize(250, 22)
                box:SetPoint("TOPLEFT", PAGE_X + 150, y)
                box:SetAutoFocus(false)
                local function save() c[key] = box:GetText() end
                box:SetScript("OnEnterPressed", function(self) save(); self:ClearFocus() end)
                box:SetScript("OnEditFocusLost", save)
                box:SetScript("OnEscapePressed", box.ClearFocus)
                p.refreshers[#p.refreshers + 1] = function() box:SetText(c[key] or "") end
                y = y - 28
            end
            textRow("Kampfbeginn", "textIn")
            textRow("Kampfende", "textOut")
            y = y - 4
            y = heading(p, y, "Vorschau")
            local b1 = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            b1:SetSize(200, 26); b1:SetPoint("TOPLEFT", PAGE_X + 4, y); b1:SetText("Kampfbeginn zeigen")
            b1:SetScript("OnClick", function() if CA then CA:Play(true) end end)
            local b2 = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            b2:SetSize(200, 26); b2:SetPoint("TOPLEFT", PAGE_X + 214, y); b2:SetText("Kampfende zeigen")
            b2:SetScript("OnClick", function() if CA then CA:Play(false) end end)
            y = y - 34
            y = y - 6
            y = heading(p, y, "Stufenaufstieg")
            local lu = ns.db.levelUp
            y = checkbox(p, y, "Animation beim Stufenaufstieg (Blitz, Stufe, Zeichen der Spezialisierung)",
                function() return lu.enabled ~= false end, function(v) lu.enabled = v and true or false end)
            y = checkbox(p, y, "Blizzards eigenes Stufenbanner ausblenden",
                function() return lu.hideBlizzard ~= false end, function(v) lu.hideBlizzard = v and true or false end)
            y = button(p, y, "Vorschau (nächster Baum)", function() if ns.LevelUp then ns.LevelUp:Preview() end end)
            y = y - 6
            y = heading(p, y, "Schadensmesser")
            ns.db.meterSkin = ns.db.meterSkin or {}
            local ms = ns.db.meterSkin
            y = checkbox(p, y, "Blizzards Schadensmesser im Mondhain-Look (Rahmen des Gewands, eigene Balken) – /reload",
                function() return ms.enabled ~= false end, function(v) ms.enabled = v and true or false end)
            return y
        end,
    },
    {
        key = "loot", title = "Beute", icon = "Interface\\Icons\\INV_Misc_Bag_10_Green",
        short = "Automatisch plündern, Hinweis bei guter Beute",
        build = function(p)
            local L = ns.db.loot
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Bag_10_Green", "Beute",
                "Alles wird automatisch geplündert. Bei guter Beute kommt ein kleiner Hinweis, woher sie stammt – und der Gegenstand merkt sich das für später im Tooltip.")
            y = checkbox(p, y, "Beute-Teil an" .. RELOAD, function() return L.enabled end,
                function(v) L.enabled = v and true or false end)
            y = checkbox(p, y, "Automatisch plündern", function() return L.autoLoot end,
                function(v) if ns.Loot then ns.Loot:SetAutoLoot(v) else L.autoLoot = v and true or false end end)
            y = checkbox(p, y, "Hinweis bei guter Beute", function() return L.popups ~= false end,
                function(v) L.popups = v and true or false end)
            y = checkbox(p, y, "Herkunft im Gegenstands-Tooltip", function() return L.tooltip ~= false end,
                function(v) L.tooltip = v and true or false end)
            y = y - 4
            local q = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
            q:SetSize(260, 26)
            q:SetPoint("TOPLEFT", PAGE_X + 4, y)
            local function qText()
                local name = ns.Loot and ns.Loot:QualityName(L.minQuality or 2) or tostring(L.minQuality)
                q:SetText("Hinweis ab: " .. name .. " (klicken zum Wechseln)")
            end
            q:SetScript("OnClick", function()
                if ns.Loot then ns.Loot:CycleQuality() end
                qText()
            end)
            p.refreshers[#p.refreshers + 1] = qText
            y = y - 34
            y = heading(p, y, "Ausprobieren")
            y = button(p, y, "Probe-Hinweis zeigen", function() if ns.Loot then ns.Loot:Test() end end)
            y = button(p, y, "Letzte Beute im Chat auflisten", function() if ns.Loot then ns.Loot:List() end end)
            return y
        end,
    },
    {
        key = "quests", title = "Quests", icon = "Interface\\Icons\\INV_Misc_Book_08",
        short = "Automatisch annehmen/abgeben, Meldungen",
        build = function(p)
            local qh = ns.db.questHelp
            local y = pageHeader(p, "Interface\\Icons\\INV_Misc_Book_08", "Quests",
                "Alles rund um Quests an einem Ort: automatisch annehmen und abgeben, Fortschritt melden, Hilfen im Questlog. Shift beim Ansprechen eines NPCs schaltet die Automatik für dieses eine Mal ab.")
            y = heading(p, y, "Automatik")
            y = checkbox(p, y, "Quests automatisch annehmen",
                function() return qh.autoAccept ~= false end, function(v) qh.autoAccept = v and true or false end)
            y = checkbox(p, y, "Quests automatisch abgeben (gibt es Belohnungen zur Wahl, wählst du selbst)",
                function() return qh.autoTurnIn ~= false end, function(v) qh.autoTurnIn = v and true or false end)
            y = y - 4
            y = heading(p, y, "Questpunkte auf den Karten (Daten: Questie)")
            ns.db.questMap = ns.db.questMap or {}
            local qm = ns.db.questMap
            local function qmSet(k) return function(v) qm[k] = v and true or false; if ns.QuestMap and ns.QuestMap.Apply then ns.QuestMap:Apply() end end end
            y = checkbox(p, y, "Questpunkte anzeigen (braucht Questie)", function() return qm.enabled ~= false end, qmSet("enabled"))
            y = checkbox(p, y, "      auf der Weltkarte", function() return qm.worldmap ~= false end, qmSet("worldmap"))
            y = checkbox(p, y, "      auf der Minimap", function() return qm.minimap ~= false end, qmSet("minimap"))
            y = checkbox(p, y, "      Gebiete, in denen die Ziele stehen", function() return qm.areas ~= false end, qmSet("areas"))
            y = checkbox(p, y, "      einzelne Spawnpunkte", function() return qm.spawns == true end, qmSet("spawns"))
            y = checkbox(p, y, "      Questgeber (! annehmen, ? abgeben)", function() return qm.givers ~= false end, qmSet("givers"))
            y = checkbox(p, y, "      Questies eigene Kartensymbole ausblenden", function() return qm.hideQuestie ~= false end, qmSet("hideQuestie"))
            y = checkbox(p, y, "      Quests im Tooltip am NPC (gibt / nimmt an / Questziel)", function() return qm.tooltip ~= false end,
                function(v) qm.tooltip = v and true or false end)
            y = checkbox(p, y, "      Auch niedrigstufige Quests zeigen (grau, Karte + Tooltip)", function() return qm.lowLevel ~= false end,
                function(v) qm.lowLevel = v and true or false; if ns.QuestMap and ns.QuestMap.Apply then ns.QuestMap:Apply() end end)
            y = y - 6
            local H = ns.HTQ()
            if H then
                y = heading(p, y, "How to Quest (Rundreise & Levelplan)")
                local tdb = H:DB()
                y = checkbox(p, y, "Richtungspfeil zeigen (wie TomTom)",
                    function() return tdb.arrow ~= false end,
                    function(v) tdb.arrow = v and true or false; H:UpdateArrow() end)
                y = button(p, y, "Fenster und Pfeil an den Standardplatz", function()
                    if SlashCmdList.HOWTOQUEST then SlashCmdList.HOWTOQUEST("reset") end
                end)
                y = y - 6
            end
            y = heading(p, y, "Quests melden")
            y = checkbox(p, y, "Meldungen an",
                function() return qh.announce ~= false end, function(v) qh.announce = v and true or false end)
            y = checkbox(p, y, "      Quest angenommen (nur der Titel)",
                function() return qh.announceAccept ~= false end, function(v) qh.announceAccept = v and true or false end)
            y = checkbox(p, y, "      Zwischenstände (z. B. 3/8 getötet)",
                function() return qh.announceProgress == true end, function(v) qh.announceProgress = v and true or false end)
            y = checkbox(p, y, "      Quest fertig (erst wenn alle Ziele erfüllt sind)",
                function() return qh.announceDone ~= false end, function(v) qh.announceDone = v and true or false end)
            y = y - 4
            y = checkbox(p, y, "      an mich (nur im eigenen Chat, z. B. allein unterwegs)",
                function() return qh.announceSelf == true end, function(v) qh.announceSelf = v and true or false end)
            y = checkbox(p, y, "      an die Gruppe",
                function() return qh.announceParty ~= false end, function(v) qh.announceParty = v and true or false end)
            y = checkbox(p, y, "      an den Schlachtzug",
                function() return qh.announceRaid == true end, function(v) qh.announceRaid = v and true or false end)
            y = y - 4
            y = heading(p, y, "Im Questlog")
            y = checkbox(p, y, "Beste Belohnung (Verkaufswert) mit Münze markieren",
                function() return qh.bestReward ~= false end, function(v) qh.bestReward = v and true or false end)
            y = checkbox(p, y, "Zeigen, wer aus der Gruppe die Quest auch hat",
                function() return qh.party ~= false end, function(v) qh.party = v and true or false end)
            return y
        end,
    },
    {
        key = "watch", title = "Wächter", icon = "Interface\\Icons\\Spell_Nature_Thorns",
        short = "Buffs, DoTs, Laufzeiten, Abklingzeiten",
        build = function(p)
            -- Ben 28.11.: wie WeakAuras/Blizzards Abklingzeiten-Manager – links die
            -- Liste, rechts die Einstellungen des gewählten Eintrags
            local w = ns.db.tracker
            local T = ns.Tracker
            local y = pageHeader(p, "Interface\\Icons\\Spell_Nature_Thorns", "Wächter",
                "Links auswählen, rechts einstellen. Verschieben: „Symbole verschieben“ – dort haften Symbole magnetisch aneinander, Mausrad = Größe.")
            local LIST_X, LIST_W, H = 30, 236, 430
            local DX = LIST_X + LIST_W + 22
            local DW = W - DX - 30
            local top = y - 4

            -- Rahmen der Liste
            local box = CreateFrame("Frame", nil, p, "BackdropTemplate")
            box:SetPoint("TOPLEFT", LIST_X, top)
            box:SetSize(LIST_W, H)
            box:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
            box:SetBackdropColor(0, 0, 0, 0.35)
            box:SetBackdropBorderColor(1, 0.49, 0.04, 0.35)
            local sf = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
            sf:SetPoint("TOPLEFT", 4, -4)
            sf:SetPoint("BOTTOMRIGHT", -26, 4)
            local content = CreateFrame("Frame", nil, sf)
            content:SetSize(LIST_W - 30, 10)
            sf:SetScrollChild(content)

            -- rechte Seite
            local det = CreateFrame("Frame", nil, p)
            det:SetPoint("TOPLEFT", DX, top)
            det:SetSize(DW, H)

            local sel = "general"          -- "general", "new" oder Eintrag
            local rows = {}
            local refreshList, showDetail

            -- Bausteine rechts (werden je Ansicht ein-/ausgeblendet)
            local views = { general = {}, new = {}, item = {} }
            local function add(view, obj) table.insert(views[view], obj) return obj end
            local function dcheck(view, yy, label, get, set)
                local c = add(view, CreateFrame("CheckButton", nil, det, "UICheckButtonTemplate"))
                c:SetSize(26, 26)
                c:SetPoint("TOPLEFT", 0, yy)
                local t = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")   -- hängt am Kästchen
                t:SetPoint("LEFT", c, "RIGHT", 4, 0)
                t:SetText(label)
                c.label = t
                c:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); refreshList() end)
                c.refresh = function() c:SetChecked(get() and true or false) end
                return c
            end
            local function dbutton(view, x, yy, wid, label, fn)
                local b = add(view, CreateFrame("Button", nil, det, "UIPanelButtonTemplate"))
                b:SetSize(wid, 24)
                b:SetPoint("TOPLEFT", x, yy)
                b:SetText(label)
                b:SetScript("OnClick", fn)
                return b
            end
            local function dtext(view, x, yy, tmpl)
                local t = add(view, det:CreateFontString(nil, "OVERLAY", tmpl or "GameFontHighlight"))
                t:SetPoint("TOPLEFT", x, yy)
                t:SetWidth(DW - x)
                t:SetJustifyH("LEFT")
                return t
            end

            -- Ansicht „Allgemein“
            local g = dtext("general", 0, 0, "GameFontNormalLarge"); g:SetText("Allgemein")
            dcheck("general", -30, "Wächter an" .. RELOAD, function() return w.enabled ~= false end, function(v) w.enabled = v end)
            dcheck("general", -58, "Sprachausgabe (eigene Aufnahme, sonst Systemstimme)", function() return w.voice ~= false end, function(v) w.voice = v end)
            dcheck("general", -86, "Nachbuffen in Städten/Gasthäusern ausblenden", function() return w.hideResting ~= false end, function(v) w.hideResting = v end)
            dcheck("general", -114, "Vorwarnung 30 s vor dem Auslaufen (ohne Kampf)", function() return (w.warnBefore or 30) > 0 end, function(v) w.warnBefore = v and 30 or 0 end)
            dcheck("general", -286, "Ohne Aufnahme: Systemstimme statt Warnton", function() return w.fallback == "tts" end, function(v) w.fallback = v and "tts" or nil end)
            dcheck("general", -352, "Schlafsack-Uhr (3 min bis „Gut erholt“ voll)" .. RELOAD,
                function() return not (ns.db.restTimer and ns.db.restTimer.enabled == false) end,
                function(v) ns.db.restTimer = ns.db.restTimer or {}; ns.db.restTimer.enabled = v end)
            local LOUD = { "normal", "laut", "sehr laut" }
            dbutton("general", 2, -318, 300, "Lautstärke der Ansagen: " .. LOUD[w.loud or 1], function(self)
                w.loud = ((w.loud or 1) % 3) + 1
                self:SetText("Lautstärke der Ansagen: " .. LOUD[w.loud])
                if T then T:Speak({ id = "thorns", name = "Probe" }, true) end
            end)
            local voiceB = dbutton("general", 2, -150, 300, "Stimme: " .. (w.voiceName or "automatisch (männlich)"), function(self)
                local list = T and T:Voices() or {}
                if #list == 0 then ns.Print("Keine Systemstimmen gefunden – eigene Aufnahmen gehen trotzdem.") return end
                local idx = 0
                for i, n in ipairs(list) do if n == w.voiceName then idx = i end end
                idx = idx % #list + 1
                w.voiceName = list[idx]
                self:SetText("Stimme: " .. w.voiceName)
            end)
            dbutton("general", 2, -184, 300, "Symbole verschieben & anordnen", function() mod:Hide(); ns.SetUnlocked(true) end)
            dbutton("general", 2, -218, 300, "Probe zeigen (8 Sekunden)", function() if T then T:Test() end end)
            dbutton("general", 2, -252, 300, "Entfernte Standard-Symbole zurückholen", function()
                if T then T:RestoreDefaults() end; refreshList(); showDetail()
            end)

            -- Ansicht „Neu“
            local n1 = dtext("new", 0, 0, "GameFontNormalLarge"); n1:SetText("Neues Symbol")
            local n2 = dtext("new", 0, -30); n2:SetText("Zauber- oder Gegenstandsname (Umschalt+Klick auf einen Gegenstand geht auch):")
            n2:SetTextColor(0.78, 0.76, 0.70)
            local eb = add("new", CreateFrame("EditBox", nil, det, "InputBoxTemplate"))
            eb:SetSize(DW - 20, 24)
            eb:SetPoint("TOPLEFT", 8, -66)
            eb:SetAutoFocus(false)
            eb:SetScript("OnEscapePressed", eb.ClearFocus)
            mod.trackerBox = eb
            if not mod.linkHooked and ChatEdit_InsertLink then
                mod.linkHooked = true
                hooksecurefunc("ChatEdit_InsertLink", function(link)
                    if mod.trackerBox and mod.trackerBox:IsVisible() and mod.trackerBox:HasFocus() and type(link) == "string" then
                        local n = link:match("%[(.-)%]")
                        mod.trackerBox:SetText(link:find("item:") and link or (n or link))
                    end
                end)
            end
            local n3 = dtext("new", 0, -104); n3:SetText("Was soll es zeigen?")
            local KINDS = {
                { "buff", "Buff fehlt", "erscheint, wenn der Buff auf dir FEHLT\n|cff888888z. B. Dornen, Mal der Wildnis|r" },
                { "dauer", "Buff aktiv / Proc", "erscheint, solange der Buff auf dir DRAUF ist\n|cff888888z. B. Freizaubern, Rasende Regeneration|r" },
                { "debuff", "DoT am Gegner", "dein Effekt auf dem Ziel mit Restzeit, grau = fehlt\n|cff888888z. B. Krallenhieb, Feenfeuer|r" },
                { "cd", "Zauber bereit", "Abklingzeit: grau mit Zeit, leuchtet wenn wieder bereit\n|cff888888z. B. Anregen, Schmuckstück|r" },
            }
            for i, k in ipairs(KINDS) do
                local yy = -128 - (i - 1) * 44
                dbutton("new", 2, yy, 150, "+ " .. k[2], function()
                    local t = T and T:Add(eb:GetText(), k[1])
                    if t then eb:SetText(""); eb:ClearFocus(); sel = t; refreshList(); showDetail() end
                end)
                local d = dtext("new", 162, yy + 2, "GameFontHighlightSmall"); d:SetText(k[3]); d:SetTextColor(0.85, 0.85, 0.85)
            end

            -- Ansicht „Eintrag“
            local ic = add("item", det:CreateTexture(nil, "ARTWORK"))
            ic:SetSize(44, 44)
            ic:SetPoint("TOPLEFT", 0, 0)
            ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local iname = dtext("item", 54, -2, "GameFontNormalLarge")
            local ikind = dtext("item", 54, -26, "GameFontHighlightSmall"); ikind:SetTextColor(0.56, 0.66, 0.77)
            local function cur() return type(sel) == "table" and sel or {} end
            local iOn = dcheck("item", -58, "Anzeigen", function() return cur().on end, function(v) cur().on = v end)
            dcheck("item", -86, "Ansage (Ton/Stimme)", function() return cur().sound end, function(v) cur().sound = v end)
            dcheck("item", -114, "Leuchten & Blinken", function() return cur().glow end, function(v) cur().glow = v end)
            dcheck("item", -142, "Nur im Kampf zeigen", function() return cur().combatOnly end, function(v) cur().combatOnly = v end)
            local iActive = dcheck("item", -170, "Auch zeigen, wenn der Buff drauf ist", function() return cur().showActive end, function(v) cur().showActive = v end)
            local iStart = dcheck("item", -170, "Ansage beim Auftauchen", function() return cur().soundStart end, function(v) cur().soundStart = v end)
            local iEnd = dcheck("item", -170, "Ansage beim Ablaufen", function() return cur().soundEnd end, function(v) cur().soundEnd = v end)
            iEnd:ClearAllPoints()
            iEnd:SetPoint("TOPLEFT", 200, -170)
            local isize = dtext("item", 4, -210)
            dbutton("item", 150, -205, 30, "-", function() T:SetScale(cur(), (cur().scale or 1) - 0.1); showDetail() end)
            dbutton("item", 184, -205, 30, "+", function() T:SetScale(cur(), (cur().scale or 1) + 0.1); showDetail() end)
            local ivoice = dtext("item", 4, -276, "GameFontHighlightSmall")
            local function voiceInfo(how)
                local t = cur()
                local files = "stimme\\" .. t.id .. ".ogg" .. (t.spellID and (" oder stimme\\" .. t.spellID .. ".ogg") or "")
                if how == "file" then ivoice:SetText("|cff7fff7fEigene Aufnahme|r")
                elseif how == "tts" then ivoice:SetText("|cffffd100Systemstimme|r – keine Aufnahme (" .. files .. ")")
                elseif how == "warn" then ivoice:SetText("|cffffd100Warnton|r – keine Aufnahme hinterlegt (" .. files .. ")")
                else ivoice:SetText("|cffff5555Kein Ton verfügbar|r") end
            end
            dbutton("item", 2, -244, 100, "Testen", function() voiceInfo(T:TestOne(cur())) end)
            dbutton("item", 106, -244, 100, "Anhören", function()
                local how = T:Speak(cur(), true)
                voiceInfo(how)
            end)
            dbutton("item", 210, -244, 100, "Verschieben", function() mod:Hide(); ns.SetUnlocked(true) end)
            local delB = dbutton("item", 2, -300, 308, "Entfernen", function()
                T:Remove(cur()); sel = "general"; refreshList(); showDetail()
            end)

            function showDetail()
                for name, list in pairs(views) do
                    local on = (name == "general" and sel == "general") or (name == "new" and sel == "new")
                        or (name == "item" and type(sel) == "table")
                    for _, o in ipairs(list) do
                        o:SetShown(on)
                        if on and o.refresh then o.refresh() end
                    end
                end
                if type(sel) == "table" then
                    ic:SetTexture(sel.icon)
                    iname:SetText(sel.name or sel.text or sel.id)
                    ikind:SetText((T.KIND_LABEL[sel.kind] or "") .. (sel.custom and "  ·  eigenes Symbol" or "  ·  Standard"))
                    iActive:SetShown(sel.kind == "buff")
                    iStart:SetShown(sel.kind == "dauer")
                    iEnd:SetShown(sel.kind == "dauer")
                    isize:SetText(("Größe: %d %%"):format(math.floor((sel.scale or 1) * 100 + 0.5)))
                    delB:SetText(sel.custom and "Entfernen" or "Aus der Liste nehmen")
                    ivoice:SetText("")
                end
            end

            -- Liste links
            local function row(i)
                local r = rows[i]
                if r then return r end
                r = CreateFrame("Button", nil, content)
                r:SetSize(LIST_W - 30, 26)
                r.bg = r:CreateTexture(nil, "BACKGROUND")
                r.bg:SetAllPoints()
                r.bg:SetColorTexture(1, 0.49, 0.04, 0.25)
                r.ic = r:CreateTexture(nil, "ARTWORK")
                r.ic:SetSize(20, 20)
                r.ic:SetPoint("LEFT", 4, 0)
                r.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                r.tx = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                r.tx:SetPoint("LEFT", r.ic, "RIGHT", 6, 0)
                r.tx:SetPoint("RIGHT", -4, 0)
                r.tx:SetJustifyH("LEFT")
                r.tx:SetWordWrap(false)
                r:SetHighlightTexture(WHITE)
                r:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.08)
                r:SetScript("OnClick", function(self)
                    if self.target then sel = self.target; refreshList(); showDetail() end
                end)
                rows[i] = r
                return r
            end
            function refreshList()
                local items = {
                    { target = "general", text = "|cffffd100Allgemein|r", icon = "Interface\\Icons\\INV_Misc_Gear_01" },
                    { target = "new", text = "|cff7fff7f+ Neues Symbol|r", icon = "Interface\\PaperDollInfoFrame\\Character-Plus" },
                }
                local ORDER = { "buff", "dauer", "debuff", "cd" }
                for _, kind in ipairs(ORDER) do
                    local first = true
                    for _, t in ipairs(T and T:List() or {}) do
                        if t.kind == kind and not t.removed then
                            if first then
                                items[#items + 1] = { head = T.KIND_LABEL[kind] }
                                first = false
                            end
                            local name = t.name or t.text or t.id
                            items[#items + 1] = { target = t, icon = t.icon,
                                text = t.on and name or ("|cff777777" .. name .. "|r"), off = not t.on }
                        end
                    end
                end
                local yy = 0
                for i, it in ipairs(items) do
                    local r = row(i)
                    r:ClearAllPoints()
                    r:SetPoint("TOPLEFT", 0, yy)
                    r.target = it.target
                    if it.head then
                        r.ic:Hide()
                        r.tx:SetText("|cffff7c0a" .. it.head .. "|r")
                        r.bg:Hide()
                        r:EnableMouse(false)
                        r:SetHeight(22)
                        yy = yy - 22
                    else
                        r:EnableMouse(true)
                        r.ic:Show()
                        r.ic:SetTexture(it.icon)
                        r.ic:SetDesaturated(it.off and true or false)
                        r.tx:SetText(it.text)
                        r.bg:SetShown(sel == it.target)
                        r:SetHeight(26)
                        yy = yy - 27
                    end
                    r:Show()
                end
                for i = #items + 1, #rows do rows[i]:Hide() end
                content:SetHeight(-yy + 4)
            end
            p.refreshers[#p.refreshers + 1] = function() if T then T:Refresh() end; refreshList(); showDetail() end
            return top - H - 10
        end,
    },
    {
        key = "keys", title = "Tasten belegen", icon = "Interface\\Icons\\INV_Misc_Key_03",
        short = "Maus auf eine Taste, Taste drücken",
        action = function()
            panel:Hide()
            if ns.KeyBind then ns.KeyBind:SetActive(true) end
        end,
    },
}

---------------------------------------------------------------------------
-- Übersicht mit Kacheln
---------------------------------------------------------------------------
local TILE_W, TILE_H, GAP, COLS = 126, 128, 12, 5

local function makeTile(parent, area, i)
    local col = (i - 1) % COLS
    local row = math.floor((i - 1) / COLS)
    local t = CreateFrame("Button", nil, parent, "BackdropTemplate")
    t:SetSize(TILE_W, TILE_H)
    t:SetPoint("TOPLEFT", 26 + col * (TILE_W + GAP), -92 - row * (TILE_H + GAP))
    t:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    t:SetBackdropColor(0.09, 0.08, 0.06, 0.9)
    t:SetBackdropBorderColor(unpack(ns.colors.border))

    local ic = t:CreateTexture(nil, "ARTWORK")
    ic:SetSize(52, 52)
    ic:SetPoint("TOP", 0, -14)
    ic:SetTexture(area.icon)
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local title = t:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", ic, "BOTTOM", 0, -8)
    title:SetText(area.title)
    title:SetTextColor(unpack(ORANGE))

    local d = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    d:SetPoint("TOP", title, "BOTTOM", 0, -4)
    d:SetWidth(TILE_W - 16)
    d:SetText(area.short)
    d:SetTextColor(0.7, 0.68, 0.62)

    t:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 0.49, 0.04, 1)
        self:SetBackdropColor(0.16, 0.11, 0.06, 0.95)
    end)
    t:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(unpack(ns.colors.border))
        self:SetBackdropColor(0.09, 0.08, 0.06, 0.9)
    end)
    t:SetScript("OnClick", function()
        if area.action then area.action() else mod:ShowPage(area) end
    end)
end

local function buildHome()
    home = CreateFrame("Frame", nil, panel)
    home:SetAllPoints()
    local t = home:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    t:SetPoint("TOP", 0, -22)
    t:SetText("Mondhain")
    t:SetTextColor(unpack(ORANGE))
    local s = home:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    s:SetPoint("TOP", t, "BOTTOM", 0, -8)
    s:SetText("Wohin willst du?")
    s:SetTextColor(0.78, 0.76, 0.70)
    -- Ben 27.11. 18:37: Versionsnummer, damit man sieht, ob das neueste Paket läuft
    local v = home:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    v:SetPoint("TOPRIGHT", -14, -10)
    v:SetJustifyH("RIGHT")
    v:SetText(ns.VersionText and ns.VersionText() or "")
    home:HookScript("OnShow", function() v:SetText(ns.VersionText and ns.VersionText() or "") end)
    for i, area in ipairs(AREAS) do makeTile(home, area, i) end
    local tilesBottom = 92 + math.ceil(#AREAS / COLS) * (TILE_H + GAP)

    -- Großer Knopf unten mittig: alles verschieben und skalieren
    local move = CreateFrame("Button", nil, home, "UIPanelButtonTemplate")
    move:SetSize(280, 34)
    move:SetPoint("TOP", home, "TOP", 0, -tilesBottom - 4)
    move:SetText(ns.IconText(18) .. "  Verschieben & Größe")
    move:SetScript("OnClick", function()
        panel:Hide()
        ns.SetUnlocked(true)
    end)
    move:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Alles neu anordnen", 1, 0.82, 0)
        GameTooltip:AddLine("Ziehen: verschieben · Mausrad: Größe · Rechtsklick: 100 %", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    move:SetScript("OnLeave", GameTooltip_Hide)
    home.height = tilesBottom + 4 + 34 + 18
end

---------------------------------------------------------------------------
-- Umschalten
---------------------------------------------------------------------------
function mod:ShowHome()
    if current then current:Hide() end
    current = nil
    home:Show()
    panel:SetHeight(home.height)
end

function mod:ShowPage(area)
    local p = pages[area.key]
    if not p then
        p = newPage()
        p.height = -area.build(p) + 16
        pages[area.key] = p
    end
    home:Hide()
    if current then current:Hide() end
    current = p
    for _, r in ipairs(p.refreshers) do r() end
    p:Show()
    panel:SetHeight(math.max(p.height, 260))
end

function mod:RebuildPage(key)
    local p = pages[key]
    if p then p:Hide(); pages[key] = nil end
    for _, area in ipairs(AREAS) do
        if area.key == key then self:ShowPage(area) return end
    end
end

function mod:Hide() if panel then panel:Hide() end end

local function build()
    panel = CreateFrame("Frame", "MondhainOptions", UIParent, "BackdropTemplate")
    panel:SetFrameStrata("FULLSCREEN_DIALOG") -- über den Verschiebe-Schablonen
    panel:SetToplevel(true)
    panel:HookScript("OnShow", function(self) self:Raise() end)
    panel:SetPoint("CENTER")
    panel:SetWidth(W)
    panel:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2 })
    panel:SetBackdropColor(0.04, 0.05, 0.05, 0.96)
    panel:SetBackdropBorderColor(0, 0, 0, 0)
    ns.WoodFrame(panel, 30)
    panel:EnableMouse(true)
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    tinsert(UISpecialFrames, "MondhainOptions")

    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    close:SetFrameLevel(panel:GetFrameLevel() + 20)

    buildHome()
    panel:Hide()
end

-- Optionen direkt auf einer Seite öffnen, z. B. ns.OpenOptions("chat")
function ns.OpenOptions(key)
    if not panel then build() end
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    panel:Raise()
    for _, area in ipairs(AREAS) do
        if area.key == key and area.build then
            mod:ShowPage(area)
            panel:Show()
            return
        end
    end
    mod:ShowHome()
    panel:Show()
end

function ns.ToggleOptions()
    if not panel then build() end
    if panel:IsShown() then
        panel:Hide()
    else
        mod:ShowHome() -- immer mit der Übersicht beginnen
        panel:Show()
    end
end
