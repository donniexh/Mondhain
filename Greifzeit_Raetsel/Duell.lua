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
    local moves = {}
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
                moves[#moves + 1] = { slot = slot, k = k, sc = sc }
            end
        end
    end
    if #moves == 0 then return end
    table.sort(moves, function(a, b) return a.sc > b.sc end)
    -- Ben 02.12.: „zu schwer“ – der Wirt spielt nur manchmal den besten Zug.
    -- Wie oft, hängt von der Schwierigkeit ab (wächst mit Siegen, sinkt mit Niederlagen).
    local smart = 0.35 + 0.5 * (db.duellSkill or 0.3)
    if math.random() < smart then return moves[1] end
    local half = math.max(1, math.ceil(#moves / 2))
    return moves[rnd(half)]
end

---------------------------------------------------------------------------
-- Karten zeichnen
---------------------------------------------------------------------------
-- Ben 02.12.: neues Kartendesign + Hologrammkarten
--  · Rahmen in Stufenfarbe (grau/grün/blau/lila/orange) mit feinem Goldrand innen
--  · Bild groß, unten dunkler Verlauf, Werte an den vier Rändern (wo sie zählen)
--  · Besitzer: farbiges Namensband unten (blau du / rot Wirt)
--  · Holo: wandernder Lichtstreif + Regenbogenschimmer
local TCOL = { { 0.62, 0.62, 0.62 }, { 0.25, 0.85, 0.35 }, { 0.2, 0.55, 1 }, { 0.72, 0.38, 1 }, { 1, 0.55, 0.1 } }
local function tierOfId(id) return math.floor((id - 1) / 6) + 1 end
local holoCards = {}           -- alle Karten mit aktivem Holo (für den Farbwechsel)

local function grad(tex, dir, r1, g1, b1, a1, r2, g2, b2, a2)
    tex:SetTexture(WHITE8)
    if tex.SetGradient and CreateColor then
        tex:SetGradient(dir, CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2))
    else
        tex:SetVertexColor(r2, g2, b2, (a1 + a2) / 2)
    end
end

local function cardFrame(parent, size)
    local f = CreateFrame("Button", nil, parent, "BackdropTemplate")
    f:SetSize(size, size)
    f:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 3 })
    f:SetClipsChildren(true)
    f.art = f:CreateTexture(nil, "ARTWORK")
    f.art:SetPoint("TOPLEFT", 4, -4); f.art:SetPoint("BOTTOMRIGHT", -4, 4)
    f.art:SetTexCoord(0.1, 0.9, 0.1, 0.9)
    f.tint = f:CreateTexture(nil, "ARTWORK", nil, 2)
    f.tint:SetAllPoints(f.art)
    f.tint:SetTexture(WHITE8)
    -- feiner Goldrand innen
    f.gold = {}
    for k = 1, 4 do
        local t = f:CreateTexture(nil, "OVERLAY", nil, 0)
        t:SetColorTexture(0.85, 0.7, 0.3, 0.8)
        f.gold[k] = t
    end
    f.gold[1]:SetPoint("TOPLEFT", f.art); f.gold[1]:SetPoint("TOPRIGHT", f.art); f.gold[1]:SetHeight(1)
    f.gold[2]:SetPoint("BOTTOMLEFT", f.art); f.gold[2]:SetPoint("BOTTOMRIGHT", f.art); f.gold[2]:SetHeight(1)
    f.gold[3]:SetPoint("TOPLEFT", f.art); f.gold[3]:SetPoint("BOTTOMLEFT", f.art); f.gold[3]:SetWidth(1)
    f.gold[4]:SetPoint("TOPRIGHT", f.art); f.gold[4]:SetPoint("BOTTOMRIGHT", f.art); f.gold[4]:SetWidth(1)
    -- Verlauf oben und unten, damit die Zahlen lesbar sind
    f.shadeT = f:CreateTexture(nil, "ARTWORK", nil, 3)
    f.shadeT:SetPoint("TOPLEFT", f.art); f.shadeT:SetPoint("TOPRIGHT", f.art); f.shadeT:SetHeight(size * 0.3)
    grad(f.shadeT, "VERTICAL", 0, 0, 0, 0, 0, 0, 0, 0.7)
    f.shadeB = f:CreateTexture(nil, "ARTWORK", nil, 3)
    f.shadeB:SetPoint("BOTTOMLEFT", f.art); f.shadeB:SetPoint("BOTTOMRIGHT", f.art); f.shadeB:SetHeight(size * 0.45)
    grad(f.shadeB, "VERTICAL", 0, 0, 0, 0.85, 0, 0, 0, 0)
    -- Besitzerband unten
    f.strip = f:CreateTexture(nil, "OVERLAY", nil, 1)
    f.strip:SetPoint("BOTTOMLEFT", 4, 4); f.strip:SetPoint("BOTTOMRIGHT", -4, 4)
    f.strip:SetHeight(math.max(4, math.floor(size * 0.08)))
    -- Werte an den Rändern
    local fs = math.max(11, math.floor(size * 0.19))
    f.n = {}
    -- Ben 03.12.: obere Zahl saß auf dem Rahmen, untere unter dem Band
    local pos = { { "TOP", 0, -size * 0.15 }, { "RIGHT", -size * 0.1, 0 }, { "BOTTOM", 0, size * 0.25 }, { "LEFT", size * 0.1, 0 } }
    for d = 1, 4 do
        local t = txt(f, fs, { 1, 1, 1 }, "THICKOUTLINE")
        t:SetPoint("CENTER", f, pos[d][1], pos[d][2], pos[d][3])
        f.n[d] = t
    end
    f.vbg = f:CreateTexture(nil, "OVERLAY")   -- (alt, bleibt leer)
    f.vbg:Hide()
    -- Holo-Schicht: eigener Rahmen, damit Clipping greift
    local h = CreateFrame("Frame", nil, f)
    h:SetPoint("TOPLEFT", 4, -4); h:SetPoint("BOTTOMRIGHT", -4, 4)
    h:SetFrameLevel(f:GetFrameLevel() + 1)
    h.rainbow = h:CreateTexture(nil, "OVERLAY")
    h.rainbow:SetAllPoints()
    h.rainbow:SetTexture(WHITE8)
    h.rainbow:SetBlendMode("ADD")
    h.band = h:CreateTexture(nil, "OVERLAY", nil, 1)
    h.band:SetSize(size * 0.45, size * 2)
    h.band:SetPoint("CENTER", h, "LEFT", 0, 0)
    grad(h.band, "HORIZONTAL", 1, 1, 1, 0, 1, 1, 1, 0.55)
    h.band:SetBlendMode("ADD")
    if h.band.SetRotation then h.band:SetRotation(math.rad(25)) end
    h.ag = h.band:CreateAnimationGroup()
    h.ag:SetLooping("REPEAT")
    local mv = h.ag:CreateAnimation("Translation")
    mv:SetOffset(size * 1.6, 0)
    mv:SetDuration(2.2)
    mv:SetSmoothing("IN_OUT")
    local wait = h.ag:CreateAnimation("Alpha")
    wait:SetFromAlpha(1); wait:SetToAlpha(1); wait:SetDuration(1.2); wait:SetOrder(2)
    h:Hide()
    f.holo = h
    f.tag = txt(f, math.max(9, math.floor(size * 0.13)), { 1, 1, 1 }, "OUTLINE")
    f.tag:SetPoint("TOPRIGHT", -5, -4)
    f.tag:SetText("HOLO")
    f.tag:Hide()
    f.sel = f:CreateTexture(nil, "OVERLAY", nil, 3)
    f.sel:SetPoint("TOPLEFT", -3, 3); f.sel:SetPoint("BOTTOMRIGHT", 3, -3)
    f.sel:SetColorTexture(1, 0.92, 0.15, 0.35)
    f.sel:Hide()
    return f
end

local function setHolo(f, on)
    if on then
        if not f.holo:IsShown() then f.holo:Show(); f.holo.ag:Play() end
        f.tag:Show()
        holoCards[f] = true
    else
        if f.holo:IsShown() then f.holo.ag:Stop(); f.holo:Hide() end
        f.tag:Hide()
        holoCards[f] = nil
    end
end

-- Regenbogen: alle Holo-Karten wechseln langsam die Farbe
local hue = 0
local holoTick = CreateFrame("Frame")
holoTick:SetScript("OnUpdate", function(_, el)
    if not next(holoCards) then return end
    hue = (hue + el * 0.12) % 1
    local function c(o) return 0.5 + 0.5 * math.sin((hue + o) * 2 * math.pi) end
    local r, g, b = c(0), c(1 / 3), c(2 / 3)
    for f in pairs(holoCards) do
        if f:IsVisible() then
            f.holo.rainbow:SetVertexColor(r, g, b, 0.18)
            f.tag:SetTextColor(r, g, b)
        end
    end
end)

local function paint(f, id, owner, hidden, holo)
    if not id then f:Hide(); setHolo(f, false) return end
    f:Show()
    local col = owner == "blue" and BLUE or RED
    local tc = TCOL[tierOfId(id)]
    f:SetBackdropColor(0.05, 0.05, 0.05, 1)
    f.strip:SetColorTexture(col[1], col[2], col[3], 0.95)
    f.strip:Show()
    if hidden then
        f:SetBackdropBorderColor(col[1] * 0.6, col[2] * 0.6, col[3] * 0.6, 1)
        f.art:SetTexture(I .. "INV_Misc_QuestionMark")
        for d = 1, 4 do f.n[d]:Hide() end
        f.tint:SetVertexColor(col[1], col[2], col[3], 0.35)
        setHolo(f, false)
        return
    end
    f:SetBackdropBorderColor(tc[1], tc[2], tc[3], 1)
    f.art:SetTexture(CARDS[id][2])
    f.art:SetDesaturated(false)
    f.tint:SetVertexColor(0, 0, 0, 0)
    for d = 1, 4 do f.n[d]:SetText(num(CARDS[id][2 + d])); f.n[d]:Show() end
    setHolo(f, holo and true or false)
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
-- Ben 02.12.: Geräusche aus dem Spiel (Karte legen, schnappen, Sieg/Niederlage)
local function snd(name)
    if db and db.duellSound == false then return end
    local id = SOUNDKIT and SOUNDKIT[name]
    if id then pcall(PlaySound, id, "SFX") end
end

local refresh, place, newGame
local mod_toggleColl, mod_toggleRules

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

    -- Bilder (Ben 02.12.: „Who is the fucking Wirt?“): du = dein Porträt,
    -- Wirt = das Wirt-NPC im Ziel, sonst ein bekannter Wirt mit Zwergenkopf
    local function portrait(anchor, x, col)
        local f = CreateFrame("Frame", nil, win, "BackdropTemplate")
        f:SetSize(30, 30)
        f:SetPoint(anchor, x, -30)
        f:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
        f:SetBackdropColor(0, 0, 0, 1)
        f:SetBackdropBorderColor(col[1], col[2], col[3], 1)
        f.tex = f:CreateTexture(nil, "ARTWORK")
        f.tex:SetPoint("TOPLEFT", 2, -2); f.tex:SetPoint("BOTTOMRIGHT", -2, 2)
        return f
    end
    win.pBlue = portrait("TOPLEFT", 18, BLUE)
    win.pRed = portrait("TOPRIGHT", -18, RED)
    win.nBlue = txt(win, 13, BLUE, "THICKOUTLINE"); win.nBlue:SetPoint("LEFT", win.pBlue, "RIGHT", 6, 0)
    win.nRed = txt(win, 13, RED, "THICKOUTLINE"); win.nRed:SetPoint("RIGHT", win.pRed, "LEFT", -6, 0)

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
        local hb = cardFrame(win, 62)
        hb:SetPoint("TOPLEFT", 18 + ((i % 2 == 0) and 12 or 0), -58 - (i - 1) * 64)
        hb:SetFrameLevel(win:GetFrameLevel() + i * 2)
        hb:SetScript("OnClick", function()
            if not game or game.turn ~= "blue" or game.over then return end
            game.sel = (game.sel == i) and nil or i
            snd("IG_MAINMENU_OPTION_CHECKBOX_ON")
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
        local hr = cardFrame(win, 62)
        hr:SetPoint("TOPRIGHT", -18 - ((i % 2 == 0) and 12 or 0), -58 - (i - 1) * 64)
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
        local t = txt(bt, 12, col); t:SetPoint("CENTER"); t:SetText(text); bt.label = t
        bt:SetHighlightTexture(WHITE8)
        bt:GetHighlightTexture():SetVertexColor(col[1], col[2], col[3], 0.25)
        bt:SetScript("OnClick", fn)
        return bt
    end
    btn("NEUES DUELL", -150, 130, GREEN, function() newGame() end)
    win.rulesBtn = btn("REGELN", 0, 130, YELL, function() mod_toggleRules() end)
    win.collBtn = btn("SAMMLUNG", 150, 130, PINK, function() mod_toggleColl() end)
end

---------------------------------------------------------------------------
-- Sammlung (Ben 02.12.: „wo sehe ich denn die Sammlung?“)
-- Alle 30 Karten im Raster, nach Stufe. Fehlende sind verdeckt.
-- Klick auf eine eigene Karte: in deine feste Hand (bis 5) – der Rest wird gelost.
---------------------------------------------------------------------------
local TIER_COL = { { 0.75, 0.75, 0.75 }, { 0.3, 1, 0.4 }, { 0.2, 0.55, 1 }, { 0.75, 0.35, 1 }, { 1, 0.6, 0.1 } }
local function owned()
    local h = {}
    for _, id in ipairs(db.duellDeck or {}) do h[id] = true end
    return h
end
local function inHand(id)
    for i, v in ipairs(db.duellHand or {}) do if v == id then return i end end
end

local function paintColl()
    local c = win.coll
    local have = owned()
    local n = 0
    for _ in pairs(have) do n = n + 1 end
    local wins = db.duellWins or 0
    local tier = math.min(5, 1 + math.floor(wins / 3))
    local nh = 0
    for _ in pairs(db.duellHolo or {}) do nh = nh + 1 end
    c.head:SetText(("SAMMLUNG  %d / %d%s"):format(n, #CARDS, nh > 0 and ("  ·  HOLO " .. nh) or ""))
    c.info:SetText(tier < 5
        and ("Siege: %d · Wirt spielt bis Stufe %d · nächste Stufe in %d %s"):format(wins, tier + 1, 3 - wins % 3, (3 - wins % 3) == 1 and "Sieg" or "Siegen")
        or ("Siege: %d · Wirt spielt alle Stufen"):format(wins))
    for id, f in ipairs(c.cards) do
        local t = math.floor((id - 1) / 6) + 1
        local col = TIER_COL[t]
        f.strip:Hide()
        setHolo(f, have[id] and db.duellHolo and db.duellHolo[id] or false)
        if have[id] then
            f.art:SetTexture(CARDS[id][2]); f.art:SetDesaturated(false)
            for d = 1, 4 do f.n[d]:SetText(num(CARDS[id][2 + d])); f.n[d]:Show() end
            f.tint:SetVertexColor(0, 0, 0, 0)
            local h = inHand(id)
            f:SetBackdropColor(0.05, 0.05, 0.05, 1)
            if h then f:SetBackdropBorderColor(BLUE[1], BLUE[2], BLUE[3], 1) else f:SetBackdropBorderColor(col[1], col[2], col[3], 1) end
            f.sel:SetShown(h ~= nil)
            f.sel:SetColorTexture(BLUE[1], BLUE[2], BLUE[3], 0.25)
        else
            f.art:SetTexture(I .. "INV_Misc_QuestionMark"); f.art:SetDesaturated(true)
            f.vbg:Hide()
            for d = 1, 4 do f.n[d]:Hide() end
            f.tint:SetVertexColor(0, 0, 0, 0.55)
            f:SetBackdropColor(0.03, 0.03, 0.03, 1)
            f:SetBackdropBorderColor(col[1] * 0.4, col[2] * 0.4, col[3] * 0.4, 1)
            f.sel:Hide()
        end
    end
    local hand = db.duellHand or {}
    c.hand:SetText(#hand > 0
        and ("Feste Hand: %d / 5 (Rest wird gelost) – Rechtsklick: alle raus"):format(#hand)
        or "Klick auf eine Karte: in deine feste Hand (bis 5). Sonst wird gelost.")
end

local function buildColl()
    local c = CreateFrame("Frame", nil, win, "BackdropTemplate")
    c:SetPoint("TOPLEFT", 3, -3); c:SetPoint("BOTTOMRIGHT", -3, 44)
    c:SetFrameLevel(win:GetFrameLevel() + 30)
    c:SetBackdrop({ bgFile = WHITE8 })
    c:SetBackdropColor(0.05, 0.03, 0.02, 0.98)
    c:EnableMouse(true)
    c.head = txt(c, 20, PINK, "THICKOUTLINE"); c.head:SetPoint("TOP", 0, -10)
    c.info = txt(c, 11, CYAN); c.info:SetPoint("TOP", c.head, "BOTTOM", 0, -4)
    local S, G, COLS = 52, 10, 6
    local x0 = (554 - (COLS * S + (COLS - 1) * G)) / 2 + 28
    c.cards = {}
    for t = 1, 5 do
        local lab = txt(c, 11, TIER_COL[t], "THICKOUTLINE")
        lab:SetPoint("TOPLEFT", 14, -62 - (t - 1) * (S + 6) - S / 2 + 6)
        lab:SetText("Stufe " .. t)
    end
    for id = 1, #CARDS do
        local r, col = math.floor((id - 1) / COLS), (id - 1) % COLS
        local f = cardFrame(c, S)
        f:SetPoint("TOPLEFT", x0 + col * (S + G), -56 - r * (S + 6))
        f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        f:SetScript("OnClick", function(_, b)
            db.duellHand = db.duellHand or {}
            if b == "RightButton" then wipe(db.duellHand)
            elseif owned()[id] then
                local h = inHand(id)
                if h then table.remove(db.duellHand, h)
                elseif #db.duellHand < 5 then db.duellHand[#db.duellHand + 1] = id end
            end
            paintColl()
        end)
        f:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local t = math.floor((id - 1) / 6) + 1
            if owned()[id] then
                GameTooltip:AddLine(CARDS[id][1])
                GameTooltip:AddLine(("Stufe %d · Oben %s · Rechts %s · Unten %s · Links %s"):format(t, num(CARDS[id][3]),
                    num(CARDS[id][4]), num(CARDS[id][5]), num(CARDS[id][6])), 1, 1, 1)
                GameTooltip:AddLine("Klick: in die feste Hand / heraus", 0.5, 1, 0.5)
            else
                GameTooltip:AddLine("Noch nicht gesammelt (Stufe " .. t .. ")")
                GameTooltip:AddLine("Schlag den Wirt, wenn er sie spielt – dann darfst du sie behalten.", 1, 1, 1, true)
            end
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", GameTooltip_Hide)
        c.cards[id] = f
    end
    c.hand = txt(c, 11, YELL); c.hand:SetPoint("BOTTOM", 0, 26)
    c.how = txt(c, 11, { 0.85, 0.8, 0.7 }, "")
    c.how:SetPoint("BOTTOM", 0, 8)
    c.how:SetText("Neue Karten: Duell gewinnen » du behältst die stärkste Karte des Wirts, die dir noch fehlt.")
    c:Hide()
    win.coll = c
end

---------------------------------------------------------------------------
-- Regelwerk (Ben 02.12.)
---------------------------------------------------------------------------
local RULES = {
    "|cffffd100So geht's|r",
    "1.  Ihr legt abwechselnd eine Karte auf das 3×3-Feld.",
    "2.  Jede Karte hat vier Zahlen – oben, rechts, unten, links (A = 10).",
    "3.  Legst du neben eine Karte des Wirts und deine Zahl an der gemeinsamen Kante",
    "     ist |cff7fff7fhöher|r als seine, wird seine Karte deine (blaues Band).",
    "4.  Sind alle 9 Felder voll, zählt: Karten auf dem Feld + Karte in der Hand.",
    "     Wer mehr hat, gewinnt.",
    " ",
    "|cffffd100Belohnung|r",
    "•  Sieg: Du behältst die stärkste Karte des Wirts, die dir noch fehlt.",
    "•  Hast du schon alle seine Karten, gibt er dir manchmal eine als |cffff88ffHOLO|r.",
    "•  Spielt der Wirt eine Holo-Karte und du gewinnst sie, ist sie bei dir auch Holo.",
    " ",
    "|cffffd100Stufen|r  Rahmenfarbe: |cff9e9e9egrau|r · |cff40d959grün|r · |cff338cffblau|r · |cffb861fflila|r · |cffff8c1aorange|r",
    "•  Gewinnst du öfter, spielt der Wirt stärker – verlierst du, wird er milder.",
    "•  In der Sammlung kannst du bis zu 5 Karten fest in die Hand nehmen.",
}

local function buildRules()
    local r = CreateFrame("Frame", nil, win, "BackdropTemplate")
    r:SetPoint("TOPLEFT", 3, -3); r:SetPoint("BOTTOMRIGHT", -3, 44)
    r:SetFrameLevel(win:GetFrameLevel() + 32)
    r:SetBackdrop({ bgFile = WHITE8 })
    r:SetBackdropColor(0.05, 0.03, 0.02, 0.98)
    r:EnableMouse(true)
    local head = txt(r, 20, YELL, "THICKOUTLINE"); head:SetPoint("TOP", 0, -10); head:SetText("REGELN")
    local y = -44
    for _, line in ipairs(RULES) do
        local t = txt(r, 12, { 0.9, 0.86, 0.78 }, "")
        t:SetPoint("TOPLEFT", 22, y)
        t:SetWidth(380); t:SetJustifyH("LEFT")
        t:SetText(line)
        y = y - (line == " " and 8 or 17)
    end
    -- Beispiel rechts: deine 7 schlägt seine 3
    local ex = txt(r, 11, CYAN, ""); ex:SetPoint("TOPRIGHT", -22, -52); ex:SetText("Beispiel")
    local a = cardFrame(r, 60); a:SetPoint("TOPRIGHT", -84, -70); a:EnableMouse(false)
    local b = cardFrame(r, 60); b:SetPoint("TOPRIGHT", -22, -70); b:EnableMouse(false)
    r.exA, r.exB = a, b
    local hint = txt(r, 11, { 0.9, 0.86, 0.78 }, ""); hint:SetPoint("TOPRIGHT", -22, -136)
    hint:SetWidth(130); hint:SetJustifyH("CENTER")
    hint:SetText("Deine |cff7fff7f6|r rechts\nschlägt seine |cffff80803|r links\n» Karte wird blau")
    r:Hide()
    win.rules = r
end

mod_toggleRules = function()
    if not win.rules then buildRules() end
    if win.coll and win.coll:IsShown() then mod_toggleColl() end
    local show = not win.rules:IsShown()
    win.rules:SetShown(show)
    win.rulesBtn.label:SetText(show and "ZURÜCK" or "REGELN")
    if show then
        paint(win.rules.exA, 9, "blue", nil, true)    -- Hyäne (rechts 6), als Holo-Beispiel
        paint(win.rules.exB, 8, "red")                 -- Spinne (links 3)
    end
end

mod_toggleColl = function()
    if not win.coll then buildColl() end
    if win.rules and win.rules:IsShown() then mod_toggleRules() end
    local show = not win.coll:IsShown()
    win.coll:SetShown(show)
    win.collBtn.label:SetText(show and "ZURÜCK" or "SAMMLUNG")
    if show then paintColl() end
end

local INNKEEPERS = {
    { "Wirt Farley", "INV_Misc_Head_Human_01" }, { "Wirtin Allison", "INV_Misc_Head_Human_02" },
    { "Wirt Belm", "INV_Misc_Head_Dwarf_01" }, { "Wirtin Gryshka", "INV_Misc_Head_Orc_01" },
    { "Wirt Kauth", "INV_Misc_Head_Tauren_01" }, { "Wirtin Saelienne", "INV_Misc_Head_Elf_02" },
    { "Wirt Skindle", "INV_Misc_Head_Gnome_01" }, { "Wirt Norman", "INV_Misc_Head_Undead_01" },
}
local function setFaces()
    SetPortraitTexture(win.pBlue.tex, "player")
    win.pBlue.tex:SetTexCoord(0, 1, 0, 1)
    win.nBlue:SetText("DU")
    local inn
    if UnitExists("target") and not UnitIsPlayer("target") and not UnitCanAttack("player", "target") then
        local n = UnitName("target")
        if n and not (issecretvalue and issecretvalue(n)) then inn = n end
    end
    if inn then
        SetPortraitTexture(win.pRed.tex, "target")
        win.pRed.tex:SetTexCoord(0, 1, 0, 1)
        win.nRed:SetText(inn:upper())
        game.wirt = inn
    else
        local w = INNKEEPERS[rnd(#INNKEEPERS)]
        win.pRed.tex:SetTexture(I .. w[2])
        win.pRed.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        win.nRed:SetText(w[1]:upper())
        game.wirt = w[1]
    end
end

refresh = function()
    if not win or not game then return end
    local b, r = score()
    win.score:SetText(("|cff3399ff%d|r  :  |cffff4040%d|r"):format(b, r))
    for k = 1, 9 do
        local c = game.board[k]
        if c then paint(win.cells[k].card, c.id, c.owner, nil, c.holo) else paint(win.cells[k].card, nil) end
    end
    for i = 1, 5 do
        local hb = win.hand.blue[i]
        paint(hb, game.hand.blue[i], "blue", nil, game.hand.blue[i] and db.duellHolo and db.duellHolo[game.hand.blue[i]])
        hb.sel:SetShown(game.sel == i)
        paint(win.hand.red[i], game.hand.red[i], "red", not game.open, game.hand.red[i] and game.redHolo[game.hand.red[i]])
    end
    win.msg:SetText(game.say or "")
end

local function finish()
    game.over = true
    local b, r = score()
    if b > r then
        db.duellWins = (db.duellWins or 0) + 1
        db.duellSkill = math.min(1, (db.duellSkill or 0.3) + 0.08)
        -- Siegespreis: eine Karte des Wirts, die du noch nicht hast
        local have, prize = {}, nil
        for _, id in ipairs(db.duellDeck) do have[id] = true end
        for _, id in ipairs(game.redStart) do if not have[id] and (not prize or id > prize) then prize = id end end
        db.duellHolo = db.duellHolo or {}
        if prize then
            db.duellDeck[#db.duellDeck + 1] = prize
            local holo = game.redHolo[prize]
            if holo then db.duellHolo[prize] = true end
            game.say = ("SIEG! Du gewinnst %s„%s“. (%d/%d gesammelt)"):format(holo and "die HOLO-Karte " or "die Karte ",
                CARDS[prize][1], #db.duellDeck, #CARDS)
        else
            -- Ben 02.12.: nichts Neues dabei → Chance, dass eine seiner Karten als Holo zu dir wandert
            local up = {}
            for _, id in ipairs(game.redStart) do if not db.duellHolo[id] then up[#up + 1] = id end end
            if #up > 0 and (math.random() < 0.3 or game.redHolo[up[1]]) then
                local id = up[rnd(#up)]
                for _, r in ipairs(game.redStart) do if game.redHolo[r] and not db.duellHolo[r] then id = r end end
                db.duellHolo[id] = true
                prize = id
                game.say = ("SIEG! Der Wirt gibt dir „%s“ als HOLO-Karte!"):format(CARDS[id][1])
            else
                game.say = "SIEG! Der Wirt hatte nichts, was du nicht schon hast."
            end
        end
        snd("UI_QUEST_ROLLING_FORWARD_01")
        C_Timer.After(0.4, function() snd(prize and "IG_QUEST_LIST_COMPLETE" or "LOOT_WINDOW_COIN_SOUND") end)
    elseif b < r then
        snd("IG_QUEST_FAILED")
        db.duellLosses = (db.duellLosses or 0) + 1
        db.duellSkill = math.max(0, (db.duellSkill or 0.3) - 0.1)
        game.say = "Der Wirt gewinnt. „Noch eine Runde? Geht aufs Haus.“"
    else
        game.say = "Unentschieden. Der Wirt poliert verlegen ein Glas."
        snd("IG_QUEST_LOG_ABANDON_QUEST")
    end
    refresh()
end

local function doMove(who, slot, k)
    local id = game.hand[who][slot]
    game.hand[who][slot] = nil
    local isHolo = (who == "blue" and db.duellHolo and db.duellHolo[id]) or (who == "red" and game.redHolo[id]) or nil
    game.board[k] = { id = id, owner = who, holo = isHolo }
    local caps = captures(game.board, k, id, who)
    for _, n in ipairs(caps) do game.board[n].owner = who end
    local name = CARDS[id][1]
    snd("IG_ABILITY_ICON_DROP")
    if #caps > 0 then
        C_Timer.After(0.15, function() snd(who == "blue" and "LOOT_WINDOW_COIN_SOUND" or "IG_PLAYER_INVITE_DECLINE") end)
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
    -- feste Hand aus der Sammlung zuerst, Rest gelost
    local pool, fixed, blue = {}, {}, {}
    for _, id in ipairs(db.duellHand or {}) do fixed[id] = true; blue[#blue + 1] = id end
    for _, id in ipairs(db.duellDeck) do if not fixed[id] then pool[#pool + 1] = id end end
    while #blue < 5 and #pool > 0 do blue[#blue + 1] = table.remove(pool, rnd(#pool)) end
    -- Wirt (Ben 02.12.: „zu unausgewogen“): seine Hand ist ungefähr so stark wie
    -- deine – etwas schwächer am Anfang, etwas stärker, je mehr du gewinnst.
    -- Eine Karte ist der Köder aus der nächsthöheren Stufe (die kannst du gewinnen).
    local function power(id) return CARDS[id][3] + CARDS[id][4] + CARDS[id][5] + CARDS[id][6] end
    local function tierOf(id) return math.floor((id - 1) / 6) + 1 end
    local mySum, myTop, have = 0, 1, {}
    for _, id in ipairs(blue) do mySum = mySum + power(id); myTop = math.max(myTop, tierOf(id)) end
    for _, id in ipairs(db.duellDeck) do have[id] = true; myTop = math.max(myTop, tierOf(id)) end
    local skill = db.duellSkill or 0.3                       -- 0 leicht … 1 schwer
    local target = mySum * (0.86 + 0.18 * skill)
    local used, red = {}, {}
    -- Köder: am liebsten eine Karte, die dir noch fehlt
    local baitTier = math.min(5, myTop + 1)
    local bait
    for _, t in ipairs({ baitTier, myTop }) do
        local c = {}
        for id = (t - 1) * 6 + 1, t * 6 do if not have[id] then c[#c + 1] = id end end
        if #c > 0 then bait = c[rnd(#c)] break end
    end
    bait = bait or ((baitTier - 1) * 6 + rnd(6))
    red[1], used[bait] = bait, true
    local sum = power(bait)
    for i = 2, 5 do
        local want = (target - sum) / (6 - i)
        local bestId, bestD
        for id = 1, math.min(#CARDS, myTop * 6) do
            if not used[id] then
                local d = math.abs(power(id) - want) + math.random() * 3
                if not bestD or d < bestD then bestId, bestD = id, d end
            end
        end
        red[i], used[bestId] = bestId, true
        sum = sum + power(bestId)
    end
    local redStart = {}
    for i, v in ipairs(red) do redStart[i] = v end
    -- Holo beim Wirt: der Köder manchmal (12 %), andere selten (4 %)
    local redHolo = {}
    for i, id in ipairs(redStart) do
        if math.random() < (i == 1 and 0.12 or 0.04) then redHolo[id] = true end
    end
    game = { board = {}, hand = { blue = blue, red = red }, redStart = redStart, open = true, redHolo = redHolo,
        turn = (rnd(2) == 1) and "blue" or "red" }
    game.say = game.turn == "blue" and "Münzwurf: Du fängst an. Karte wählen, Feld anklicken."
        or "Münzwurf: Der Wirt fängt an."
    if next(redHolo) then game.say = game.say .. " |cffffd100Der Wirt hat eine HOLO-Karte dabei!|r" end
    if not db.duellRulesSeen then
        db.duellRulesSeen = true
        game.say = "Der Wirt: „Höhere Zahl an der Kante schnappt die Nachbarkarte. Wer mehr hat, gewinnt.“ (Knopf REGELN)"
    end
    if not win then build() end
    win:Show()
    if win.coll and win.coll:IsShown() then mod_toggleColl() end
    if win.rules and win.rules:IsShown() then mod_toggleRules() end
    setFaces()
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
