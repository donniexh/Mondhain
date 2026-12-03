-- Saurier-Alarm (Ben 03.12.)
--
-- Krater von Un'Goro: Sobald ein Teufelssaurier in Reichweite auftaucht
-- (Namensplakette, Maus drüber oder im Ziel), gibt es einen großen Hinweis
-- oben am Bildschirm, einen Warnton und – wenn möglich – den Totenkopf über
-- dem Saurier. Klick auf den Hinweis visiert ihn an.
--
-- Tipp: Feind-Namensplaketten anlassen (Taste V), dann sieht das Addon die
-- Saurier schon von weit weg.
--
-- /saurier        Einstellungsfenster
-- /saurier test   Probealarm
-- /saurier karte  Weltkarte Un'Goro mit Spawn-Punkten
-- /saurier route  Trockenroute über Shortest Path (Ring ohne Wasser)
-- /saurier route schnell  alte, schnellere Route (kann durchs Wasser gehen)
-- /saurier ton    Warnton an/aus
-- /saurier mark   Totenkopf setzen an/aus
-- /saurier mini   Punkte auf der Minikarte an/aus
-- /saurier zeit   Zeitraum der Punkte wechseln (30 Min. / Heute / Alles)

local UNGORO = 1449
-- NPC-Nummern: Teufelssaurier, Eisenhaut-Teufelssaurier, Tyrannischer Teufelssaurier, König Mosh
local IDS = { [6498] = true, [6499] = true, [6500] = true, [6584] = true }
local NAMES = { "teufelssaurier", "devilsaur", "mosh" }
local REPEAT = 60          -- derselbe Saurier meldet sich frühestens nach 60 s wieder

local db
local seen = {}            -- [guid] = Zeit der letzten Meldung
local killed = {}
local banner, secure

local function isSecret(v) return issecretvalue and issecretvalue(v) end

local function inUngoro()
    local m = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if m == UNGORO then return true end
    local z = GetZoneText and GetZoneText() or ""
    return (not isSecret(z)) and (z:find("Un'Goro") or z:find("Un'goro")) and true or false
end

local function npcID(guid)
    if not guid or isSecret(guid) then return end
    local kind, _, _, _, _, id = strsplit("-", guid)
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

-- lebend oder tot: gibt (ja, guid, npc-Nummer) zurück
local function isSaur(unit)
    if not UnitExists(unit) or UnitIsPlayer(unit) then return false end
    local guid = UnitGUID(unit)
    if isSecret(guid) then guid = nil end
    local id = npcID(guid)
    if id and IDS[id] then return true, guid, id end
    local n = UnitName(unit)
    if n and not isSecret(n) then
        n = n:lower()
        for _, w in ipairs(NAMES) do if n:find(w, 1, true) then return true, guid, id end end
    end
    return false
end

---------------------------------------------------------------------------
-- Hinweis oben am Bildschirm
---------------------------------------------------------------------------
local function buildBanner()
    banner = CreateFrame("Frame", "SaurierAlarmBanner", UIParent, "BackdropTemplate")
    banner:SetSize(380, 64)
    banner:SetPoint("TOP", UIParent, "TOP", 0, -140)
    banner:SetFrameStrata("HIGH")
    banner:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
    banner:SetBackdropColor(0.15, 0.02, 0.02, 0.9)
    banner:SetBackdropBorderColor(1, 0.25, 0.15, 1)
    banner.icon = banner:CreateTexture(nil, "ARTWORK")
    banner.icon:SetSize(48, 48)
    banner.icon:SetPoint("LEFT", 8, 0)
    banner.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_8")
    banner.title = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    banner.title:SetPoint("TOPLEFT", banner.icon, "TOPRIGHT", 10, -4)
    banner.title:SetTextColor(1, 0.35, 0.25)
    banner.sub = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    banner.sub:SetPoint("TOPLEFT", banner.title, "BOTTOMLEFT", 0, -4)
    banner:SetMovable(true)
    banner:EnableMouse(true)
    banner:RegisterForDrag("LeftButton")
    banner:SetScript("OnDragStart", function(self) if IsShiftKeyDown() then self:StartMoving() end end)
    banner:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local a, _, c, x, y = self:GetPoint(1)
        db.point = { a, c, x, y }
    end)
    if db.point then banner:ClearAllPoints(); banner:SetPoint(db.point[1], UIParent, db.point[2], db.point[3], db.point[4]) end
    -- Klick visiert an (sicherer Knopf, geht außerhalb des Kampfes zu ändern)
    -- eigener Rahmen (nicht Kind des Hinweises): so darf der Hinweis auch im Kampf auf- und zugehen
    secure = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
    secure:SetAllPoints(banner)
    secure:SetFrameStrata("HIGH")
    secure:SetFrameLevel(banner:GetFrameLevel() + 5)
    secure:Hide()
    secure:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
    secure:SetAttribute("type1", "macro")
    secure:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Klick: Saurier anvisieren", 1, 1, 1)
        GameTooltip:AddLine("Umschalt + Ziehen: Hinweis verschieben", 0.7, 0.7, 0.7)
        GameTooltip:AddLine("Rechtsklick: Hinweis schließen", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    secure:SetScript("OnLeave", GameTooltip_Hide)
    secure:HookScript("OnMouseUp", function(_, b) if b == "RightButton" then banner:Hide() end end)
    banner:SetScript("OnShow", function() if not InCombatLockdown() then secure:Show() end end)
    banner:SetScript("OnHide", function() if not InCombatLockdown() then secure:Hide() end end)
    secure:SetScript("OnDragStart", function() if IsShiftKeyDown() then banner:StartMoving() end end)
    secure:SetScript("OnDragStop", function() banner:GetScript("OnDragStop")(banner) end)
    secure:RegisterForDrag("LeftButton")
    -- Pulsieren
    local ag = banner:CreateAnimationGroup(); ag:SetLooping("BOUNCE")
    local a = ag:CreateAnimation("Alpha"); a:SetFromAlpha(1); a:SetToAlpha(0.55); a:SetDuration(0.45)
    banner.pulse = ag
    banner:Hide()
end

local function alarm(name, guid, unit)
    if not banner then buildBanner() end
    banner.title:SetText("TEUFELSSAURIER!")
    banner.sub:SetText((name or "Teufelssaurier") .. " in der Nähe · Klick = anvisieren")
    if not InCombatLockdown() and secure then
        secure:SetAttribute("macrotext1", "/tar " .. (name or "Teufelssaurier"))
    end
    banner:Show()
    banner.pulse:Play()
    if banner.hideTimer then banner.hideTimer:Cancel() end
    banner.hideTimer = C_Timer.NewTimer(12, function() banner.pulse:Stop(); banner:Hide() end)
    if db.sound ~= false then
        pcall(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master")
    end
    if db.mark ~= false and unit and UnitExists(unit) and not GetRaidTargetIndex(unit) then
        pcall(SetRaidTarget, unit, 8)
    end
    if RaidNotice_AddMessage and RaidWarningFrame then
        RaidNotice_AddMessage(RaidWarningFrame, "|cffff5533Teufelssaurier in der Nähe!|r", ChatTypeInfo["RAID_WARNING"])
    end
end

local function check(unit)
    if db.on == false or not inUngoro() then return end
    local yes, guid, id = isSaur(unit)
    if not yes then return end
    if UnitIsDead(unit) then
        -- Leiche, die jemand anderes erlegt hat (grau = nicht von dir) → Fremdkill
        if guid and not killed[guid] and UnitIsTapDenied and UnitIsTapDenied(unit) then
            killed[guid] = true
            if SaurierAlarm_Note then pcall(SaurierAlarm_Note, "fremd", id, guid, unit) end
        end
        return
    end
    -- jede Begegnung an die Karte melden (dort zählt jedes Tier nur einmal,
    -- die Position wird genauer, wenn du näher kommst)
    if SaurierAlarm_Note then pcall(SaurierAlarm_Note, "seen", id, guid, unit) end
    local key = guid or (UnitName(unit) or "?")
    local now = GetTime()
    if seen[key] and now - seen[key] < REPEAT then return end
    seen[key] = now
    local n = UnitName(unit)
    if n and isSecret(n) then n = nil end
    alarm(n, guid, unit)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("NAME_PLATE_UNIT_ADDED")
ev:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
ev:RegisterEvent("PLAYER_TARGET_CHANGED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterUnitEvent("UNIT_HEALTH", "target")
ev:SetScript("OnEvent", function(_, e, unit)
    if e == "PLAYER_REGEN_ENABLED" then
        if banner and secure then secure:SetShown(banner:IsShown()) end
        return
    end
    if e == "PLAYER_LOGIN" then
        SaurierAlarmDB = SaurierAlarmDB or {}
        db = SaurierAlarmDB
        return
    end
    if not db then return end
    if e == "UNIT_HEALTH" then
        if UnitExists("target") and UnitIsDead("target") and inUngoro() then
            local guid = UnitGUID("target")
            if isSecret(guid) then guid = nil end
            local id = npcID(guid)
            if guid and (id and IDS[id]) and SaurierAlarm_Note and not killed[guid]
                and not (UnitIsTapDenied and UnitIsTapDenied("target")) then
                killed[guid] = true
                pcall(SaurierAlarm_Note, "kill", id, guid, "target")
            end
        end
        return
    end
    if e == "NAME_PLATE_UNIT_ADDED" then pcall(check, unit)
    elseif e == "UPDATE_MOUSEOVER_UNIT" then pcall(check, "mouseover")
    else pcall(check, "target") end
end)

-- alle 2 s die sichtbaren Namensplaketten durchsehen (falls eine schon da war)
C_Timer.NewTicker(2, function()
    if not db or db.on == false or not inUngoro() then return end
    for i = 1, 40 do
        local u = "nameplate" .. i
        if UnitExists(u) then pcall(check, u) end
    end
end)

SLASH_SAURIERALARM1 = "/saurier"
SlashCmdList.SAURIERALARM = function(m)
    m = strtrim((m or ""):lower())
    local function say(t) print("|cffff5533Saurier-Alarm|r: " .. t) end
    if m == "test" then alarm("Teufelssaurier (Test)")
    elseif m == "karte" then SaurierAlarm_OpenMap()
    elseif m == "route" then SaurierAlarm_Route()
    elseif m == "route schnell" then SaurierAlarm_Route("schnell")
    elseif m == "ton" and db then db.sound = (db.sound == false); say("Warnton " .. (db.sound and "an" or "aus")); SaurierAlarm_Refresh()
    elseif m == "mark" and db then db.mark = (db.mark == false); say("Totenkopf " .. (db.mark and "an" or "aus")); SaurierAlarm_Refresh()
    elseif m == "mini" and db then db.mini = (db.mini == false); say("Punkte auf der Minikarte " .. (db.mini and "an" or "aus")); SaurierAlarm_Refresh()
    elseif m == "zeit" then say("Zeitraum der Punkte: " .. SaurierAlarm_NextZeit())
    elseif m == "hilfe" or m == "help" then
        say("/saurier (Fenster) · test · karte · route · route schnell · ton · mark · mini · zeit")
    else SaurierAlarm_Toggle() end
end

SaurierAlarm_Test = function() alarm("Teufelssaurier (Test)") end
SaurierAlarm_DB = function() return db end
