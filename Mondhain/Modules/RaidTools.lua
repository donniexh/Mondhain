-- Mondhain – Schlachtzug-Werkzeuge (Ben 28.11., nach dem Vorbild von ElvUIs Raid-Utility)
--
-- 1. Markierungsleiste (frei verschiebbar):
--      Klick            Ziel mit dem Symbol markieren (nochmal = entfernen)
--      Umschalt+Klick   Bodenmarkierung mit dem Symbol setzen
--      Rechtsklick      Bodenmarkierung dieses Symbols löschen
--    dazu: alle Markierungen löschen · Bereitschaftscheck · Countdown
-- 2. Gruppen-Steuerung: oben eine kleine Lasche „Schlachtgruppen-Steuerung“;
--    Klick klappt das Fenster auf (Schlachtzugsmenü, Gruppe auflösen,
--    Bereitschaft, Rollenabfrage, Haupttank/-assistent, Countdown, Gruppe ↔
--    Schlachtzug, alle zu Assistenten, Rollen gezählt).

local _, ns = ...
local mod = ns.NewModule("RaidTools")
ns.RaidTools = mod

local WHITE = "Interface\\Buttons\\WHITE8x8"
local ICON = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_"
local READY = "Interface\\RaidFrame\\ReadyCheck-Ready"
local CLEAR = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"
local TIMER = "Interface\\Icons\\INV_Misc_PocketWatch_01"
local SIZE = 28
local GAP = 2

-- Ben 28.11.: schlank wie auf seinen Bildern – dunkle Kästchen, 1-px-Rand
local function boxed(b)
    if not b.SetBackdrop then Mixin(b, BackdropTemplateMixin) end
    b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    b:SetBackdropColor(0.07, 0.07, 0.07, 0.95)
    b:SetBackdropBorderColor(0, 0, 0, 1)
end
-- Zielsymbol → Nummer der Bodenmarkierung (Blizzard zählt dort anders)
local WORLD = { [1] = 5, [2] = 6, [3] = 3, [4] = 2, [5] = 7, [6] = 1, [7] = 4, [8] = 8 }
local ORDER = { 1, 2, 3, 4, 5, 6, 7, 8 }   -- Stern … Totenkopf

local db, bar, bubble, panel

local function inGroup()
    if GetNumGroupMembers then return (GetNumGroupMembers() or 0) > 1 end
    return IsInGroup and IsInGroup()
end
local function inRaid() return IsInRaid and IsInRaid() end
local function canLead()
    if not inGroup() then return false end
    if UnitIsGroupLeader and UnitIsGroupLeader("player") then return true end
    if UnitIsGroupAssistant and UnitIsGroupAssistant("player") then return true end
    return false
end
local function call(fn, ...) if type(fn) == "function" then return pcall(fn, ...) end end

local function readyCheck()
    if DoReadyCheck then call(DoReadyCheck) end
end
local function countdown(sec)
    if C_PartyInfo and C_PartyInfo.DoCountdown then call(C_PartyInfo.DoCountdown, sec)
    elseif sec > 0 then ns.Print("Countdown gibt es in diesem Client nicht.") end
end

local function tip(self, title, ...)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(title, 1, 0.82, 0.25)
    for _, l in ipairs({ ... }) do GameTooltip:AddLine(l, 0.85, 0.85, 0.85) end
    GameTooltip:Show()
end

---------------------------------------------------------------------------
-- Markierungs-Knöpfe (sicher: Bodenmarkierungen sind geschützt)
---------------------------------------------------------------------------
-- Ben 28.11. 20:14: weder Klick noch Umschalt+Klick taten etwas. Ursache: sichere
-- Knöpfe lösen bei „Beim Drücken auslösen“ nur auf Druck aus, wir hörten aufs
-- Loslassen. Jetzt passend zur Einstellung, und alles über Makros (/tm, /wm, /cwm)
-- Ben 05.12.: Markieren ging nach dem Patch nicht mehr – das Spiel entscheidet über das
-- Attribut useOnKeyDown, ob Drücken oder Loslassen zählt; fehlte es, passte die Annahme
-- nicht zu unserer Registrierung. Jetzt beides registrieren und das Attribut setzen
-- (wie Buff-Knopf und Aktionsleisten) – es löst genau einmal aus.
local clickButtons = {}
local function clickMode(b)
    local down = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false
    b:RegisterForClicks(down and "AnyDown" or "AnyUp")   -- nur eins: nie doppelt auslösen
    b:SetAttribute("useOnKeyDown", down)
    clickButtons[#clickButtons + 1] = b
end
ns.RegisterEvent("CVAR_UPDATE", function()
    if InCombatLockdown() then return end
    local down = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false
    for _, b in ipairs(clickButtons) do
        b:SetAttribute("useOnKeyDown", down)
        b:RegisterForClicks(down and "AnyDown" or "AnyUp")
    end
end)

local function markerButton(parent, i, size)
    local b = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate, BackdropTemplate")
    b:SetSize(size, size)
    clickMode(b)
    boxed(b)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetPoint("TOPLEFT", 3, -3)
    t:SetPoint("BOTTOMRIGHT", -3, 3)
    t:SetTexture(ICON .. i)
    b:SetHighlightTexture(WHITE)
    b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.15)
    -- Klick: Ziel markieren · Umschalt+Klick: Bodenmarkierung · Rechtsklick: Bodenmarkierung weg
    -- Ben 05.12.: /tm im Makro markierte nicht mehr → Blizzards sichere Aktion „raidtarget“
    -- (wie der Löschen-Knopf): Klick setzt, nochmal nimmt weg
    b:SetAttribute("type1", "raidtarget")
    b:SetAttribute("unit1", "target")
    b:SetAttribute("marker1", i)
    b:SetAttribute("action1", "toggle")
    b:SetAttribute("shift-type1", "macro")
    b:SetAttribute("shift-macrotext1", "/wm " .. WORLD[i])
    b:SetAttribute("type2", "macro")
    b:SetAttribute("macrotext2", "/cwm " .. WORLD[i])
    local names = { "Stern", "Kreis", "Diamant", "Dreieck", "Mond", "Quadrat", "Kreuz", "Totenkopf" }
    b:SetScript("OnEnter", function(self)
        tip(self, names[i], "Klick: Ziel markieren", "Umschalt+Klick: Bodenmarkierung", "Rechtsklick: Bodenmarkierung weg")
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    return b
end

-- Ben 28.11. 20:32: Löschen ging weiterhin nicht – Zielsymbole per Addon-Code
-- setzen darf Forever offenbar nicht. Darum sichere Hilfsknöpfe (Typ „raidtarget“),
-- die der Löschen-Knopf per /click der Reihe nach auslöst: jedes Symbol auf
-- dich legen (holt es vom Gegner weg), dann von dir entfernen.
local helpersMade
local function makeHelpers()
    if helpersMade then return end
    helpersMade = true
    for i = 0, 8 do
        local h = CreateFrame("Button", "MHRC" .. i, UIParent, "SecureActionButtonTemplate")
        h:Hide()
        h:RegisterForClicks("AnyUp", "AnyDown")
        h:SetAttribute("useOnKeyDown", false)
        h:SetAttribute("type", "raidtarget")
        h:SetAttribute("unit", "player")
        h:SetAttribute("marker", i)
        h:SetAttribute("action", i == 0 and "clear" or "set")
    end
    -- 30.11. (8. Anlauf, wie ElvUI): Blizzards sichere Aktion „alle Zielsymbole weg“
    local all = CreateFrame("Button", "MHRCALL", UIParent, "SecureActionButtonTemplate")
    all:Hide()
    all:RegisterForClicks("AnyUp", "AnyDown")
    all:SetAttribute("useOnKeyDown", false)
    all:SetAttribute("type", "raidtarget")
    all:SetAttribute("action", "clear-all")
end
-- 29.11. (2): Mehrere /tm in einem Klick verwirft der Server bis auf das erste
-- (Ben: Stern, Kreis, Stern …). Darum Zielsymbole nacheinander mit Pause:
-- jedes Symbol kurz auf dich legen (holt es vom Gegner weg), am Ende von dir nehmen.
-- Bodenmarkierungen bleiben im Makro (/cwm, geschützt).
-- 30.11. (8. Anlauf, aus ElvUI abgeschaut): Zielsymbole über Blizzards sichere
-- Knopf-Aktion type=raidtarget, action=clear-all (Blizzards Code, nicht gesperrt) –
-- per /click auf den unsichtbaren Helfer MHRCALL; Bodenmarkierungen mit /cwm 0.
-- /cwm 0 nimmt Forever nicht an (Ben 30.11.) → die acht einzeln wie früher
local CLEAR_MACRO = "/click MHRCALL\n/cwm 1\n/cwm 2\n/cwm 3\n/cwm 4\n/cwm 5\n/cwm 6\n/cwm 7\n/cwm 8"

local function clearButton(parent, size)
    local b = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate, BackdropTemplate")
    b:SetSize(size, size)
    clickMode(b)
    boxed(b)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetPoint("TOPLEFT", 3, -3)
    t:SetPoint("BOTTOMRIGHT", -3, 3)
    t:SetTexture(CLEAR)
    b:SetAttribute("type", "macro")
    makeHelpers()
    b:SetAttribute("macrotext", CLEAR_MACRO)

    b:SetScript("OnEnter", function(self) tip(self, "Alle Markierungen löschen", "Ziel- und Bodenmarkierungen") end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    return b
end

local function plainButton(parent, size, tex, onClick, title, ...)
    local lines = { ... }
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(size, size)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    boxed(b)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetPoint("TOPLEFT", 3, -3)
    t:SetPoint("BOTTOMRIGHT", -3, 3)
    t:SetTexture(tex)
    if tex == TIMER then t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    b:SetHighlightTexture(WHITE)
    b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.15)
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self) tip(self, title, unpack(lines)) end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    return b
end

---------------------------------------------------------------------------
-- 1. Markierungsleiste
---------------------------------------------------------------------------
local function buildBar()
    bar = CreateFrame("Frame", "MondhainMarkerBar", UIParent, "BackdropTemplate")
    local n = 11
    bar:SetSize(GAP * 2 + n * SIZE + (n - 1) * GAP, SIZE + GAP * 2)
    bar:SetFrameStrata("MEDIUM")
    bar:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    bar:SetBackdropColor(0, 0, 0, 0.6)
    bar:SetBackdropBorderColor(0, 0, 0, 0.9)
    local p = db.bar.point
    bar:SetPoint(p[1], UIParent, p[3], p[4], p[5])
    local x = GAP
    local function place(b) b:SetPoint("LEFT", bar, "LEFT", x, 0); x = x + SIZE + GAP end
    for _, i in ipairs(ORDER) do place(markerButton(bar, i, SIZE)) end
    place(clearButton(bar, SIZE))
    place(plainButton(bar, SIZE, READY, readyCheck, "Bereitschaftscheck"))
    place(plainButton(bar, SIZE, TIMER, function(_, mouse) countdown(mouse == "RightButton" and 0 or (db.countdown or 10)) end,
        "Countdown", "Klick: starten (" .. (db.countdown or 10) .. " s)", "Rechtsklick: abbrechen"))
    if ns.MakeMovable then ns.MakeMovable(bar, db.bar, "Markierungsleiste") end
end

---------------------------------------------------------------------------
-- 2. Gruppen-Steuerung mit Lasche
---------------------------------------------------------------------------
local roleText
local function textButton(parent, w, label, onClick, needLead, template)
    local b = CreateFrame("Button", nil, parent, template or "BackdropTemplate")
    b:SetSize(w, 22)
    boxed(b)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("CENTER")
    b:SetFontString(fs)
    b:SetNormalFontObject("GameFontHighlight")
    b:SetDisabledFontObject("GameFontDisable")
    b:SetHighlightTexture(WHITE)
    b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.08)
    b:SetText(label)
    if onClick then b:SetScript("OnClick", onClick) end
    b.needLead = needLead
    return b
end

local function updatePanel()
    if not panel or not panel:IsShown() then return end
    local lead = canLead()
    for _, b in ipairs(panel.buttons) do
        if b.needLead then b:SetEnabled(lead) end
    end
    if panel.convert then panel.convert:SetText(inRaid() and "In Gruppe umwandeln" or "In Schlachtzug umwandeln") end
    if panel.allAssist and IsEveryoneAssistant then
        local ok, v = pcall(IsEveryoneAssistant)
        panel.allAssist:SetChecked(ok and v and true or false)
        panel.allAssist:SetEnabled(UnitIsGroupLeader and UnitIsGroupLeader("player") and inRaid() or false)
    end
    local t, h, d = 0, 0, 0
    local units = { "player" }
    if inRaid() then units = {}; for i = 1, 40 do units[#units + 1] = "raid" .. i end
    else for i = 1, 4 do units[#units + 1] = "party" .. i end end
    for _, u in ipairs(units) do
        if UnitExists(u) and UnitGroupRolesAssigned then
            local r = UnitGroupRolesAssigned(u)
            if r == "TANK" then t = t + 1 elseif r == "HEALER" then h = h + 1 elseif r == "DAMAGER" then d = d + 1 end
        end
    end
    roleText:SetText(("|TInterface\\LFGFrame\\UI-LFG-ICON-ROLES:16:16:0:0:256:256:0:67:67:134|t %d    " ..
        "|TInterface\\LFGFrame\\UI-LFG-ICON-ROLES:16:16:0:0:256:256:67:134:0:67|t %d    " ..
        "|TInterface\\LFGFrame\\UI-LFG-ICON-ROLES:16:16:0:0:256:256:67:134:67:134|t %d"):format(t, h, d))
end

local function buildPanel()
    -- Lasche oben
    -- Ben 30.11.: auch im Kampf auf/zu – das Fenster enthält sichere Knöpfe, darum
    -- schaltet ein sicherer Umschalter (läuft in Blizzards geschützter Umgebung)
    bubble = CreateFrame("Button", "MondhainRaidBubble", UIParent, "SecureHandlerClickTemplate, BackdropTemplate")
    bubble:SetSize(190, 22)
    bubble:SetFrameStrata("MEDIUM")
    bubble:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    bubble:SetBackdropColor(0.05, 0.05, 0.05, 0.9)
    bubble:SetBackdropBorderColor(0, 0, 0, 1)
    local p = db.panel.point
    bubble:SetPoint(p[1], UIParent, p[3], p[4], p[5])
    local bt = bubble:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    bt:SetPoint("CENTER")
    bt:SetText("|cffffffffSchlachtgruppen-Steuerung|r  |cffaaaaaa[+]|r")
    bubble:RegisterForClicks("LeftButtonUp")
    if ns.MakeMovable then ns.MakeMovable(bubble, db.panel, "Schlachtgruppen-Steuerung", nil, true) end
    -- Ben 01.12.: mit gedrückter rechter Maustaste verschieben (außerhalb des Kampfes)
    bubble:RegisterForDrag("RightButton")
    bubble:SetScript("OnDragStart", function(self)
        if InCombatLockdown() then return end
        self:StartMoving()
    end)
    bubble:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local pp, _, rp, x, y = self:GetPoint(1)
        db.panel.point = { pp, "UIParent", rp, x, y }
    end)

    -- Fenster (hängt unter der Lasche)
    -- 1.24: Fenster selbst ausdrücklich geschützt, sonst darf der sichere Umschalter es im
    -- geschützten Code nicht ausblenden (Ben: ließ sich nicht mehr schließen)
    panel = CreateFrame("Frame", "MondhainRaidPanel", UIParent, "SecureHandlerBaseTemplate, BackdropTemplate")
    panel:Hide()                                  -- erst zeigen, wenn alles steht
    panel:SetSize(2 * 186 + 3 * 4, 192)
    panel:SetFrameStrata("MEDIUM")
    panel:SetPoint("TOP", bubble, "BOTTOM", 0, -2)
    panel:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    panel:SetBackdropColor(0.05, 0.05, 0.05, 0.94)
    panel:SetBackdropBorderColor(0, 0, 0, 1)
    panel:EnableMouse(true)
    panel.buttons = {}
    local W2 = 186
    local function addRow(y, a, b)
        a:SetPoint("TOPLEFT", 4, y); panel.buttons[#panel.buttons + 1] = a
        if b then b:SetPoint("TOPRIGHT", -4, y); panel.buttons[#panel.buttons + 1] = b end
    end
    addRow(-4,
        textButton(panel, W2, "Schlachtzugsmenü", function()
            if ToggleRaidFrame then call(ToggleRaidFrame) elseif ToggleFriendsFrame then call(ToggleFriendsFrame, 3) end
        end),
        textButton(panel, W2, "Gruppe verlassen", function()
            if C_PartyInfo and C_PartyInfo.LeaveParty then call(C_PartyInfo.LeaveParty) elseif LeaveParty then call(LeaveParty) end
        end))
    addRow(-28,
        textButton(panel, W2, "Bereitschaft", readyCheck, true),
        textButton(panel, W2, "Rollenabfrage", function() if InitiateRolePoll then call(InitiateRolePoll) end end, true))
    addRow(-52,
        textButton(panel, W2, "Haupttank (Ziel)", function()
            if SetPartyAssignment and UnitExists("target") then call(SetPartyAssignment, "MAINTANK", "target") end
        end, true),
        textButton(panel, W2, "Hauptassistent (Ziel)", function()
            if SetPartyAssignment and UnitExists("target") then call(SetPartyAssignment, "MAINASSIST", "target") end
        end, true))
    local conv = textButton(panel, W2, "In Schlachtzug umwandeln", function()
        if not C_PartyInfo then return end
        if inRaid() then call(C_PartyInfo.ConvertToParty) else call(C_PartyInfo.ConvertToRaid) end
    end, true)
    panel.convert = conv
    addRow(-76,
        textButton(panel, W2, "Countdown (" .. (db.countdown or 10) .. " s)", function() countdown(db.countdown or 10) end, true),
        conv)
    local aa = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    aa:SetSize(24, 24)
    aa:SetPoint("TOPLEFT", 4, -100)
    local at = aa:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    at:SetPoint("LEFT", aa, "RIGHT", 2, 0)
    at:SetText("Alle zu Assistenten befördern")
    aa:SetScript("OnClick", function(self) if SetEveryoneIsAssistant then call(SetEveryoneIsAssistant, self:GetChecked()) end end)
    panel.allAssist = aa

    -- Symbolreihe wie auf der Leiste
    local row = CreateFrame("Frame", nil, panel)
    row:SetSize(10 * 30, 30)
    row:SetPoint("TOP", 0, -128)
    local x = 0
    for _, i in ipairs(ORDER) do
        local b = markerButton(row, i, 28); b:SetPoint("LEFT", x, 0); x = x + 30
    end
    local c = clearButton(row, 28); c:SetPoint("LEFT", x, 0); x = x + 30
    local r = plainButton(row, 28, READY, readyCheck, "Bereitschaftscheck"); r:SetPoint("LEFT", x, 0)

    roleText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    roleText:SetPoint("BOTTOMLEFT", 10, 10)
    local close = textButton(panel, 186, "Einklappen", nil, nil, "SecureHandlerClickTemplate, BackdropTemplate")
    close:RegisterForClicks("AnyUp")
    close:SetPoint("BOTTOMRIGHT", -4, 4)
    -- 1.24.1 (Ben: ließ sich immer noch nicht einklappen): die Lasche bleibt immer
    -- sichtbar und dient als Kopfzeile, das Fenster hängt darunter. Ein Klick auf die
    -- Lasche klappt auf/zu. Im Kampf schaltet der geschützte Code (PlayerInCombat),
    -- außerhalb ganz normal – nie beide, damit nichts doppelt umschaltet.
    -- sichere Verdrahtung (nur für den Kampf); scheitert sie, geht es außerhalb des
    -- Kampfes trotzdem, und der Grund steht im Chat
    -- Forever: mit „…, BackdropTemplate“ läuft nur dessen OnLoad, die sicheren
    -- Methoden (SetFrameRef …) fehlen dann (Ben 01.12.: RaidTools.lua:340 nil) –
    -- also selbst nachrüsten
    for _, f in ipairs({ bubble, close }) do
        if not f.SetFrameRef and SecureHandler_OnLoad then pcall(SecureHandler_OnLoad, f) end
    end
    local okSecure, errSecure = pcall(function()
        bubble:SetFrameRef("panel", panel)
        bubble:SetAttribute("_onclick", [=[
            if not PlayerInCombat() then return end
            local p = self:GetFrameRef("panel")
            if p:IsShown() then p:Hide() else p:Show() end
        ]=])
        close:SetFrameRef("panel", panel)
        close:SetAttribute("_onclick", [=[
            if not PlayerInCombat() then return end
            self:GetFrameRef("panel"):Hide()
        ]=])
    end)
    if not okSecure then
        ns.Print("|cffff5555Schlachtzugsteuerung:|r im Kampf nicht umschaltbar – " .. tostring(errSecure))
    end
    local function check(want)
        -- greift das Umschalten nicht, steht im Chat, warum (für Bens Rückmeldung)
        C_Timer.After(0.2, function()
            if panel:IsShown() ~= want and not InCombatLockdown() then
                ns.Print("|cffff5555Schlachtzugsteuerung:|r Umschalten hat nicht geklappt (" ..
                    (want and "auf" or "zu") .. ", geschützt: " .. tostring(panel:IsProtected()) .. ")")
            end
        end)
    end
    bubble:HookScript("OnClick", ns.Timed("RaidTools Hook OnClick Z.400", function()
        if InCombatLockdown() then return end
        local want = not panel:IsShown()
        panel:SetShown(want); check(want)
    end))
    close:HookScript("OnClick", ns.Timed("RaidTools Hook OnClick Z.405", function()
        if InCombatLockdown() then return end
        panel:Hide(); check(false)
    end))
    -- Rechtsklick auf das Fenster: einklappen (außerhalb des Kampfes)
    panel:SetScript("OnMouseUp", function(_, mouse)
        if mouse == "RightButton" and not InCombatLockdown() then panel:Hide() end
    end)
    -- Zustand merken; die Kopfzeile zeigt, was ein Klick tut
    local function label()
        bt:SetText("|cffffffffSchlachtgruppen-Steuerung|r  " .. (panel:IsShown() and "|cffaaaaaa[-]|r" or "|cffaaaaaa[+]|r"))
    end
    -- Ben 01.12.: Aufbau wie ElvUI, Look Mondhain – Rinden-Tafel, Gewand-Rahmen,
    -- Akzent-Überschrift, warme Knöpfe
    if ns.SkinPanel then
        ns.SkinPanel(bubble, 10)
        ns.SkinPanel(panel, 18)
        local r, g, b = 1, 0.49, 0.04
        if ns.Accent then r, g, b = ns.Accent() end
        local hex = ("%02x%02x%02x"):format(math.floor(r * 255), math.floor(g * 255), math.floor(b * 255))
        bt:SetShadowOffset(1, -1)
        label = function()
            bt:SetText("|cff" .. hex .. "Schlachtgruppen-Steuerung|r  " .. (panel:IsShown() and "|cffaaaaaa[-]|r" or "|cffaaaaaa[+]|r"))
        end
        for _, b2 in ipairs(panel.buttons) do ns.SkinTextButton(b2) end
        ns.SkinTextButton(close)
        -- Symbolkästchen: warmer Rand statt schwarz
        local function warm(f)
            for _, c in ipairs({ f:GetChildren() }) do
                if c.SetBackdropBorderColor and not c.mhSkinned then
                    c:SetBackdropColor(0.09, 0.075, 0.06, 0.95)
                    c:SetBackdropBorderColor(r * 0.5, g * 0.5, b * 0.5, 1)
                end
            end
        end
        warm(row)
        if bar then
            ns.SkinPanel(bar, 0)
            warm(bar)
        end
        label()
    end
    panel:SetScript("OnShow", function() db.open = true; label(); updatePanel() end)
    panel:SetScript("OnHide", function(self) db.open = self:IsShown() and true or false; label() end)
    panel:Hide()
end

---------------------------------------------------------------------------
-- Sichtbarkeit
---------------------------------------------------------------------------
local function applyVisibility()
    if InCombatLockdown() then mod.pending = true return end
    mod.pending = false
    local g = inGroup()
    local editing = ns.db.locked == false
    if bar then bar:SetShown(db.barOn ~= false and (g or db.barSolo or editing)) end
    if bubble then
        local showTools = db.panelOn ~= false and (g or editing)
        bubble:SetShown(showTools)
        panel:SetShown(showTools and db.open and true or false)
    end
    updatePanel()
end
mod.Apply = applyVisibility

function mod:OnEnable()
    ns.db.raidTools = ns.db.raidTools or {}
    db = ns.db.raidTools
    if db.enabled == false then return end
    -- Ben 01.12.: Markierungsleiste standardmäßig auch ohne Gruppe zeigen
    if not db.barSoloV2 then db.barSoloV2 = true; db.barSolo = true end
    -- Ben 01.12. (später): Markierungsleiste wird nicht gebraucht – Symbole kommen
    -- jetzt über die Knöpfe am Zielfenster, Bodenmarkierungen über die Steuerung
    if not db.barOffV3 then db.barOffV3 = true; db.barOn = false end
    db.bar = db.bar or { point = { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 20, 330 } }
    db.panel = db.panel or { point = { "TOP", "UIParent", "TOP", -320, -2 } }
    local function build()
        for _, st in ipairs({ { "Leiste", buildBar }, { "Fenster", buildPanel }, { "Sichtbarkeit", applyVisibility } }) do
            local ok, err = xpcall(st[2], function(e)
                return tostring(e) .. ((debugstack and (" @ " .. (debugstack(2, 2, 0) or ""):gsub("\n", " "))) or "")
            end)
            if not ok then
                ns.Print("|cffff5555Schlachtzugsteuerung (" .. st[1] .. "):|r " .. tostring(err))
                if st[1] == "Fenster" then            -- halb gebautes Fenster nie zeigen
                    if bubble then pcall(bubble.Hide, bubble) end
                    if panel then pcall(panel.Hide, panel) end
                    bubble, panel = nil, nil
                end
            end
        end
        if panel and not (bubble and bubble:IsShown()) then pcall(panel.Hide, panel) end
    end
    if InCombatLockdown() then ns.AfterCombat(build) else build() end
    for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PARTY_LEADER_CHANGED", "PLAYER_ROLES_ASSIGNED", "PLAYER_ENTERING_WORLD" }) do
        ns.RegisterEvent(e, applyVisibility)
    end
    ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() if mod.pending then applyVisibility() end end)
    ns.On("LOCK_CHANGED", applyVisibility)
end
