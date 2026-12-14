-- Mondhain – Blizzards Schadensmesser im Mondhain-Look (Ben 26.11. 15:40)
--  · Blizzards Rahmen und Hintergrund aus, dafür dunkle Tafel + Gewand-Rahmen
--    (Druide Holz, Paladin Gold – über ns.WoodFrame/palette.frame)
--  · Balken bekommen Mondhains Balken-Textur, Klassenfarben bleiben
--  · Schrift mit Schatten, Überschrift in Akzentfarbe
-- Werte werden nie gelesen (Forever hält sie geheim) – nur das Aussehen.
-- Aus: Optionen → Kampf oder /mh meterlook

local _, ns = ...
local mod = ns.NewModule("MeterSkin")
ns.MeterSkin = mod

local BAR = "Interface\\AddOns\\Mondhain\\media\\meter_balken"
local WHITE = "Interface\\Buttons\\WHITE8x8"
local db
local done = setmetatable({}, { __mode = "k" })

local function on() return db and db.enabled ~= false end

local function isBlizzBorder(r)
    if not r.GetObjectType or r:GetObjectType() ~= "Texture" then return false end
    local layer = r:GetDrawLayer()
    return layer == "BACKGROUND" or layer == "BORDER"
end

-- Rahmen eines Fensters ersetzen
local function skinWindow(f)
    if done[f] or (f.IsForbidden and f:IsForbidden()) then return end
    done[f] = true
    if f.NineSlice then f.NineSlice:SetAlpha(0) end
    if f.Background then f.Background:SetAlpha(0) end
    if f.Bg then f.Bg:SetAlpha(0) end
    for _, r in ipairs({ f:GetRegions() }) do
        if isBlizzBorder(r) then r:SetAlpha(0) end
    end
    local bg = CreateFrame("Frame", nil, f, "BackdropTemplate")
    bg:SetAllPoints()
    bg:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
    bg:SetBackdrop({ bgFile = WHITE })
    bg:SetBackdropColor(0.04, 0.035, 0.03, 0.82)
    f.mhMeterBg = bg
    ns.WoodFrame(bg, 18)
end

local function skinBar(sb)
    if done[sb] then return end
    done[sb] = true
    local t = sb:GetStatusBarTexture()
    local layer = t and t:GetDrawLayer() or "ARTWORK"
    sb:SetStatusBarTexture(BAR)
    t = sb:GetStatusBarTexture()
    if t then t:SetDrawLayer(layer) end
    -- dunkle Rinne unter dem Balken
    local back = sb:CreateTexture(nil, "BACKGROUND", nil, -7)
    back:SetAllPoints()
    back:SetTexture(BAR)
    back:SetVertexColor(0.10, 0.09, 0.08, 0.85)
end

local function skinText(fs, header)
    if done[fs] then return end
    done[fs] = true
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 1)
    if header then
        local r, g, b = ns.Accent()
        fs:SetTextColor(r, g, b)
    end
end

-- alles unter einem Fenster durchgehen (Balken entstehen beim Scrollen neu)
-- Ben 14.12.: ohne Tabellen ({ f:GetRegions() } erzeugte ~45 KB Müll je Durchlauf)
local walk
local function eachRegion(hdr, ...)
    for i = 1, select("#", ...) do
        local r = select(i, ...)
        if r.GetObjectType and r:GetObjectType() == "FontString" then skinText(r, hdr) end
    end
end
local function eachChild(depth, hz, ...)
    for i = 1, select("#", ...) do walk((select(i, ...)), depth, hz) end
end
walk = function(f, depth, headerZone)
    if depth > 7 or (f.IsForbidden and f:IsForbidden()) then return end
    local ot = f.GetObjectType and f:GetObjectType()
    if ot == "StatusBar" then skinBar(f) end
    if f.GetRegions then eachRegion(headerZone and depth <= 2, f:GetRegions()) end
    if f.GetChildren then eachChild(depth + 1, headerZone and depth < 2, f:GetChildren()) end
end

function mod:Scan()
    if not on() then return end
    local any = false
    for i = 1, 6 do
        local w = _G["DamageMeterSessionWindow" .. i]
        if w and w:IsShown() then
            any = true
            pcall(skinWindow, w)
            pcall(walk, w, 0, true)
        end
    end
    -- ältere Fassung: nur ein Fenster „DamageMeter“
    local m = _G.DamageMeter
    if not any and m and m:IsShown() then
        pcall(skinWindow, m)
        pcall(walk, m, 0, true)
    end
end

function mod:OnEnable()
    ns.db.meterSkin = ns.db.meterSkin or {}
    db = ns.db.meterSkin
    if not on() then return end
    local acc = 0
    local f = CreateFrame("Frame")
    f:SetScript("OnUpdate", ns.Timed("MeterSkin OnUpdate Z.109", function(_, el)
        acc = acc + el
        if acc < 2 then return end   -- Ben 14.12.: war 0,5 s (22 KB Müll/s)
        acc = 0
        mod:Scan()
    end))
end
