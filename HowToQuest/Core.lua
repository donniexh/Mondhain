-- How to Quest – Grundgerüst (Ben 30.11.: eigenständig, nicht Teil von Mondhain)
-- Ausgabe, Ereignisse, Speicher, Kopierfenster. Mondhain ist optional: ist es da,
-- hängt sich How to Quest an Mondhains Questtracker-Knopf und Optionen.

local ADDON, ns = ...
ns.modules = {}
ns.callbacks = {}            -- „hat sich geändert“ (z. B. Mondhains Questtracker)

function ns.Print(...)
    print("|cffffd100How to Quest|r:", ...)
end

function ns.NewModule(name)
    local mod = { name = name }
    ns.modules[#ns.modules + 1] = mod
    return mod
end

-- Ereignisse: mehrere Empfänger je Ereignis
local events = CreateFrame("Frame")
local handlers = {}
function ns.RegisterEvent(event, func)
    if not handlers[event] then
        handlers[event] = {}
        events:RegisterEvent(event)
    end
    table.insert(handlers[event], func)
end
events:SetScript("OnEvent", function(_, event, ...)
    for _, f in ipairs(handlers[event] or {}) do
        local ok, err = pcall(f, event, ...)
        if not ok then geterrorhandler()(err) end
    end
end)

-- Akzentfarbe: Mondhain-Gold, falls Mondhain fehlt
function ns.Accent(a)
    -- Mondhain da? Dann die Akzentfarbe des aktiven Gewands (Druide, Paladin …)
    local M = rawget(_G, "MondhainAPI")
    if M and M.Accent then
        local ok, r, g, b, al = pcall(M.Accent, a)
        if ok and r then return r, g, b, al end
    end
    return 0.85, 0.68, 0.32, a or 1
end

-- Rahmen im Gewand-Stil (Holz beim Druiden, Gold beim Paladin), wenn Mondhain da ist
function ns.StyleFrame(f, size)
    local M = rawget(_G, "MondhainAPI")
    if M and M.WoodFrame then
        local ok = pcall(M.WoodFrame, f, size or 18)
        if ok and f.SetBackdropBorderColor then f:SetBackdropBorderColor(0, 0, 0, 0.6) end
        return ok
    end
end

function ns.GetAddOnMetadata(name, field)
    local f = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    return f and f(name, field)
end

function ns.Changed()
    for _, f in ipairs(ns.callbacks) do pcall(f) end
end

---------------------------------------------------------------------------
-- Kopierfenster (Strg+A, Strg+C) – für Fehlerberichte
---------------------------------------------------------------------------
local copyWin
function ns.ShowCopy(title, text)
    if not copyWin then
        local f = CreateFrame("Frame", "HowToQuestCopyWindow", UIParent, "BackdropTemplate")
        f:SetSize(620, 420)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        f:SetBackdropColor(0.05, 0.04, 0.03, 0.96)
        f:SetBackdropBorderColor(0.6, 0.5, 0.3, 1)
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        f.title:SetPoint("TOPLEFT", 10, -8)
        f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        f.hint:SetPoint("TOPRIGHT", -30, -10)
        f.hint:SetText("Strg+A markiert alles, Strg+C kopiert")
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", 2, 2)
        local sf = CreateFrame("ScrollFrame", "HowToQuestCopyScroll", f, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 10, -30)
        sf:SetPoint("BOTTOMRIGHT", -30, 10)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(false)
        eb:SetFontObject(ChatFontNormal)
        eb:SetWidth(570)
        eb:SetScript("OnEscapePressed", function() f:Hide() end)
        eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(f.text or "") self:HighlightText() end end)
        sf:SetScrollChild(eb)
        f.eb = eb
        tinsert(UISpecialFrames, "HowToQuestCopyWindow")
        copyWin = f
    end
    copyWin.title:SetText(title or "How to Quest")
    copyWin.text = (tostring(text or "")):gsub("|", "||")
    copyWin.eb:SetText(copyWin.text)
    copyWin:Show()
    copyWin.eb:SetFocus()
    copyWin.eb:HighlightText()
end

---------------------------------------------------------------------------
-- Start: Speicher anlegen (einmalig aus Mondhain übernehmen), Module starten
---------------------------------------------------------------------------
ns.RegisterEvent("PLAYER_LOGIN", function()
    HowToQuestDB = HowToQuestDB or {}
    local db = HowToQuestDB
    -- Umzug: Rundreise lief bis Vorab 19 in Mondhain (MondhainDB.tour)
    if not db.migrated then
        local old = rawget(_G, "MondhainDB") and MondhainDB.tour
        if type(old) == "table" and db.tour == nil then
            db.tour = {}
            for k, v in pairs(old) do db.tour[k] = v end
        end
        db.migrated = true
    end
    ns.db = db
    for _, m in ipairs(ns.modules) do
        if m.OnEnable then
            local ok, err = pcall(m.OnEnable, m)
            if not ok then geterrorhandler()(err) end
        end
    end
end)
