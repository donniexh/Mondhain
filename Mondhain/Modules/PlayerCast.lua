-- Mondhain – Zauberleiste über dem Spielerfenster (Ben 27.11. 15:49)
-- Für Gewänder mit castAtPlayer (Paladin): bündig über dem Spielerfenster,
-- genauso breit. Zeiten geheim (Forever im Kampf)? → Blizzards Leiste zeigt.

local _, ns = ...
local mod = ns.NewModule("PlayerCast")

local BAR = "Interface\\AddOns\\Mondhain\\media\\meter_balken"
local WHITE = "Interface\\Buttons\\WHITE8x8"
local H = 18
local f, sb, icon, name, time, spark
local cast = {}

local function wanted()
    local pal = ns.ActivePalette and ns.ActivePalette()
    return pal and pal.castAtPlayer
end

local function blizz(a)
    local h = _G.MondhainHolder_cast
    if h then h:SetAlpha(a) end
    for _, n in ipairs({ "PlayerCastingBarFrame", "CastingBarFrame" }) do
        local b = _G[n]
        if b then
            if b.SetIgnoreParentAlpha then b:SetIgnoreParentAlpha(false) end
            b:SetAlpha(a)
        end
    end
end

local function place()
    local pf = _G.MondhainUnit_player
    if not (f and pf) then return end
    f:ClearAllPoints()
    f:SetPoint("BOTTOMLEFT", pf, "TOPLEFT", 0, 3)
    f:SetPoint("BOTTOMRIGHT", pf, "TOPRIGHT", 0, 3)
    f:SetHeight(H)
end

local function build()
    f = CreateFrame("Frame", "MondhainPlayerCast", UIParent, "BackdropTemplate")
    f:SetFrameStrata("MEDIUM")
    f:SetBackdrop({ bgFile = WHITE })
    f:SetBackdropColor(0.04, 0.035, 0.03, 0.85)
    if ns.WoodFrame then ns.WoodFrame(f, 12) end
    icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetSize(H - 4, H - 4)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    sb = CreateFrame("StatusBar", nil, f)
    sb:SetPoint("TOPLEFT", icon, "TOPRIGHT", 2, 0)
    sb:SetPoint("BOTTOMRIGHT", -2, 2)
    sb:SetStatusBarTexture(BAR)
    sb:SetMinMaxValues(0, 1)
    spark = sb:CreateTexture(nil, "OVERLAY")
    spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
    spark:SetBlendMode("ADD")
    spark:SetSize(14, H * 1.6)
    name = sb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    name:SetPoint("LEFT", 4, 0)
    name:SetShadowOffset(1, -1)
    time = sb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    time:SetPoint("RIGHT", -4, 0)
    time:SetShadowOffset(1, -1)
    name:SetPoint("RIGHT", time, "LEFT", -4, 0)
    name:SetJustifyH("LEFT")
    f:Hide()
    f:SetScript("OnUpdate", ns.Timed("PlayerCast OnUpdate Z.68", function(self, el)
        if cast.fade then
            cast.fade = cast.fade - el
            self:SetAlpha(math.max(0, cast.fade / 0.4))
            if cast.fade <= 0 then cast.fade = nil; self:Hide(); self:SetAlpha(1) end
            return
        end
        if not cast.startMS then return end
        local now = GetTime() * 1000
        local d = cast.endMS - cast.startMS
        if d <= 0 then return end
        local p = (now - cast.startMS) / d
        if p > 1 then p = 1 end
        if cast.kind == "channel" then p = 1 - p end
        sb:SetValue(p)
        spark:SetPoint("CENTER", sb, "LEFT", sb:GetWidth() * p, 0)
        time:SetFormattedText("%.1f", math.max(0, (cast.endMS - now) / 1000))
    end))
    place()
end

local function info()
    local n, _, tex, st, en, _, _, notInt = UnitCastingInfo("player")
    if n then return "cast", n, tex, st, en, notInt end
    n, _, tex, st, en, _, notInt = UnitChannelInfo("player")
    if n then return "channel", n, tex, st, en, notInt end
end

local function start()
    if not f then return end
    local kind, n, tex, st, en, notInt = info()
    if not kind then return end
    if ns.isSecret(st) or ns.isSecret(en) or ns.isSecret(n) then
        f:Hide(); blizz(1)              -- Forever hält die Zeiten geheim
        return
    end
    blizz(0)
    place()
    cast.kind, cast.startMS, cast.endMS, cast.fade = kind, st, en, nil
    local r, g, b = ns.Accent()
    if kind == "channel" then r, g, b = 0.55, 0.75, 1.0 end
    if notInt then r, g, b = 0.6, 0.6, 0.6 end
    sb:SetStatusBarColor(r, g, b)
    icon:SetTexture(tex)
    name:SetText(n)
    spark:Show()
    f:SetAlpha(1)
    f:Show()
end

local function stop(failed)
    if not f or not f:IsShown() then return end
    cast.startMS = nil
    spark:Hide()
    if failed then
        sb:SetStatusBarColor(0.85, 0.2, 0.15)
        sb:SetValue(1)
        time:SetText("")
        name:SetText("Unterbrochen")
    else
        sb:SetValue(cast.kind == "channel" and 0 or 1)
    end
    cast.fade = 0.4
end

function mod:OnEnable()
    if not wanted() then return end
    build()
    C_Timer.After(1.6, function() blizz(0) end)
    local function onStart(_, unit) if unit == "player" then start() end end
    local function onStop(_, unit) if unit == "player" then stop(false) end end
    local function onFail(_, unit) if unit == "player" then stop(true) end end
    ns.RegisterUnitEvent("UNIT_SPELLCAST_START", "player", onStart)
    ns.RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player", onStart)
    ns.RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player", onStop)
    ns.RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", onStop)
    ns.RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player", onFail)
    ns.RegisterUnitEvent("UNIT_SPELLCAST_DELAYED", "player", function(_, unit)
        if unit ~= "player" or not cast.startMS then return end
        local _, _, _, st, en = info()
        if st and not ns.isSecret(st) then cast.startMS, cast.endMS = st, en end
    end)
    ns.RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "player", function(_, unit)
        if unit ~= "player" or not cast.startMS then return end
        local _, _, _, st, en = info()
        if st and not ns.isSecret(st) then cast.startMS, cast.endMS = st, en end
    end)
    -- Spielerfenster verschoben/skaliert → mitgehen
    C_Timer.NewTicker(2, ns.Timed("PlayerCast Ticker place", place))
end
