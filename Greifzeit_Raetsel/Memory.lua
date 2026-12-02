-- Greifzeit – Rätsel: Mrgl-Memory (Ben 01.12.: „irgendwas Seichtes, Lustiges“)
--
-- 16 verdeckte Karten, 8 Pärchen. Zwei aufdecken – passen sie, bleiben sie offen
-- und der Bewohner gibt seinen Senf dazu. Kein Zeitdruck. Weniger Züge = besser.
-- Arcade-Look wie die anderen Rätsel.

local WHITE8 = "Interface\\Buttons\\WHITE8x8"
local FONT = "Fonts\\FRIZQT__.TTF"
local PINK, CYAN, YELL, GREEN = { 1, 0.18, 0.75 }, { 0.15, 0.95, 1 }, { 1, 0.92, 0.15 }, { 0.3, 1, 0.4 }

local CARDS = {
    { icon = "Interface\\Icons\\INV_Misc_Head_Murloc_01", name = "Murloc", quip = "Mrglglglgl!" },
    { icon = "Interface\\Icons\\Spell_Nature_Polymorph", name = "Schaf", quip = "Määäh! (Das war mal ein Magier.)" },
    { icon = "Interface\\Icons\\Spell_Magic_PolymorphPig", name = "Schwein", quip = "Oink. Auch verwandelt worden?" },
    { icon = "Interface\\Icons\\INV_Misc_Fish_02", name = "Fisch", quip = "Blubb. Frischer wird's heute nicht." },
    { icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01", name = "Schädel", quip = "Sein oder Nichtsein … geplündert." },
    { icon = "Interface\\Icons\\INV_Misc_Coin_01", name = "Gold", quip = "Gold! Gleich verflogen, versprochen." },
    { icon = "Interface\\Icons\\INV_Drink_05", name = "Bier", quip = "Prost! Nicht trinken und fliegen." },
    { icon = "Interface\\Icons\\Ability_Mount_Gryphon_01", name = "Greif", quip = "Greif dir das nächste Pärchen!" },
}
local MISS = { "Knapp daneben.", "Der Greif kichert.", "Mrgl? Nö.", "Fast! Also: nein.", "Nochmal, Held." }

local db, win, game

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

local function shuffle(seed)
    local deck = {}
    for i = 1, #CARDS do deck[#deck + 1] = i; deck[#deck + 1] = i end
    local s = seed % 2147483647
    if s <= 0 then s = s + 2147483646 end
    for i = #deck, 2, -1 do
        s = (s * 16807) % 2147483647
        local j = (s % i) + 1
        deck[i], deck[j] = deck[j], deck[i]
    end
    return deck
end

local function build()
    win = CreateFrame("Frame", "GreifzeitMemory", UIParent, "BackdropTemplate")
    win:SetSize(300, 430)
    local p = db.memoryPoint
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
        db.memoryPoint = { a, "UIParent", c, x, y }
    end)
    win:SetBackdrop({ bgFile = WHITE8 })
    win:SetBackdropColor(0.02, 0.05, 0.04, 0.97)
    local grad = win:CreateTexture(nil, "BACKGROUND", nil, 1)
    grad:SetAllPoints()
    grad:SetTexture(WHITE8)
    if grad.SetGradient and CreateColor then
        pcall(grad.SetGradient, grad, "VERTICAL", CreateColor(0.01, 0.04, 0.04, 1), CreateColor(0.04, 0.16, 0.14, 1))
    end
    for y = 0, 430, 3 do
        local ln = win:CreateTexture(nil, "BACKGROUND", nil, 3)
        ln:SetColorTexture(0, 0, 0, 0.22)
        ln:SetHeight(1)
        ln:SetPoint("TOPLEFT", 0, -y); ln:SetPoint("TOPRIGHT", 0, -y)
    end

    local outer = neonEdge(win, 0, GREEN, 3)
    neonEdge(win, 6, YELL, 2)
    local glow = CreateFrame("Frame", nil, win); glow:SetAllPoints()
    for _, t in ipairs(outer) do t:SetParent(glow) end
    local ag = glow:CreateAnimationGroup(); ag:SetLooping("BOUNCE")
    local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(1); a1:SetToAlpha(0.45); a1:SetDuration(0.7)
    ag:Play()

    local t1 = neonText(win, 24, GREEN); t1:SetPoint("TOP", 0, -18); t1:SetText("MRGL-MEMORY")
    local t2 = neonText(win, 24, PINK); t2:SetPoint("CENTER", t1, "CENTER", -2, 2); t2:SetText("MRGL-MEMORY")
    t2:SetAlpha(0.45); t2:SetDrawLayer("ARTWORK")
    win.hi = neonText(win, 11, YELL, "OUTLINE"); win.hi:SetPoint("TOP", t1, "BOTTOM", 0, -6)
    win.sub = neonText(win, 10, CYAN, "OUTLINE"); win.sub:SetPoint("TOP", win.hi, "BOTTOM", 0, -3)

    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)

    local S, G = 58, 8
    local gx, gy = (300 - (4 * S + 3 * G)) / 2, -86
    win.cards = {}
    for i = 1, 16 do
        local r, c = math.floor((i - 1) / 4), (i - 1) % 4
        local b = CreateFrame("Button", nil, win, "BackdropTemplate")
        b:SetSize(S, S)
        b:SetPoint("TOPLEFT", gx + c * (S + G), gy - r * (S + G))
        b:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("TOPLEFT", 4, -4); b.icon:SetPoint("BOTTOMRIGHT", -4, 4)
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.q = neonText(b, 26, PINK)
        b.q:SetPoint("CENTER")
        b.q:SetText("?")
        b:SetHighlightTexture(WHITE8)
        b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.12)
        b:SetScript("OnClick", function() if game then game:flip(i) end end)
        win.cards[i] = b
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
    btn("TAGESRÄTSEL", 16, 130, PINK, function() newGame(true) end)
    btn("NEUES SPIEL", 154, 130, GREEN, function() newGame(false) end)

    win.msg = neonText(win, 13, YELL, "OUTLINE")
    win.msg:SetPoint("BOTTOM", 0, 54)
    win.msg:SetWidth(280)
    local blink = win.msg:CreateAnimationGroup(); blink:SetLooping("BOUNCE")
    local b1 = blink:CreateAnimation("Alpha"); b1:SetFromAlpha(1); b1:SetToAlpha(0.2); b1:SetDuration(0.5)
    win.blink = blink
end

refresh = function()
    if not win then return end
    win.hi:SetText(("GEWONNEN  %d   ·   BESTER  %s ZÜGE"):format(db.memoryWins or 0, db.memoryBest and tostring(db.memoryBest) or "-"))
    win.sub:SetText(game and (((game.daily and ("TAGESRÄTSEL " .. game.daily)) or "FREIES SPIEL")
        .. ("   ·   ZÜGE %d   ·   PÄRCHEN %d/8"):format(game.moves, game.pairs)) or "")
    for i, b in ipairs(win.cards) do
        local open = game and (game.found[i] or game.up[1] == i or game.up[2] == i)
        if open then
            b.icon:SetTexture(CARDS[game.deck[i]].icon); b.icon:Show(); b.q:Hide()
            local fc = game.found[i] and GREEN or YELL
            b:SetBackdropColor(0.05, 0.08, 0.06, 1)
            b:SetBackdropBorderColor(fc[1], fc[2], fc[3], 1)
        else
            b.icon:Hide(); b.q:Show()
            b:SetBackdropColor(0.1, 0.02, 0.1, 1)
            b:SetBackdropBorderColor(PINK[1] * 0.6, PINK[2] * 0.6, PINK[3] * 0.6, 1)
        end
    end
    if game and game.pairs == 8 then
        win.msg:SetText(("ALLE GEFUNDEN!  %d ZÜGE"):format(game.moves))
        win.msg:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
        win.blink:Play()
    else
        win.blink:Stop(); win.msg:SetAlpha(1)
        win.msg:SetTextColor(YELL[1], YELL[2], YELL[3])
        win.msg:SetText(game and game.say or "")
    end
end

local Game = {}
Game.__index = Game
function Game:flip(i)
    if self.pairs == 8 or self.busy or self.found[i] or self.up[1] == i then return end
    if not self.up[1] then
        self.up[1] = i
        refresh()
        return
    end
    self.up[2] = i
    self.moves = self.moves + 1
    local a, b = self.deck[self.up[1]], self.deck[i]
    if a == b then
        self.found[self.up[1]], self.found[i] = true, true
        self.pairs = self.pairs + 1
        self.say = CARDS[a].name .. ": „" .. CARDS[a].quip .. "“"
        self.up = {}
        if self.pairs == 8 then
            db.memoryWins = (db.memoryWins or 0) + 1
            if not db.memoryBest or self.moves < db.memoryBest then db.memoryBest = self.moves end
            PlaySound(SOUNDKIT and SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01 or 3093)
        end
        refresh()
    else
        self.say = MISS[(self.moves % #MISS) + 1]
        self.busy = true
        refresh()
        C_Timer.After(1.0, function()
            self.up, self.busy = {}, nil
            refresh()
        end)
    end
end

newGame = function(daily)
    local d = date("%Y-%m-%d")
    local seed
    if daily then
        local y, m, dd = d:match("(%d+)-(%d+)-(%d+)")
        seed = tonumber(y) * 10000 + tonumber(m) * 100 + tonumber(dd) + 9001
    else
        seed = math.floor(GetTime() * 1000) + time()
    end
    game = setmetatable({ deck = shuffle(seed), found = {}, up = {}, moves = 0, pairs = 0,
        daily = daily and d or nil, say = "Zwei Karten aufdecken. Mrgl!" }, Game)
    if not win then build() end
    win:Show()
    refresh()
end

local function open()
    db = GreifzeitRaetselDB or {}
    GreifzeitRaetselDB = db
    db.last = "memory"
    if not win or not game then newGame(false) else win:Show(); refresh() end
end

GreifzeitRaetsel = GreifzeitRaetsel or { open = {} }
GreifzeitRaetsel.open.memory = open
