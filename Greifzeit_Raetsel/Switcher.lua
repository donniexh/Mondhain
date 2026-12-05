-- Greifzeit – Rätsel: Spiele-Leiste (Ben 03.12.)
-- Über jedem Rätselfenster eine kleine Reiter-Leiste: ein Klick wechselt das
-- Spiel (das aktuelle Fenster geht zu, das neue öffnet an derselben Stelle).

local GAMES = {
    { "schloss", "Schloss", "GreifzeitRunenschloss" },
    { "duell", "Taverne", "GreifzeitDuell" },
    { "guessr", "Raten", "GreifzeitGuessr" },
    { "murloc", "Murlocs", "GreifzeitMurloc" },
    { "garten", "Garten", "GreifzeitGarten" },
    { "grab", "Grab", "GreifzeitGrab" },
}
local WHITE8 = "Interface\\Buttons\\WHITE8x8"
local FONT = "Fonts\\FRIZQT__.TTF"
local CYAN, PINK = { 0.15, 0.95, 1 }, { 1, 0.18, 0.75 }

local function frameOf(k)
    for _, g in ipairs(GAMES) do if g[1] == k then return _G[g[3]] end end
end

local function switchTo(from, to)
    local src = frameOf(from)
    local fn = GreifzeitRaetsel and GreifzeitRaetsel.open[to]
    if not fn then return end
    local pt
    if src and src:IsShown() then
        local l, t = src:GetLeft(), src:GetTop()
        if l and t then pt = { l, t } end
        src:Hide()
    end
    fn()
    local dst = frameOf(to)
    if dst and pt then
        dst:ClearAllPoints()
        dst:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", pt[1], pt[2])
    end
end

local function attach(k)
    local win = frameOf(k)
    if not win or win.mhTabs then return end
    local bar = CreateFrame("Frame", nil, win)
    bar:SetHeight(20)
    bar:SetPoint("BOTTOMLEFT", win, "TOPLEFT", 4, 0)
    bar:SetPoint("BOTTOMRIGHT", win, "TOPRIGHT", -4, 0)
    local n = #GAMES
    local w = (win:GetWidth() - 8 - (n - 1) * 2) / n
    for i, g in ipairs(GAMES) do
        local b = CreateFrame("Button", nil, bar, "BackdropTemplate")
        b:SetSize(w, g[1] == k and 20 or 17)
        b:SetPoint("BOTTOMLEFT", (i - 1) * (w + 2), 0)
        b:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 })
        local on = g[1] == k
        local c = on and PINK or CYAN
        b:SetBackdropColor(c[1] * (on and 0.35 or 0.12), c[2] * (on and 0.35 or 0.12), c[3] * (on and 0.35 or 0.12), 0.95)
        b:SetBackdropBorderColor(c[1], c[2], c[3], on and 1 or 0.6)
        local t = b:CreateFontString(nil, "OVERLAY")
        t:SetFont(FONT, 10, "OUTLINE")
        t:SetPoint("CENTER", 0, 0)
        t:SetText(g[2]:upper())
        t:SetTextColor(c[1], c[2], c[3])
        b:SetHighlightTexture(WHITE8)
        b:GetHighlightTexture():SetVertexColor(c[1], c[2], c[3], 0.2)
        if not on then b:SetScript("OnClick", function() switchTo(k, g[1]) end) end
    end
    win.mhTabs = bar
end

-- nach jedem Öffnen die Leiste anbringen
local wrapped
local function wrap()
    if wrapped or not GreifzeitRaetsel then return end
    wrapped = true
    for _, g in ipairs(GAMES) do
        local k = g[1]
        local orig = GreifzeitRaetsel.open[k]
        if orig then
            GreifzeitRaetsel.open[k] = function(...)
                orig(...)
                pcall(attach, k)
            end
        end
    end
end
wrap()

-- zuletzt gespieltes Spiel gibt es nicht mehr → Runenschloss
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    local db = GreifzeitRaetselDB
    if db and db.last and not (GreifzeitRaetsel.open[db.last]) then db.last = "schloss" end
end)

-- Fenster, die ohne die obigen Wege geöffnet wurden (z. B. Menü „Runenschloss“),
-- bekommen die Leiste beim nächsten Blick
C_Timer.NewTicker(1, function()
    for _, g in ipairs(GAMES) do
        local w = _G[g[3]]
        if w and not w.mhTabs and w:IsShown() then pcall(attach, g[1]) end
    end
end)
