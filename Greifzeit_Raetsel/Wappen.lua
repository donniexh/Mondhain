-- Greifzeit – Rätsel: Wappenmalerei (Ben 03.12., Idee vom 30.11.)
--
-- Malen nach Zahlen (Nonogramm) auf 10 × 10 Feldern. Die Zahlen am Rand sagen,
-- wie viele Felder in der Reihe/Spalte am Stück gemalt sind (in dieser
-- Reihenfolge, mit Lücken dazwischen). Linksklick malt, Rechtsklick setzt ein ×.
-- Ist das Bild fertig, zeigt sich das Wappen der Zone, über der du gerade
-- fliegst – und es kommt ins Album. Tagesrätsel für alle gleich.

local N = 10
local WHITE8 = "Interface\\Buttons\\WHITE8x8"
local CIRCLE = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local FONT = "Fonts\\FRIZQT__.TTF"
local PINK, CYAN, YELL = { 1, 0.18, 0.75 }, { 0.15, 0.95, 1 }, { 1, 0.92, 0.15 }

-- Wappenbilder: Name, Farbe, 10 Zeilen
local EMBLEMS = {
    { "Schwert", { 0.85, 0.88, 0.95 }, { "....##....", "....##....", "....##....", "....##....", "....##....",
        "..######..", "..######..", "....##....", "....##....", "...####..." } },
    { "Krone", { 1, 0.8, 0.2 }, { "..........", "#...##...#", "##..##..##", "###.##.###", "##########",
        "##########", ".########.", ".########.", "..........", ".########." } },
    { "Turm", { 0.75, 0.7, 0.6 }, { "#.#.##.#.#", "##########", ".########.", ".###..###.", ".###..###.",
        ".########.", ".###..###.", ".###..###.", ".########.", "##########" } },
    { "Mondsichel", { 0.7, 0.85, 1 }, { "...#####..", "..###.....", ".###......", ".##.......", "###.......",
        "###.......", ".##.......", ".###......", "..###.....", "...#####.." } },
    { "Stern", { 1, 0.9, 0.4 }, { "....##....", "....##....", "...####...", "##########", ".########.",
        "..######..", "..######..", ".###..###.", ".##....##.", "##......##" } },
    { "Baum", { 0.3, 0.8, 0.35 }, { "...####...", "..######..", ".########.", "##########", ".########.",
        "..######..", "....##....", "....##....", "...####...", "..######.." } },
    { "Anker", { 0.4, 0.6, 1 }, { "....##....", "...#..#...", "....##....", "....##....", "..######..",
        "....##....", "#...##...#", "##..##..##", ".########.", "..######.." } },
    { "Kelch", { 1, 0.75, 0.3 }, { "##########", "##########", ".########.", "..######..", "...####...",
        "....##....", "....##....", "....##....", "..######..", ".########." } },
    { "Hammer", { 0.8, 0.6, 0.4 }, { "##########", "##########", "##########", "....##....", "....##....",
        "....##....", "....##....", "....##....", "....##....", "...####..." } },
    { "Pfote", { 0.85, 0.55, 0.35 }, { ".##....##.", ".##....##.", "..........", "##..##..##", "##..##..##",
        "..........", "..######..", ".########.", ".########.", "..######.." } },
}

local db, win, game

local function today() return date("%Y-%m-%d") end
local function daySeed(d)
    local y, m, dd = d:match("(%d+)-(%d+)-(%d+)")
    return tonumber(y) * 10000 + tonumber(m) * 100 + tonumber(dd) + 7171
end
local function hash(s)
    local h = 5381
    for i = 1, #s do h = (h * 33 + s:byte(i)) % 2147483647 end
    return h
end
local function key(r, c) return (r - 1) * N + c end
local function solutionOf(e)
    local sol = {}
    for r = 1, N do
        local row = EMBLEMS[e][3][r]
        for c = 1, N do sol[key(r, c)] = row:sub(c, c) == "#" end
    end
    return sol
end
local function clues(sol, isRow, i)
    local out, run = {}, 0
    for j = 1, N do
        local on = isRow and sol[key(i, j)] or sol[key(j, i)]
        if on then run = run + 1 elseif run > 0 then out[#out + 1] = run; run = 0 end
    end
    if run > 0 then out[#out + 1] = run end
    if #out == 0 then out[1] = 0 end
    return out
end
-- gelöst, wenn alle Zahlen am Rand stimmen (auch bei einer zweiten gültigen Lösung)
local function solved()
    local mine = {}
    for k = 1, N * N do mine[k] = game.cells[k] == 1 end
    for i = 1, N do
        if table.concat(clues(mine, true, i), ",") ~= table.concat(clues(game.sol, true, i), ",") then return false end
        if table.concat(clues(mine, false, i), ",") ~= table.concat(clues(game.sol, false, i), ",") then return false end
    end
    return true
end
local function currentZone()
    local z = GetZoneText and GetZoneText() or ""
    if z == "" and GetRealZoneText then z = GetRealZoneText() or "" end
    return z ~= "" and z or "Unbekannte Lande"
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

local function cellClick(k, button)
    if not game or game.won then return end
    local v = game.cells[k]
    if button == "RightButton" then
        game.cells[k] = (v == 2) and 0 or 2
    else
        game.cells[k] = (v == 1) and 0 or 1
        if game.cells[k] == 1 then game.moves = game.moves + 1 end
        PlaySound(SOUNDKIT and SOUNDKIT.IG_ABILITY_ICON_DROP or 838)
    end
    if solved() then
        game.won = true
        db.wappenSolved = (db.wappenSolved or 0) + 1
        db.wappenAlbum = db.wappenAlbum or {}
        local z = game.zone
        if not db.wappenAlbum[z] then
            db.wappenAlbum[z] = { e = game.e, d = today() }
            game.newAlbum = true
        end
        if game.daily then
            db.wappenDaily = db.wappenDaily or {}
            db.wappenDaily[game.daily] = true
        end
        PlaySound(SOUNDKIT and SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01 or 3093)
    end
    refresh()
end

local function build()
    win = CreateFrame("Frame", "GreifzeitWappen", UIParent, "BackdropTemplate")
    win:SetSize(340, 500)
    local p = db.wappenPoint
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
        db.wappenPoint = { a, "UIParent", c, x, y }
    end)
    win:SetBackdrop({ bgFile = WHITE8 })
    win:SetBackdropColor(0.05, 0.02, 0.04, 0.97)
    local grad = win:CreateTexture(nil, "BACKGROUND", nil, 1)
    grad:SetAllPoints()
    grad:SetTexture(WHITE8)
    if grad.SetGradient and CreateColor then
        pcall(grad.SetGradient, grad, "VERTICAL", CreateColor(0.05, 0.01, 0.03, 1), CreateColor(0.22, 0.08, 0.06, 1))
    end
    for y = 0, 500, 3 do
        local ln = win:CreateTexture(nil, "BACKGROUND", nil, 3)
        ln:SetColorTexture(0, 0, 0, 0.22)
        ln:SetHeight(1)
        ln:SetPoint("TOPLEFT", 0, -y); ln:SetPoint("TOPRIGHT", 0, -y)
    end
    local outer = neonEdge(win, 0, YELL, 3)
    neonEdge(win, 6, PINK, 2)
    local glow = CreateFrame("Frame", nil, win); glow:SetAllPoints()
    for _, t in ipairs(outer) do t:SetParent(glow) end
    local ag = glow:CreateAnimationGroup(); ag:SetLooping("BOUNCE")
    local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(1); a1:SetToAlpha(0.45); a1:SetDuration(1.1)
    ag:Play()

    local t1 = neonText(win, 22, YELL); t1:SetPoint("TOP", 0, -18); t1:SetText("WAPPENMALEREI")
    local t2 = neonText(win, 22, PINK); t2:SetPoint("CENTER", t1, "CENTER", -2, 2); t2:SetText("WAPPENMALEREI")
    t2:SetAlpha(0.45); t2:SetDrawLayer("ARTWORK")
    win.hi = neonText(win, 11, YELL, "OUTLINE"); win.hi:SetPoint("TOP", t1, "BOTTOM", 0, -6)
    win.sub = neonText(win, 10, CYAN, "OUTLINE"); win.sub:SetPoint("TOP", win.hi, "BOTTOM", 0, -3)
    local hint = neonText(win, 9, PINK, "OUTLINE"); hint:SetPoint("TOP", win.sub, "BOTTOM", 0, -5)
    hint:SetText("ZAHLEN = FELDER AM STÜCK · LINKS MALEN · RECHTS ×")
    hint:SetWidth(320)

    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)

    -- Raster mit Zahlen
    local S, CW, CH = 22, 84, 62
    local gx, gy = 18 + CW, -98 - CH
    win.cells, win.rowClue, win.colClue = {}, {}, {}
    for r = 1, N do
        local t = neonText(win, 11, CYAN, "OUTLINE")
        t:SetPoint("RIGHT", win, "TOPLEFT", gx - 6, gy - (r - 1) * S - S / 2)
        t:SetJustifyH("RIGHT")
        win.rowClue[r] = t
    end
    for c = 1, N do
        local t = neonText(win, 11, CYAN, "OUTLINE")
        t:SetPoint("BOTTOM", win, "TOPLEFT", gx + (c - 1) * S + S / 2, gy + 4)
        t:SetJustifyV("BOTTOM")
        t:SetSpacing(1)
        win.colClue[c] = t
    end
    for r = 1, N do
        for c = 1, N do
            local k = key(r, c)
            local b = CreateFrame("Button", nil, win)
            b:SetSize(S - 1, S - 1)
            b:SetPoint("TOPLEFT", gx + (c - 1) * S + (c > 5 and 1 or 0), gy - (r - 1) * S - (r > 5 and 1 or 0))
            b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            b.bg = b:CreateTexture(nil, "BACKGROUND")
            b.bg:SetAllPoints(); b.bg:SetColorTexture(0.12, 0.08, 0.1, 1)
            b.fill = b:CreateTexture(nil, "ARTWORK")
            b.fill:SetPoint("TOPLEFT", 1, -1); b.fill:SetPoint("BOTTOMRIGHT", -1, 1); b.fill:SetTexture(WHITE8)
            b.x = neonText(b, 12, PINK, "OUTLINE"); b.x:SetPoint("CENTER"); b.x:SetText("x")
            b:SetHighlightTexture(WHITE8)
            b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.15)
            b:SetScript("OnClick", function(_, btn) cellClick(k, btn) end)
            win.cells[k] = b
        end
    end
    -- Album-Überblick
    win.album = CreateFrame("Frame", nil, win, "BackdropTemplate")
    win.album:SetPoint("TOPLEFT", 8, -60); win.album:SetPoint("BOTTOMRIGHT", -8, 48)
    win.album:SetFrameLevel(win:GetFrameLevel() + 20)
    win.album:SetBackdrop({ bgFile = WHITE8 })
    win.album:SetBackdropColor(0.05, 0.02, 0.04, 0.98)
    win.album:EnableMouse(true)
    win.album.head = neonText(win.album, 14, YELL); win.album.head:SetPoint("TOP", 0, -6)
    win.album.minis = {}
    win.album:Hide()

    local function btn(text, x, w, col, fn)
        local bt = CreateFrame("Button", nil, win, "BackdropTemplate")
        bt:SetSize(w, 26)
        bt:SetPoint("BOTTOMLEFT", x, 16)
        bt:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
        bt:SetBackdropColor(col[1] * 0.15, col[2] * 0.15, col[3] * 0.15, 0.95)
        bt:SetBackdropBorderColor(col[1], col[2], col[3], 1)
        local t = neonText(bt, 11, col, "OUTLINE"); t:SetPoint("CENTER"); t:SetText(text)
        bt:SetHighlightTexture(WHITE8)
        bt:GetHighlightTexture():SetVertexColor(col[1], col[2], col[3], 0.25)
        bt:SetScript("OnClick", fn)
        bt.label = t
        return bt
    end
    btn("NOCHMAL", 14, 72, YELL, function()
        if game then
            wipe(game.cells)
            game.moves, game.won, game.newAlbum = 0, nil, nil
            refresh()
        end
    end)
    btn("TAG", 90, 56, PINK, function() newGame(true) end)
    btn("ZONE", 150, 62, CYAN, function() newGame(false) end)
    win.albumBtn = btn("ALBUM", 216, 110, YELL, function()
        local a = win.album
        a:SetShown(not a:IsShown())
        win.albumBtn.label:SetText(a:IsShown() and "ZURÜCK" or "ALBUM")
        refresh()
    end)

    win.msg = neonText(win, 13, YELL)
    win.msg:SetPoint("BOTTOM", 0, 50)
    win.msg:SetWidth(320)
    local blink = win.msg:CreateAnimationGroup(); blink:SetLooping("BOUNCE")
    local b1 = blink:CreateAnimation("Alpha"); b1:SetFromAlpha(1); b1:SetToAlpha(0.15); b1:SetDuration(0.5)
    win.blink = blink
end

local function paintAlbum()
    local a = win.album
    local list = {}
    for z, e in pairs(db.wappenAlbum or {}) do list[#list + 1] = { z = z, e = e.e, d = e.d } end
    table.sort(list, function(x, y) return (x.d or "") > (y.d or "") end)
    a.head:SetText(("ALBUM  ·  %d %s"):format(#list, #list == 1 and "WAPPEN" or "WAPPEN"))
    local MS, COLS = 3, 4
    for i = 1, math.max(#list, #a.minis) do
        local m = a.minis[i]
        local e = list[i]
        if i <= 12 and e then
            if not m then
                m = CreateFrame("Frame", nil, a)
                m:SetSize(N * MS + 10, N * MS + 30)
                m.px = {}
                for k = 1, N * N do
                    local t = m:CreateTexture(nil, "ARTWORK")
                    t:SetSize(MS, MS)
                    t:SetPoint("TOPLEFT", 5 + ((k - 1) % N) * MS, -5 - math.floor((k - 1) / N) * MS)
                    t:SetTexture(WHITE8)
                    m.px[k] = t
                end
                m.name = neonText(m, 9, CYAN, "OUTLINE")
                m.name:SetPoint("TOP", 0, -N * MS - 8)
                m.name:SetWidth(N * MS + 36)
                a.minis[i] = m
            end
            local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
            m:ClearAllPoints()
            m:SetPoint("TOPLEFT", 14 + col * 78, -34 - row * 70)
            local em = EMBLEMS[e.e] or EMBLEMS[1]
            local sol = solutionOf(e.e or 1)
            for k = 1, N * N do
                if sol[k] then m.px[k]:SetVertexColor(em[2][1], em[2][2], em[2][3], 1)
                else m.px[k]:SetVertexColor(0.12, 0.08, 0.1, 1) end
            end
            m.name:SetText(e.z)
            m:Show()
        elseif m then m:Hide() end
    end
end

refresh = function()
    if not win then return end
    win.hi:SetText(("GEMALT  %d   ·   ALBUM  %d"):format(db.wappenSolved or 0,
        (function() local n = 0 for _ in pairs(db.wappenAlbum or {}) do n = n + 1 end return n end)()))
    if game then
        win.sub:SetText(((game.daily and ("TAGESRÄTSEL " .. game.daily)) or ("ZONE: " .. game.zone):upper()))
        for r = 1, N do win.rowClue[r]:SetText(table.concat(clues(game.sol, true, r), " ")) end
        for c = 1, N do win.colClue[c]:SetText(table.concat(clues(game.sol, false, c), "\n")) end
        local em = EMBLEMS[game.e]
        for k, b in pairs(win.cells) do
            local v = game.cells[k]
            if game.won then
                if game.sol[k] then b.fill:SetVertexColor(em[2][1], em[2][2], em[2][3], 1); b.fill:Show()
                else b.fill:Hide() end
                b.x:Hide()
            else
                if v == 1 then b.fill:SetVertexColor(1, 0.85, 0.45, 1); b.fill:Show() else b.fill:Hide() end
                b.x:SetShown(v == 2)
            end
        end
    end
    if win.album:IsShown() then paintAlbum() end
    if game and game.won then
        local em = EMBLEMS[game.e]
        win.msg:SetText(("%s – WAPPEN VON %s%s"):format(em[1]:upper(), game.zone:upper(),
            game.newAlbum and "  ·  NEU IM ALBUM!" or ""))
        win.blink:Play()
    else
        win.blink:Stop(); win.msg:SetAlpha(1)
        win.msg:SetText(game and game.moves == 0 and "PRESS START" or "")
        if game and game.moves == 0 then win.blink:Play() end
    end
end

newGame = function(daily)
    local d = today()
    local zone = currentZone()
    local e
    if daily then
        e = daySeed(d) % #EMBLEMS + 1
    else
        e = hash(zone) % #EMBLEMS + 1           -- jede Zone hat ihr Wappen
    end
    game = { e = e, sol = solutionOf(e), cells = {}, moves = 0, daily = daily and d or nil, zone = zone }
    if not win then build() end
    win:Show()
    refresh()
end

local function open()
    db = GreifzeitRaetselDB or {}
    GreifzeitRaetselDB = db
    db.last = "wappen"
    if not win or not game then
        -- Zone noch nicht im Album → ihr Wappen; sonst das Tagesrätsel (falls offen)
        local z = currentZone()
        local zoneNew = not (db.wappenAlbum and db.wappenAlbum[z])
        local dailyDone = db.wappenDaily and db.wappenDaily[today()]
        newGame(not zoneNew and not dailyDone)
    else
        win:Show()
        refresh()
    end
end

GreifzeitRaetsel = GreifzeitRaetsel or { open = {} }
GreifzeitRaetsel.open.wappen = open
