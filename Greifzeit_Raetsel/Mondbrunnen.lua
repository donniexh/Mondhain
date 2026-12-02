-- Greifzeit – Rätsel: Mondbrunnen (Ben 01.12.)
--
-- 5 × 5 Mondsteine um einen Brunnen. Ein Klick auf einen Stein schaltet ihn um –
-- und seine vier Nachbarn (oben, unten, links, rechts) gleich mit.
-- Ziel: alle Steine leuchten, dann füllt sich der Brunnen mit Mondlicht.
-- PAR = mit so vielen Klicks ist es lösbar. Tagesrätsel für alle gleich.
-- Arcade-Look wie das Runenschloss.

local N = 5
local WHITE8 = "Interface\\Buttons\\WHITE8x8"
local CIRCLE = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local FONT = "Fonts\\FRIZQT__.TTF"
local PINK, CYAN, YELL = { 1, 0.18, 0.75 }, { 0.15, 0.95, 1 }, { 1, 0.92, 0.15 }
local MOON = { 0.75, 0.9, 1 }

local db, win, game

local function today() return date("%Y-%m-%d") end
local function rng(seed)
    local s = seed % 2147483647
    if s <= 0 then s = s + 2147483646 end
    return function(n) s = (s * 16807) % 2147483647; return (s % n) + 1 end
end
local function daySeed(d)
    local y, m, dd = d:match("(%d+)-(%d+)-(%d+)")
    return tonumber(y) * 10000 + tonumber(m) * 100 + tonumber(dd) + 4242
end

local function toggle(b, r, c)
    for _, d in ipairs({ { 0, 0 }, { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
        local rr, cc = r + d[1], c + d[2]
        if rr >= 1 and rr <= N and cc >= 1 and cc <= N then
            local k = (rr - 1) * N + cc
            b[k] = not b[k]
        end
    end
end
local function allLit(b) for k = 1, N * N do if not b[k] then return false end end return true end

-- aus dem gelösten Brunnen rückwärts verwürfeln → immer lösbar, PAR ≤ Zahl der Klicks
local function makeBoard(seed, presses)
    local r = rng(seed)
    local b = {}
    for k = 1, N * N do b[k] = true end
    local used = {}
    local n = 0
    while n < presses do
        local k = r(N * N)
        if not used[k] then
            used[k] = true
            n = n + 1
            toggle(b, math.floor((k - 1) / N) + 1, (k - 1) % N + 1)
        end
    end
    if allLit(b) then toggle(b, 3, 3) ; n = n + 1 end
    return b, n
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local function neonText(parent, size, c, outline)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, outline or "THICKOUTLINE")
    fs:SetTextColor(c[1], c[2], c[3])
    fs:SetShadowColor(c[1] * 0.5, c[2] * 0.5, c[3] * 0.5, 0.9)
    fs:SetShadowOffset(2, -2)
    return fs
end
local function neonEdge(f, inset, c, th)
    local out = {}
    local function bar(p1, p2, horiz, ox, oy)
        local x = f:CreateTexture(nil, "BORDER")
        x:SetColorTexture(c[1], c[2], c[3], 1)
        x:SetPoint(p1, f, p1, ox, oy)
        x:SetPoint(p2, f, p2, horiz and -inset or ox, horiz and oy or inset)
        if horiz then x:SetHeight(th) else x:SetWidth(th) end
        out[#out + 1] = x
    end
    bar("TOPLEFT", "TOPRIGHT", true, inset, -inset)
    bar("BOTTOMLEFT", "BOTTOMRIGHT", true, inset, inset)
    bar("TOPLEFT", "BOTTOMLEFT", false, inset, -inset)
    bar("TOPRIGHT", "BOTTOMRIGHT", false, -inset, -inset)
    return out
end

local refresh, newGame

local function build()
    win = CreateFrame("Frame", "GreifzeitMondbrunnen", UIParent, "BackdropTemplate")
    win:SetSize(300, 450)
    local p = db.brunnenPoint
    if p then win:SetPoint(p[1], UIParent, p[3], p[4], p[5]) else win:SetPoint("RIGHT", UIParent, "RIGHT", -240, 40) end
    win:SetFrameStrata("HIGH")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local a, _, c, x, y = self:GetPoint(1)
        db.brunnenPoint = { a, "UIParent", c, x, y }
    end)
    win:SetBackdrop({ bgFile = WHITE8 })
    win:SetBackdropColor(0.02, 0.02, 0.08, 0.97)
    local grad = win:CreateTexture(nil, "BACKGROUND", nil, 1)
    grad:SetAllPoints()
    grad:SetTexture(WHITE8)
    if grad.SetGradient and CreateColor then
        pcall(grad.SetGradient, grad, "VERTICAL", CreateColor(0.01, 0.02, 0.06, 1), CreateColor(0.08, 0.05, 0.22, 1))
    end
    for y = 0, 450, 3 do
        local ln = win:CreateTexture(nil, "BACKGROUND", nil, 3)
        ln:SetColorTexture(0, 0, 0, 0.22)
        ln:SetHeight(1)
        ln:SetPoint("TOPLEFT", 0, -y); ln:SetPoint("TOPRIGHT", 0, -y)
    end
    -- Vollmond hinter dem Titel
    local moon = win:CreateTexture(nil, "BACKGROUND", nil, 2)
    moon:SetTexture(CIRCLE); moon:SetSize(110, 110); moon:SetPoint("TOP", 0, 34)
    moon:SetVertexColor(0.6, 0.75, 1, 0.25)

    local outer = neonEdge(win, 0, CYAN, 3)
    neonEdge(win, 6, PINK, 2)
    local glow = CreateFrame("Frame", nil, win); glow:SetAllPoints()
    for _, t in ipairs(outer) do t:SetParent(glow) end
    local ag = glow:CreateAnimationGroup(); ag:SetLooping("BOUNCE")
    local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(1); a1:SetToAlpha(0.45); a1:SetDuration(1.1)
    ag:Play()

    local t1 = neonText(win, 24, CYAN); t1:SetPoint("TOP", 0, -18); t1:SetText("MONDBRUNNEN")
    local t2 = neonText(win, 24, PINK); t2:SetPoint("CENTER", t1, "CENTER", -2, 2); t2:SetText("MONDBRUNNEN")
    t2:SetAlpha(0.45); t2:SetDrawLayer("ARTWORK")
    win.hi = neonText(win, 11, YELL, "OUTLINE"); win.hi:SetPoint("TOP", t1, "BOTTOM", 0, -6)
    win.sub = neonText(win, 10, CYAN, "OUTLINE"); win.sub:SetPoint("TOP", win.hi, "BOTTOM", 0, -3)
    local hint = neonText(win, 10, PINK, "OUTLINE"); hint:SetPoint("TOP", win.sub, "BOTTOM", 0, -6)
    hint:SetText("KLICK SCHALTET STEIN + NACHBARN · ALLE ZUM LEUCHTEN BRINGEN")
    hint:SetWidth(280)

    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)

    -- Brunnen in der Mitte (füllt sich beim Lösen)
    local S, G = 44, 6
    local gridW = N * S + (N - 1) * G
    local gx, gy = (300 - gridW) / 2, -118
    win.pool = win:CreateTexture(nil, "BACKGROUND", nil, 4)
    win.pool:SetTexture(CIRCLE)
    win.pool:SetSize(gridW + 16, gridW + 16)
    win.pool:SetPoint("TOPLEFT", gx - 8, gy + 8)
    win.stones = {}
    for r = 1, N do
        for c = 1, N do
            local k = (r - 1) * N + c
            local b = CreateFrame("Button", nil, win)
            b:SetSize(S, S)
            b:SetPoint("TOPLEFT", gx + (c - 1) * (S + G), gy - (r - 1) * (S + G))
            b.halo = b:CreateTexture(nil, "BACKGROUND")
            b.halo:SetTexture(CIRCLE); b.halo:SetPoint("CENTER"); b.halo:SetSize(S + 14, S + 14)
            b.halo:SetBlendMode("ADD")
            b.disc = b:CreateTexture(nil, "ARTWORK")
            b.disc:SetTexture(CIRCLE); b.disc:SetAllPoints()
            b.core = b:CreateTexture(nil, "OVERLAY")
            b.core:SetTexture(CIRCLE); b.core:SetPoint("CENTER"); b.core:SetSize(S * 0.45, S * 0.45)
            b.core:SetBlendMode("ADD")
            b:SetHighlightTexture(CIRCLE)
            b:GetHighlightTexture():SetVertexColor(1, 0.3, 0.8, 0.35)
            b:SetScript("OnClick", function()
                if not game or game.won then return end
                toggle(game.board, r, c)
                game.moves = game.moves + 1
                if allLit(game.board) then
                    game.won = true
                    db.brunnenSolved = (db.brunnenSolved or 0) + 1
                    if game.daily then
                        db.brunnenDaily = db.brunnenDaily or {}
                        db.brunnenDaily[game.daily] = game.moves
                    end
                    if not db.brunnenBest or game.moves - game.par < db.brunnenBest then
                        db.brunnenBest = game.moves - game.par
                    end
                    PlaySound(SOUNDKIT and SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01 or 3093)
                end
                refresh()
            end)
            win.stones[k] = b
        end
    end

    local function btn(text, x, w, col, fn)
        local bt = CreateFrame("Button", nil, win, "BackdropTemplate")
        bt:SetSize(w, 26)
        bt:SetPoint("BOTTOMLEFT", x, 16)
        bt:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
        bt:SetBackdropColor(col[1] * 0.15, col[2] * 0.15, col[3] * 0.15, 0.95)
        bt:SetBackdropBorderColor(col[1], col[2], col[3], 1)
        local t = neonText(bt, 12, col, "OUTLINE"); t:SetPoint("CENTER"); t:SetText(text)
        bt:SetHighlightTexture(WHITE8)
        bt:GetHighlightTexture():SetVertexColor(col[1], col[2], col[3], 0.25)
        bt:SetScript("OnClick", fn)
        return bt
    end
    btn("NOCHMAL", 16, 84, YELL, function()
        if game then
            game.board = {}
            for k, v in ipairs(game.start) do game.board[k] = v end
            game.moves, game.won = 0, nil
            refresh()
        end
    end)
    btn("TAGESRÄTSEL", 104, 112, PINK, function() newGame(true) end)
    btn("NEU", 220, 64, CYAN, function() newGame(false) end)

    win.msg = neonText(win, 15, YELL)
    win.msg:SetPoint("BOTTOM", 0, 52)
    local blink = win.msg:CreateAnimationGroup(); blink:SetLooping("BOUNCE")
    local b1 = blink:CreateAnimation("Alpha"); b1:SetFromAlpha(1); b1:SetToAlpha(0.15); b1:SetDuration(0.5)
    win.blink = blink
end

refresh = function()
    if not win then return end
    win.hi:SetText(("GELÖST  %d   ·   BESTER  %s"):format(db.brunnenSolved or 0,
        db.brunnenBest and (db.brunnenBest <= 0 and "PAR" or ("PAR+" .. db.brunnenBest)) or "-"))
    win.sub:SetText(game and (((game.daily and ("TAGESRÄTSEL " .. game.daily)) or "FREIES SPIEL")
        .. ("   ·   ZÜGE %d / PAR %d"):format(game.moves, game.par)) or "")
    local lit = 0
    for k, b in ipairs(win.stones) do
        local on = game and game.board[k]
        if on then
            lit = lit + 1
            b.disc:SetVertexColor(MOON[1], MOON[2], MOON[3], 1)
            b.core:SetVertexColor(1, 1, 1, 0.9); b.core:Show()
            b.halo:SetVertexColor(CYAN[1], CYAN[2], CYAN[3], 0.45); b.halo:Show()
        else
            b.disc:SetVertexColor(0.16, 0.08, 0.28, 1)
            b.core:Hide()
            b.halo:Hide()
        end
    end
    -- Brunnen füllt sich mit dem Anteil leuchtender Steine
    local share = lit / (N * N)
    win.pool:SetVertexColor(0.3 + 0.5 * share, 0.5 + 0.4 * share, 1, 0.08 + 0.3 * share)
    if game and game.won then
        local d = game.moves - game.par
        win.msg:SetText(d <= 0 and "VOLLMOND!  PAR GESCHAFFT" or ("VOLLMOND!  PAR+" .. d))
        win.blink:Play()
    else
        win.blink:Stop(); win.msg:SetAlpha(1)
        win.msg:SetText(game and game.moves == 0 and "PRESS START" or "")
        if game and game.moves == 0 then win.blink:Play() end
    end
end

newGame = function(daily)
    local seed, d = nil, today()
    if daily then
        seed = daySeed(d)
    else
        seed = math.floor(GetTime() * 1000) + time()
    end
    local b, par = makeBoard(seed, 6 + (seed % 4))      -- 6–9 verwürfelte Klicks
    local start = {}
    for k, v in ipairs(b) do start[k] = v end
    game = { board = b, start = start, par = par, moves = 0, daily = daily and d or nil }
    if not win then build() end
    win:Show()
    refresh()
end

local function open()
    db = GreifzeitRaetselDB or {}
    GreifzeitRaetselDB = db
    db.last = "brunnen"
    if not win or not game then
        newGame(not (db.brunnenDaily and db.brunnenDaily[today()]))
    else
        win:Show()
        refresh()
    end
end

GreifzeitRaetsel = GreifzeitRaetsel or { open = {} }
GreifzeitRaetsel.open.brunnen = open
