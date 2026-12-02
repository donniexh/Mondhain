-- Greifzeit – Rätsel: Tavernenzauber (Ben 01.12.: Kartenspiel nach Art von
-- Triple Triad, mit WoW-Bildern). Eigene Umsetzung, eigener Name.
--
-- 3 × 3 Felder, jeder hat 5 Karten. Jede Karte hat vier Werte (oben, rechts,
-- unten, links; A = 10). Legst du eine Karte neben eine gegnerische und dein Wert
-- zu ihr hin ist höher als ihrer zu dir, wird sie deine. Am Ende zählt, wem mehr
-- Karten gehören (Brett + Hand). Gegner: der Wirt. Gewinnst du, darfst du eine
-- seiner Karten behalten – so wächst deine Sammlung.

local WHITE8 = "Interface\\Buttons\\WHITE8x8"
local FONT = "Fonts\\FRIZQT__.TTF"
local I = "Interface\\Icons\\"
local BLUE, RED = { 0.2, 0.55, 1 }, { 1, 0.25, 0.25 }
local PINK, CYAN, YELL, GREEN = { 1, 0.18, 0.75 }, { 0.15, 0.95, 1 }, { 1, 0.92, 0.15 }, { 0.3, 1, 0.4 }

-- id = { Name, Bild, oben, rechts, unten, links }   (Stufe 1 schwach … 5 stark)
local CARDS = {
    -- Stufe 1
    { "Murloc", I .. "INV_Misc_Head_Murloc_01", 1, 4, 1, 5 },
    { "Krabbe", I .. "Ability_Hunter_Pet_Crab", 5, 1, 1, 3 },
    { "Eber", I .. "Ability_Hunter_Pet_Boar", 1, 3, 3, 5 },
    { "Fledermaus", I .. "Ability_Hunter_Pet_Bat", 6, 1, 1, 2 },
    { "Wichtel", I .. "Spell_Shadow_SummonImp", 2, 3, 1, 5 },
    { "Schaf", I .. "Spell_Nature_Polymorph", 2, 1, 4, 4 },
    -- Stufe 2
    { "Wolf", I .. "Ability_Hunter_Pet_Wolf", 1, 5, 4, 1 },
    { "Spinne", I .. "Ability_Hunter_Pet_Spider", 6, 1, 4, 3 },
    { "Hyäne", I .. "Ability_Hunter_Pet_Hyena", 2, 6, 1, 6 },
    { "Weitschreiter", I .. "Ability_Hunter_Pet_TallStrider", 4, 4, 2, 4 },
    { "Geier", I .. "Ability_Hunter_Pet_Vulture", 5, 2, 5, 2 },
    { "Skelett", I .. "Spell_Shadow_RaiseDead", 3, 5, 2, 5 },
    -- Stufe 3
    { "Raptor", I .. "Ability_Hunter_Pet_Raptor", 6, 2, 6, 3 },
    { "Skorpid", I .. "Ability_Hunter_Pet_Scorpid", 4, 6, 4, 3 },
    { "Eule", I .. "Ability_Hunter_Pet_Owl", 5, 5, 3, 3 },
    { "Leerwandler", I .. "Spell_Shadow_SummonVoidWalker", 7, 3, 5, 1 },
    { "Säbelzahn", I .. "Ability_Hunter_Pet_Cat", 3, 6, 4, 4 },
    { "Troll", I .. "INV_Misc_Head_Troll_01", 5, 3, 3, 6 },
    -- Stufe 4
    { "Bär", I .. "Ability_Hunter_Pet_Bear", 7, 4, 6, 2 },
    { "Gorilla", I .. "Ability_Hunter_Pet_Gorilla", 6, 7, 3, 3 },
    { "Windnatter", I .. "Ability_Hunter_Pet_WindSerpent", 5, 5, 7, 2 },
    { "Teufelsjäger", I .. "Spell_Shadow_SummonFelHunter", 4, 7, 2, 7 },
    { "Sukkubus", I .. "Spell_Shadow_SummonSuccubus", 7, 2, 7, 3 },
    { "Schildkröte", I .. "Ability_Hunter_Pet_Turtle", 3, 6, 7, 5 },
    -- Stufe 5
    { "Greif", I .. "Ability_Mount_Gryphon_01", 8, 6, 2, 7 },
    { "Schwarzdrache", I .. "INV_Misc_Head_Dragon_Black", 6, 8, 6, 3 },
    { "Grüner Drache", I .. "INV_Misc_Head_Dragon_Green", 7, 3, 8, 5 },
    { "Feuerelementar", I .. "Spell_Fire_Fire", 8, 5, 4, 6 },
    { "Ragnaros' Zorn", I .. "Spell_Fire_Volcano", 9, 4, 7, 3 },
    { "Onyxias Kopf", I .. "INV_Misc_Head_Dragon_01", 10, 3, 5, 6 },
}
local START = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 }        -- Anfangssammlung

local db, win, game

local function txt(parent, size, c, outline)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, outline or "OUTLINE")
    fs:SetTextColor(c[1], c[2], c[3])
    fs:SetShadowOffset(1, -1)
    return fs
end
local function num(v) return v == 10 and "A" or tostring(v) end
local function rnd(n) return math.random(n) end

---------------------------------------------------------------------------
-- Regeln
---------------------------------------------------------------------------
-- Nachbar von Feld k in Richtung d (1 oben, 2 rechts, 3 unten, 4 links)
local function neighbor(k, d)
    local r, c = math.floor((k - 1) / 3), (k - 1) % 3
    if d == 1 then r = r - 1 elseif d == 2 then c = c + 1 elseif d == 3 then r = r + 1 else c = c - 1 end
    if r < 0 or r > 2 or c < 0 or c > 2 then return nil end
    return r * 3 + c + 1
end
local OPP = { 3, 4, 1, 2 }

-- welche Felder kippt Karte id auf Feld k für Besitzer who?
local function captures(board, k, id, who)
    local out = {}
    for d = 1, 4 do
        local n = neighbor(k, d)
        local cell = n and board[n]
        if cell and cell.owner ~= who then
            if CARDS[id][2 + d] > CARDS[cell.id][2 + OPP[d]] then out[#out + 1] = n end
        end
    end
    return out
end

local function score()
    local b, r = 0, 0
    for k = 1, 9 do
        local c = game.board[k]
        if c then if c.owner == "blue" then b = b + 1 else r = r + 1 end end
    end
    for _ in pairs(game.hand.blue) do b = b + 1 end
    for _ in pairs(game.hand.red) do r = r + 1 end
    return b, r
end
local function boardFull() for k = 1, 9 do if not game.board[k] then return false end end return true end

---------------------------------------------------------------------------
-- Gegner: der Wirt (nimmt den Zug mit den meisten Treffern, sonst den, der
-- am wenigsten angreifbar ist; schwache Karten zuerst)
---------------------------------------------------------------------------
local function aiMove(side)
    side = side or "red"
    local best, bestScore
    for slot, id in pairs(game.hand[side]) do
        for k = 1, 9 do
            if not game.board[k] then
                local cap = #captures(game.board, k, id, side)
                local exposed = 0
                for d = 1, 4 do
                    local n = neighbor(k, d)
                    if n and not game.board[n] then exposed = exposed + (10 - CARDS[id][2 + d]) end
                end
                local power = CARDS[id][3] + CARDS[id][4] + CARDS[id][5] + CARDS[id][6]
                -- der Wirt ist kein Großmeister: etwas Zufall im Urteil
                local sc = cap * 100 - exposed - power * 0.5 + rnd(25)
                if not bestScore or sc > bestScore then best, bestScore = { slot = slot, k = k }, sc end
            end
        end
    end
    return best
end

---------------------------------------------------------------------------
-- Karten zeichnen
---------------------------------------------------------------------------
local function cardFrame(parent, size)
    local f = CreateFrame("Button", nil, parent, "BackdropTemplate")
    f:SetSize(size, size)
    f:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
    f.art = f:CreateTexture(nil, "ARTWORK")
    f.art:SetPoint("TOPLEFT", 3, -3); f.art:SetPoint("BOTTOMRIGHT", -3, 3)
    f.art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.tint = f:CreateTexture(nil, "ARTWORK", nil, 2)
    f.tint:SetAllPoints(f.art)
    f.tint:SetTexture(WHITE8)
    -- Wertekästchen oben links wie bei den Vorbildern: Raute aus vier Zahlen
    f.vbg = f:CreateTexture(nil, "OVERLAY", nil, 1)
    f.vbg:SetColorTexture(0, 0, 0, 0.65)
    f.vbg:SetSize(size * 0.42, size * 0.46)
    f.vbg:SetPoint("TOPLEFT", 3, -3)
    local fs = math.floor(size * 0.17)
    f.n = {}
    local cx, cy, o = 3 + size * 0.21, -3 - size * 0.23, size * 0.12
    local pos = { { 0, o }, { o, 0 }, { 0, -o }, { -o, 0 } }
    for d = 1, 4 do
        local t = txt(f, fs, { 1, 1, 1 }, "THICKOUTLINE")
        t:SetPoint("CENTER", f, "TOPLEFT", cx + pos[d][1], cy + pos[d][2])
        f.n[d] = t
    end
    f.sel = f:CreateTexture(nil, "OVERLAY", nil, 3)
    f.sel:SetPoint("TOPLEFT", -3, 3); f.sel:SetPoint("BOTTOMRIGHT", 3, -3)
    f.sel:SetColorTexture(1, 0.92, 0.15, 0.35)
    f.sel:Hide()
    return f
end

local function paint(f, id, owner, hidden)
    if not id then f:Hide() return end
    f:Show()
    local col = owner == "blue" and BLUE or RED
    f:SetBackdropColor(col[1] * 0.25, col[2] * 0.25, col[3] * 0.25, 1)
    f:SetBackdropBorderColor(col[1], col[2], col[3], 1)
    if hidden then
        f.art:SetTexture(I .. "INV_Misc_QuestionMark")
        f.vbg:Hide()
        for d = 1, 4 do f.n[d]:Hide() end
        f.tint:SetVertexColor(col[1], col[2], col[3], 0.35)
        return
    end
    f.art:SetTexture(CARDS[id][2])
    f.tint:SetVertexColor(col[1], col[2], col[3], 0.28)
    f.vbg:Show()
    for d = 1, 4 do f.n[d]:SetText(num(CARDS[id][2 + d])); f.n[d]:Show() end
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local refresh, place, newGame

local function build()
    win = CreateFrame("Frame", "GreifzeitDuell", UIParent, "BackdropTemplate")
    win:SetSize(560, 450)
    local p = db.duellPoint
    if p then win:SetPoint(p[1], UIParent, p[3], p[4], p[5]) else win:SetPoint("CENTER", 0, 60) end
    win:SetFrameStrata("HIGH")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local a, _, c, x, y = self:GetPoint(1)
        db.duellPoint = { a, "UIParent", c, x, y }
    end)
    win:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 3 })
    win:SetBackdropColor(0.05, 0.03, 0.02, 0.97)
    win:SetBackdropBorderColor(YELL[1], YELL[2], YELL[3], 1)
    -- Tischplatte aus Holz
    local wood = win:CreateTexture(nil, "BACKGROUND", nil, 1)
    wood:SetPoint("TOPLEFT", 3, -3); wood:SetPoint("BOTTOMRIGHT", -3, 3)
    wood:SetTexture("Interface\\AddOns\\Mondhain\\media\\stamm_mahagoni", "REPEAT", "REPEAT")
    wood:SetHorizTile(true); wood:SetVertTile(true)
    wood:SetVertexColor(0.35, 0.26, 0.2)
    for y = 0, 450, 3 do
        local ln = win:CreateTexture(nil, "BACKGROUND", nil, 3)
        ln:SetColorTexture(0, 0, 0, 0.15)
        ln:SetHeight(1)
        ln:SetPoint("TOPLEFT", 0, -y); ln:SetPoint("TOPRIGHT", 0, -y)
    end

    win.title = txt(win, 22, YELL, "THICKOUTLINE")
    win.title:SetPoint("TOP", 0, -12)
    win.title:SetText("TAVERNENZAUBER")
    win.score = txt(win, 18, { 1, 1, 1 }, "THICKOUTLINE")
    win.score:SetPoint("TOP", win.title, "BOTTOM", 0, -4)
    win.msg = txt(win, 12, CYAN)
    win.msg:SetPoint("BOTTOM", 0, 48)
    win.msg:SetWidth(520)

    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)

    local lb = txt(win, 13, BLUE, "THICKOUTLINE"); lb:SetPoint("TOPLEFT", 22, -40); lb:SetText("DU")
    local lr = txt(win, 13, RED, "THICKOUTLINE"); lr:SetPoint("TOPRIGHT", -22, -40); lr:SetText("DER WIRT")

    -- Brett 3 × 3
    local S, G = 84, 6
    local bx = (560 - (3 * S + 2 * G)) / 2
    win.cells = {}
    for k = 1, 9 do
        local r, c = math.floor((k - 1) / 3), (k - 1) % 3
        local slot = CreateFrame("Button", nil, win, "BackdropTemplate")
        slot:SetSize(S, S)
        slot:SetPoint("TOPLEFT", bx + c * (S + G), -70 - r * (S + G))
        slot:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 })
        slot:SetBackdropColor(0, 0, 0, 0.45)
        slot:SetBackdropBorderColor(YELL[1] * 0.5, YELL[2] * 0.5, YELL[3] * 0.3, 1)
        slot:SetHighlightTexture(WHITE8)
        slot:GetHighlightTexture():SetVertexColor(1, 0.92, 0.15, 0.15)
        slot:SetScript("OnClick", function() place(k) end)
        slot.card = cardFrame(slot, S)
        slot.card:SetAllPoints()
        slot.card:EnableMouse(false)
        win.cells[k] = slot
    end

    -- Hände: links du, rechts der Wirt (5 Karten, versetzt gestapelt)
    win.hand = { blue = {}, red = {} }
    for i = 1, 5 do
        local hb = cardFrame(win, 70)
        hb:SetPoint("TOPLEFT", 18 + ((i % 2 == 0) and 14 or 0), -60 - (i - 1) * 60)
        hb:SetFrameLevel(win:GetFrameLevel() + i * 2)
        hb:SetScript("OnClick", function()
            if not game or game.turn ~= "blue" or game.over then return end
            game.sel = (game.sel == i) and nil or i
            refresh()
        end)
        hb:SetScript("OnEnter", function(self)
            local id = game and game.hand.blue[i]
            if not id then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(CARDS[id][1])
            GameTooltip:AddLine(("Oben %s · Rechts %s · Unten %s · Links %s"):format(num(CARDS[id][3]), num(CARDS[id][4]),
                num(CARDS[id][5]), num(CARDS[id][6])), 1, 1, 1)
            GameTooltip:Show()
        end)
        hb:SetScript("OnLeave", GameTooltip_Hide)
        win.hand.blue[i] = hb
        local hr = cardFrame(win, 70)
        hr:SetPoint("TOPRIGHT", -18 - ((i % 2 == 0) and 14 or 0), -60 - (i - 1) * 60)
        hr:SetFrameLevel(win:GetFrameLevel() + i * 2)
        hr:EnableMouse(false)
        win.hand.red[i] = hr
    end

    local function btn(text, x, w, col, fn)
        local bt = CreateFrame("Button", nil, win, "BackdropTemplate")
        bt:SetSize(w, 26)
        bt:SetPoint("BOTTOM", x, 12)
        bt:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
        bt:SetBackdropColor(col[1] * 0.15, col[2] * 0.15, col[3] * 0.15, 0.95)
        bt:SetBackdropBorderColor(col[1], col[2], col[3], 1)
        local t = txt(bt, 12, col); t:SetPoint("CENTER"); t:SetText(text)
        bt:SetHighlightTexture(WHITE8)
        bt:GetHighlightTexture():SetVertexColor(col[1], col[2], col[3], 0.25)
        bt:SetScript("OnClick", fn)
        return bt
    end
    btn("NEUES DUELL", -70, 130, GREEN, function() newGame() end)
    btn("SAMMLUNG", 70, 130, PINK, function()
        local names = {}
        for _, id in ipairs(db.duellDeck) do names[#names + 1] = CARDS[id][1] end
        print(("|cffffd100Tavernenzauber|r: deine Sammlung (%d/%d): %s"):format(#db.duellDeck, #CARDS, table.concat(names, ", ")))
    end)
end

refresh = function()
    if not win or not game then return end
    local b, r = score()
    win.score:SetText(("|cff3399ff%d|r  :  |cffff4040%d|r"):format(b, r))
    for k = 1, 9 do
        local c = game.board[k]
        if c then paint(win.cells[k].card, c.id, c.owner) else win.cells[k].card:Hide() end
    end
    for i = 1, 5 do
        local hb = win.hand.blue[i]
        paint(hb, game.hand.blue[i], "blue")
        hb.sel:SetShown(game.sel == i)
        paint(win.hand.red[i], game.hand.red[i], "red", not game.open)
    end
    win.msg:SetText(game.say or "")
end

local function finish()
    game.over = true
    local b, r = score()
    if b > r then
        db.duellWins = (db.duellWins or 0) + 1
        -- Siegespreis: eine Karte des Wirts, die du noch nicht hast
        local have, prize = {}, nil
        for _, id in ipairs(db.duellDeck) do have[id] = true end
        for _, id in ipairs(game.redStart) do if not have[id] and (not prize or id > prize) then prize = id end end
        if prize then
            db.duellDeck[#db.duellDeck + 1] = prize
            game.say = ("SIEG! Du gewinnst die Karte „%s“. (%d/%d gesammelt)"):format(CARDS[prize][1], #db.duellDeck, #CARDS)
        else
            game.say = "SIEG! Der Wirt hatte nichts, was du nicht schon hast."
        end
        PlaySound(SOUNDKIT and SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01 or 3093)
    elseif b < r then
        db.duellLosses = (db.duellLosses or 0) + 1
        game.say = "Der Wirt gewinnt. „Noch eine Runde? Geht aufs Haus.“"
    else
        game.say = "Unentschieden. Der Wirt poliert verlegen ein Glas."
    end
    refresh()
end

local function doMove(who, slot, k)
    local id = game.hand[who][slot]
    game.hand[who][slot] = nil
    game.board[k] = { id = id, owner = who }
    local caps = captures(game.board, k, id, who)
    for _, n in ipairs(caps) do game.board[n].owner = who end
    local name = CARDS[id][1]
    if #caps > 0 then
        game.say = (who == "blue" and "Dein %s schnappt sich %d %s!" or "Der Wirt: %s holt %d %s.")
            :format(name, #caps, #caps == 1 and "Karte" or "Karten")
    else
        game.say = (who == "blue" and "Du legst %s." or "Der Wirt legt %s."):format(name)
    end
    if boardFull() then finish() return end
    game.turn = (who == "blue") and "red" or "blue"
    refresh()
    if game.turn == "red" then
        C_Timer.After(0.8, function()
            if not game or game.over or game.turn ~= "red" then return end
            local m = aiMove()
            if m then doMove("red", m.slot, m.k) end
        end)
    end
end

place = function(k)
    if not game or game.over or game.turn ~= "blue" or game.board[k] then return end
    if not game.sel or not game.hand.blue[game.sel] then
        game.say = "Erst links eine Karte wählen, dann ein Feld."
        refresh()
        return
    end
    local s = game.sel
    game.sel = nil
    doMove("blue", s, k)
end

newGame = function()
    -- deine Hand: 5 aus deiner Sammlung
    local pool = {}
    for _, id in ipairs(db.duellDeck) do pool[#pool + 1] = id end
    local blue = {}
    for i = 1, 5 do blue[i] = table.remove(pool, rnd(#pool)) end
    -- Wirt: passend zu deiner Stärke, mit einer stärkeren Karte als Köder
    -- Anfang: Stufe 1 (+ ein Köder Stufe 2); alle 3 Siege legt der Wirt eine Stufe zu
    local maxTier = math.min(5, 1 + math.floor((db.duellWins or 0) / 3))
    local red = {}
    for i = 1, 5 do
        local tier = (i == 1) and math.min(5, maxTier + 1) or math.max(1, maxTier - rnd(2) + 1)
        red[i] = (tier - 1) * 6 + rnd(6)
    end
    local redStart = {}
    for i, v in ipairs(red) do redStart[i] = v end
    game = { board = {}, hand = { blue = blue, red = red }, redStart = redStart, open = true,
        turn = (rnd(2) == 1) and "blue" or "red" }
    game.say = game.turn == "blue" and "Münzwurf: Du fängst an. Karte wählen, Feld anklicken."
        or "Münzwurf: Der Wirt fängt an."
    if not win then build() end
    win:Show()
    refresh()
    if game.turn == "red" then
        C_Timer.After(0.9, function()
            local m = aiMove()
            if m then doMove("red", m.slot, m.k) end
        end)
    end
end

local function open()
    db = GreifzeitRaetselDB or {}
    GreifzeitRaetselDB = db
    db.last = "duell"
    if not db.duellDeck then
        db.duellDeck = {}
        for _, id in ipairs(START) do db.duellDeck[#db.duellDeck + 1] = id end
    end
    if not win or not game or game.over then newGame() else win:Show(); refresh() end
end

GreifzeitRaetsel = GreifzeitRaetsel or { open = {} }
GreifzeitRaetsel.open.duell = open
