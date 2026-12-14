-- Mondhain – Haupttanks im Schlachtzug (Ben 29.11.)
--
-- Eigenes kleines Fenster: links die Haupttanks (Rolle „Haupttank“ im
-- Schlachtzug), rechts daneben jeweils ihr Ziel. Klick = anvisieren.
-- Zwei sichere Gruppen-Köpfe mit demselben Filter; der zweite hängt an jeden
-- Namen „target“ an – so stehen Tank und Ziel immer in derselben Zeile.

local _, ns = ...
local mod = ns.NewModule("MainTanks")
ns.MainTanks = mod

local WHITE = "Interface\\Buttons\\WHITE8x8"
local FONT = STANDARD_TEXT_FONT
local W, H, GAP = 130, 22, 3

local db, grip
local buttons = {}

local function isSecret(v) return ns.isSecret and ns.isSecret(v) end

local function colorFor(u, isTarget)
    if not isTarget and UnitIsPlayer(u) then
        local _, class = UnitClass(u)
        local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if c then return c.r, c.g, c.b end
    end
    if UnitIsFriend and UnitIsFriend("player", u) then return 0.25, 0.75, 0.3 end
    if UnitReaction then
        local r = UnitReaction(u, "player")
        if r and not isSecret(r) and r == 4 then return 0.95, 0.8, 0.2 end
    end
    return 0.8, 0.15, 0.1
end

local function update(b)
    local u = b:GetAttribute("unit")
    if not u or not UnitExists(u) then
        b.name:SetText(b.isTarget and "|cff777777– kein Ziel –|r" or "")
        b.hp:SetValue(0)
        if b.raid then b.raid:Hide() end
        return
    end
    pcall(b.name.SetText, b.name, UnitName(u))
    local ok = pcall(function()
        b.hp:SetMinMaxValues(0, UnitHealthMax(u))
        b.hp:SetValue(UnitHealth(u))
    end)
    if not ok then b.hp:SetMinMaxValues(0, 1); b.hp:SetValue(1) end
    b.hp:SetStatusBarColor(colorFor(u, b.isTarget))
    local i = GetRaidTargetIndex and GetRaidTargetIndex(u)
    if i and not isSecret(i) and i > 0 then
        SetRaidTargetIconTexture(b.raid, i)
        b.raid:Show()
    else
        b.raid:Hide()
    end
end

local function style(b, isTarget)
    if b.mhStyled then return end
    b.mhStyled = true
    b.isTarget = isTarget
    if not InCombatLockdown() then b:RegisterForClicks("AnyUp") end
    local c = CreateFrame("Frame", nil, b, "BackdropTemplate")
    c:SetAllPoints()
    c:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    c:SetBackdropColor(0.05, 0.05, 0.05, 0.9)
    c:SetBackdropBorderColor(0, 0, 0, 1)
    b.hp = CreateFrame("StatusBar", nil, c)
    b.hp:SetStatusBarTexture(WHITE)
    b.hp:SetPoint("TOPLEFT", 1, -1)
    b.hp:SetPoint("BOTTOMRIGHT", -1, 1)
    local bg = b.hp:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.6)
    b.name = b.hp:CreateFontString(nil, "OVERLAY")
    b.name:SetFont(FONT, 11, "OUTLINE")
    b.name:SetPoint("LEFT", 4, 0)
    b.name:SetPoint("RIGHT", -20, 0)
    b.name:SetJustifyH("LEFT")
    b.name:SetWordWrap(false)
    b.raid = b.hp:CreateTexture(nil, "OVERLAY")
    b.raid:SetSize(16, 16)
    b.raid:SetPoint("RIGHT", -2, 0)
    b.raid:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    b.raid:Hide()
    b:HookScript("OnAttributeChanged", function(self, name) if name == "unit" then pcall(update, self) end end)
    buttons[#buttons + 1] = b
end

local function makeHeader(name, isTarget)
    local h = CreateFrame("Frame", name, UIParent, "SecureGroupHeaderTemplate")
    h:SetAttribute("template", "SecureUnitButtonTemplate")
    h:SetAttribute("initialConfigFunction", ([[
        self:SetWidth(%d)
        self:SetHeight(%d)
        self:SetAttribute("*type1", "target")
        self:GetParent():CallMethod("StyleButton", self:GetName())
    ]]):format(W, H))
    h.StyleButton = function(_, n) local b = _G[n]; if b then style(b, isTarget) end end
    h:SetAttribute("showRaid", true)
    h:SetAttribute("groupFilter", "MAINTANK")
    h:SetAttribute("point", "TOP")
    h:SetAttribute("yOffset", -GAP)
    h:SetAttribute("sortMethod", "INDEX")
    if isTarget then h:SetAttribute("unitsuffix", "target") end
    return h
end

function mod:OnEnable()
    ns.db.mainTanks = ns.db.mainTanks or {}
    db = ns.db.mainTanks
    if db.enabled == false then return end
    db.point = db.point or { "TOPLEFT", "UIParent", "TOPLEFT", 20, -260 }
    local function build()
        grip = CreateFrame("Frame", "MondhainMainTankGrip", UIParent)
        grip:SetSize(W * 2 + GAP, H * 4 + GAP * 3 + 16)
        local p = db.point
        grip:SetPoint(p[1], UIParent, p[3], p[4], p[5])
        local title = grip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        title:SetPoint("TOPLEFT", 2, 0)
        title:SetText("Haupttanks · Ziel")
        grip.title = title

        local tanks = makeHeader("MondhainMainTanks", false)
        local targets = makeHeader("MondhainMainTankTargets", true)
        tanks:SetPoint("TOPLEFT", grip, "TOPLEFT", 0, -14)
        targets:SetPoint("TOPLEFT", grip, "TOPLEFT", W + GAP, -14)
        -- nur im Schlachtzug
        RegisterStateDriver(tanks, "visibility", "[group:raid] show; hide")
        RegisterStateDriver(targets, "visibility", "[group:raid] show; hide")
        mod.tanks, mod.targets = tanks, targets
        hooksecurefunc(grip, "SetScale", ns.Timed("MainTanks Hook grip, SetScale Z.133", function(_, sc)
            if InCombatLockdown() then return end
            tanks:SetScale(sc or 1); targets:SetScale(sc or 1)
        end))
        if ns.MakeMovable then ns.MakeMovable(grip, db, "Haupttanks") end

        -- Ziele ändern sich ohne zuverlässige Ereignisse → regelmäßig nachsehen
        local acc = 0
        grip:SetScript("OnUpdate", ns.Timed("MainTanks OnUpdate Z.141", function(_, el)
            acc = acc + el
            if acc < 0.2 then return end
            acc = 0
            local any = false
            for _, b in ipairs(buttons) do
                if b:IsVisible() then pcall(update, b); if not b.isTarget then any = true end end
            end
            title:SetShown(any or ns.db.locked == false)
        end))
    end
    if InCombatLockdown() then ns.AfterCombat(build) else build() end
end
