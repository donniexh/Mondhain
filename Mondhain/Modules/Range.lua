-- Mondhain – Reichweite an Ziel, Fokus, Ziel des Ziels, Begleiter (Ben 27.11. 23:04)
-- · außer Reichweite: Fenster wird blass
-- · am Zielfenster eine kleine Angabe: „≤ 5 m“, „≤ 30 m“, „> 40 m“ …
-- Gemessen wird wie bei den bekannten Reichweiten-Bibliotheken: man fragt das
-- Spiel bei Zaubern mit bekannter Reichweite, ob das Ziel drin ist.

local _, ns = ...
local mod = ns.NewModule("Range")
ns.Range = mod
local db

-- Zauber je Klasse (deutsche Namen); Reichweite liest das Spiel selbst aus
local SPELLS = {
    DRUID = { "Klaue", "Zermalmen", "Knurren", "Zorn", "Mondfeuer", "Feenfeuer", "Wucherwurzeln",
              "Heilende Berührung", "Nachwachsen", "Verjüngung", "Mal der Wildnis" },
    PALADIN = { "Kreuzfahrerstoß", "Richturteil", "Hammer der Gerechtigkeit", "Exorzismus",
                "Heiliges Licht", "Lichtblitz", "Segen der Macht", "Läuterung" },
    PRIEST = { "Schattenwort: Schmerz", "Göttliche Pein", "Blitzheilung", "Machtwort: Seelenstärke" },
    MAGE = { "Feuerball", "Frostblitz", "Arkane Intelligenz" },
    WARRIOR = { "Heldenhafter Stoß", "Spott", "Abfangen", "Schießen" },
    HUNTER = { "Zuverlässiger Schuss", "Arkaner Schuss", "Raptorstoß" },
    ROGUE = { "Finsterer Stoß", "Werfen", "Schießen" },
    WARLOCK = { "Schattenblitz", "Verderbnis", "Lebensentzug" },
    SHAMAN = { "Blitzschlag", "Erdschock", "Welle der Heilung" },
}

local checks                         -- { { r = Meter, spell = name }, … } aufsteigend
local function build()
    checks = {}
    local _, class = UnitClass("player")
    for _, n in ipairs(SPELLS[class] or {}) do
        local r
        if C_Spell and C_Spell.GetSpellInfo then
            local ok, info = pcall(C_Spell.GetSpellInfo, n)
            if ok and type(info) == "table" then r = info.maxRange; if (r or 0) == 0 and info.spellID then r = 5 end end
        elseif GetSpellInfo then
            local name, _, _, _, _, maxR = GetSpellInfo(n)
            if name then r = (maxR and maxR > 0) and maxR or 5 end
        end
        if r and not ns.isSecret(r) then checks[#checks + 1] = { r = r, spell = n } end
    end
    table.sort(checks, function(a, b) return a.r < b.r end)
end

local function inRange(spell, unit)
    local f = (C_Spell and C_Spell.IsSpellInRange) or IsSpellInRange
    if not f then return nil end
    local ok, v = pcall(f, spell, unit)
    if not ok or v == nil or ns.isSecret(v) then return nil end
    return v == true or v == 1
end

-- liefert minR, maxR (Meter) oder nil
function mod:Measure(unit)
    if not (checks and UnitExists(unit)) then return end
    local lo, hi
    for _, c in ipairs(checks) do
        local v = inRange(c.spell, unit)
        if v == true then
            if not hi or c.r < hi then hi = c.r end
        elseif v == false then
            if not lo or c.r > lo then lo = c.r end
        end
    end
    -- ohne Zauber: Handels-/Folgeabstand (außerhalb des Kampfs zuverlässig)
    if not hi and not lo and CheckInteractDistance and not InCombatLockdown() then
        local ok, near = pcall(CheckInteractDistance, unit, 2)
        if ok and near then hi = 11 end
        local ok2, follow = pcall(CheckInteractDistance, unit, 4)
        if ok2 then if follow then hi = hi or 28 else lo = 28 end end
    end
    return lo, hi
end

-- für Gruppenfenster (Ben 28.11.): true = außer Reichweite, false = drin, nil = unbekannt
function mod:IsOut(unit)
    if not checks or not UnitExists(unit) or UnitIsUnit(unit, "player") then return false end
    if UnitInRange then
        local ok, r, checked = pcall(UnitInRange, unit)
        if ok and not ns.isSecret(r) and not ns.isSecret(checked) and checked then return not r end
    end
    local lo, hi = mod:Measure(unit)
    if hi then return false end
    if lo then return true end
    return nil
end
function mod:Fade() return (db and db.fade) or 0.35 end
function mod:On() return db and db.enabled ~= false end

local FRAMES = { target = true, focus = true, targettarget = true, pet = true }
local labels = {}

local function label(f)
    if labels[f] then return labels[f] end
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    t:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -2, 2)
    t:SetShadowOffset(1, -1)
    labels[f] = t
    return t
end

local function update()
    if not checks then return end
    for unit in pairs(FRAMES) do
        local f = _G["MondhainUnit_" .. unit]
        if f and f:IsShown() and UnitExists(unit) and not UnitIsUnit(unit, "player") then
            local lo, hi = mod:Measure(unit)
            local out = (lo and not hi)
            f:SetAlpha(out and (db.fade or 0.35) or 1)
            if unit == "target" and db.text == true then
                local t = label(f)
                if hi then
                    t:SetText(("≤ %d m"):format(hi))
                    if hi <= 5 then t:SetTextColor(0.4, 1, 0.4)
                    elseif hi <= 30 then t:SetTextColor(1, 0.85, 0.3)
                    else t:SetTextColor(1, 0.55, 0.25) end
                elseif lo then
                    t:SetText(("> %d m"):format(lo))
                    t:SetTextColor(1, 0.3, 0.25)
                else
                    t:SetText("")
                end
                t:Show()
            end
        elseif f then
            f:SetAlpha(1)
            if labels[f] then labels[f]:Hide() end
        end
    end
end

function mod:OnEnable()
    ns.db.range = ns.db.range or {}
    db = ns.db.range
    if db.enabled == false then return end
    build()
    ns.RegisterEvent("SPELLS_CHANGED", build)
    ns.RegisterEvent("LEARNED_SPELL_IN_TAB", build)
    local acc = 0
    local f = CreateFrame("Frame")
    f:SetScript("OnUpdate", ns.Timed("Range OnUpdate Z.141", function(_, el)
        acc = acc + el
        if acc < 0.2 then return end
        acc = 0
        pcall(update)
    end))
end
