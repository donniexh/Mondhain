-- Greifzeit – Rätsel: Wo ist das? (Karten-Guessr, Ben 03.12.)
--
-- Oben: ein stark vergrößerter Ausschnitt einer Zonenkarte – ohne Namen.
-- Unten: die Kontinentkarte. Klick dorthin, wo du den Ausschnitt vermutest.
-- Danach: Linie zum richtigen Ort, Entfernung, Punkte (max. 5000 je Runde).
-- 5 Runden. Tagesrätsel für alle gleich. Kein Zeitdruck.
-- „Nur bekannte Zonen“: nur Gebiete, die du schon erkundet hast.
-- Kontinentkarte (Ben 03.12.): groß, mit dem Mausrad zoombar (zur Maus hin),
-- mit gedrückter Maustaste verschiebbar; kurzer Klick = Tipp abgeben.

local K = GreifzeitRaetselKit
local db, win, game
local CONTINENTS = { 1414, 1415 }        -- Kalimdor, Östliche Königreiche
local ROUNDS = 5
local VW, VH = 520, 170                  -- Ausschnitt
local MW, MH = 520, 330                  -- Kontinentkarte
local ZOOM = 0.35                        -- Anteil der Zonenbreite im Ausschnitt
local MAXZOOM = 8                        -- Kontinentkarte bis 8-fach
local DRAG = 5                           -- ab so vielen Pixeln Bewegung ist es Ziehen, kein Klick

local refresh, nextRound, mod_newGame

-- Kartenbild (Kacheln) in einen Rahmen legen
local function drawMap(canvas, mapID, scale)
    canvas.tiles = canvas.tiles or {}
    for _, t in ipairs(canvas.tiles) do t:Hide() end
    local layers = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(mapID)
    local L = layers and layers[1]
    local tex = C_Map.GetMapArtLayerTextures and C_Map.GetMapArtLayerTextures(mapID, 1)
    if not (L and tex and #tex > 0) then return end
    local cols = math.ceil(L.layerWidth / L.tileWidth)
    for i, fid in ipairs(tex) do
        local t = canvas.tiles[i]
        if not t then t = canvas:CreateTexture(nil, "ARTWORK"); canvas.tiles[i] = t end
        local r, c = math.floor((i - 1) / cols), (i - 1) % cols
        t:ClearAllPoints()
        t:SetSize(L.tileWidth * scale, L.tileHeight * scale)
        t:SetPoint("TOPLEFT", canvas, "TOPLEFT", c * L.tileWidth * scale, -r * L.tileHeight * scale)
        t:SetTexture(fid)
        t:Show()
    end
    canvas:SetSize(L.layerWidth * scale, L.layerHeight * scale)
    return L.layerWidth, L.layerHeight
end

local function zonesOf(cont, onlyKnown)
    local out = {}
    local kids = C_Map.GetMapChildrenInfo and C_Map.GetMapChildrenInfo(cont, Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3) or {}
    for _, z in ipairs(kids) do
        local ok = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(z.mapID)
        if ok and ok[1] and C_Map.GetMapRectOnMap and C_Map.GetMapRectOnMap(z.mapID, cont) then
            local known = true
            if onlyKnown and C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures then
                local ex = C_MapExplorationInfo.GetExploredMapTextures(z.mapID)
                known = ex and #ex > 0
            end
            if known then out[#out + 1] = z end
        end
    end
    table.sort(out, function(a, b) return a.mapID < b.mapID end)
    return out
end

local function world(map, u, v)
    if not (C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok, c, p = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(u, v))
    if ok and p then local x, y = p:GetXY(); return c, x, y end
end

local function makeRounds(seed, onlyKnown)
    local r = seed and K.rng(seed) or function(n) return math.random(n) end
    local rounds = {}
    for i = 1, ROUNDS do
        local cont = CONTINENTS[r(#CONTINENTS)]
        local zs = zonesOf(cont, onlyKnown)
        if #zs == 0 then zs = zonesOf(cont, false) end
        if #zs > 0 then
            local z = zs[r(#zs)]
            rounds[#rounds + 1] = { cont = cont, zone = z.mapID, name = z.name,
                x = 0.2 + r(60) / 100, y = 0.2 + r(60) / 100 }
        end
    end
    return rounds
end

local function place(pin, map, u, v)
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", map, "TOPLEFT", u * map:GetWidth(), -v * map:GetHeight())
    pin:Show()
end

local function guess(u, v)
    local rd = game and game.rounds[game.i]
    if not rd or rd.done then return end
    local minX, maxX, minY, maxY = C_Map.GetMapRectOnMap(rd.zone, rd.cont)
    local tu, tv = minX + rd.x * (maxX - minX), minY + rd.y * (maxY - minY)
    local c1, x1, y1 = world(rd.cont, u, v)
    local c2, x2, y2 = world(rd.cont, tu, tv)
    local d = (x1 and x2) and math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2) or 99999
    local pts = math.floor(5000 * math.exp(-d / 1500) + 0.5)
    rd.done, rd.d, rd.pts, rd.gu, rd.gv, rd.tu, rd.tv = true, d, pts, u, v, tu, tv
    game.total = game.total + pts
    K.sound(pts > 3500 and "UI_QUEST_ROLLING_FORWARD_01" or "IG_ABILITY_ICON_DROP")
    if game.i == #game.rounds then
        db.guessrGames = (db.guessrGames or 0) + 1
        if game.total > (db.guessrBest or 0) then db.guessrBest = game.total; game.record = true end
        if game.daily then db.guessrDaily = db.guessrDaily or {}; db.guessrDaily[game.daily] = game.total end
    end
    refresh()
end

---------------------------------------------------------------------------
-- Zoom und Verschieben der Kontinentkarte
---------------------------------------------------------------------------
-- Mausposition im Kartenrahmen (Pixel ab oben links)
local function cursorIn(frame)
    local cx, cy = GetCursorPosition()
    local s = frame:GetEffectiveScale()
    return cx / s - frame:GetLeft(), frame:GetTop() - cy / s
end

-- Karte so legen, dass sie den Rahmen füllt bzw. mittig sitzt
local function clampMap(m)
    local cw, ch = m.lw * m.base * m.zoom, m.lh * m.base * m.zoom
    if cw <= MW then m.ox = (MW - cw) / 2 else m.ox = math.min(0, math.max(MW - cw, m.ox)) end
    if ch <= MH then m.oy = (MH - ch) / 2 else m.oy = math.min(0, math.max(MH - ch, m.oy)) end
    m.canvas:ClearAllPoints()
    m.canvas:SetPoint("TOPLEFT", m, "TOPLEFT", m.ox, -m.oy)
end

-- neue Zoomstufe; (fx, fy) bleibt unter der Maus stehen
local function setZoom(m, z, fx, fy)
    z = math.max(1, math.min(MAXZOOM, z))
    local cw, ch = m.lw * m.base * m.zoom, m.lh * m.base * m.zoom
    fx, fy = fx or MW / 2, fy or MH / 2
    local u, v = (fx - m.ox) / cw, (fy - m.oy) / ch
    m.zoom = z
    drawMap(m.canvas, m.cont, m.base * z)
    m.ox = fx - u * m.lw * m.base * z
    m.oy = fy - v * m.lh * m.base * z
    clampMap(m)
    if win.zoomText then win.zoomText:SetText(z > 1.01 and ("%.1f×"):format(z) or "") end
    refresh()
end

local function build()
    win = K.window({ name = "GreifzeitGuessr", w = 550, h = 700, title = "WO IST DAS?",
        c1 = K.CYAN, c2 = K.ORANGE, bg1 = { 0.02, 0.03, 0.06 }, bg2 = { 0.12, 0.08, 0.04 }, pointKey = "guessrPoint" })
    win:SetClampedToScreen(true)
    -- Ausschnitt
    local clip = CreateFrame("Frame", nil, win, "BackdropTemplate")
    clip:SetSize(VW, VH)
    clip:SetPoint("TOP", 0, -76)
    clip:SetClipsChildren(true)
    clip:SetBackdrop({ bgFile = K.WHITE8, edgeFile = K.WHITE8, edgeSize = 2 })
    clip:SetBackdropColor(0, 0, 0, 1)
    clip:SetBackdropBorderColor(K.ORANGE[1], K.ORANGE[2], K.ORANGE[3], 1)
    clip.canvas = CreateFrame("Frame", nil, clip)
    clip.canvas:SetFrameLevel(clip:GetFrameLevel() + 1)
    win.view = clip
    local q = K.text(win, 10, K.YELL, "OUTLINE"); q:SetPoint("TOP", clip, "BOTTOM", 0, -4)
    q:SetText("KLICK AUF DIE KARTE: WO LIEGT DIESER ORT?")
    -- Kontinentkarte
    local mf = CreateFrame("Button", nil, win, "BackdropTemplate")
    mf:SetSize(MW, MH)
    mf:SetPoint("TOP", clip, "BOTTOM", 0, -20)
    mf:SetBackdrop({ bgFile = K.WHITE8, edgeFile = K.WHITE8, edgeSize = 2 })
    mf:SetBackdropColor(0, 0, 0, 1)
    mf:SetBackdropBorderColor(K.CYAN[1], K.CYAN[2], K.CYAN[3], 1)
    mf:SetClipsChildren(true)
    mf.canvas = CreateFrame("Frame", nil, mf)
    mf.canvas:SetPoint("TOPLEFT")
    mf.canvas:SetFrameLevel(mf:GetFrameLevel() + 1)
    mf.canvas:EnableMouse(false)
    mf.zoom, mf.base, mf.ox, mf.oy, mf.lw, mf.lh = 1, 1, 0, 0, MW, MH
    -- kurzer Klick = Tipp, Ziehen = verschieben
    mf:RegisterForClicks()
    mf:SetScript("OnMouseDown", function(self, b)
        if b ~= "LeftButton" and b ~= "RightButton" then return end
        local x, y = cursorIn(self)
        self.press = { x = x, y = y, ox = self.ox, oy = self.oy, moved = false, b = b }
    end)
    mf:SetScript("OnUpdate", function(self)
        local p = self.press
        if not p then return end
        local x, y = cursorIn(self)
        if not p.moved and (math.abs(x - p.x) > DRAG or math.abs(y - p.y) > DRAG) then p.moved = true end
        if p.moved then
            self.ox, self.oy = p.ox + (x - p.x), p.oy + (y - p.y)
            clampMap(self)
        end
    end)
    mf:SetScript("OnMouseUp", function(self, b)
        local p = self.press
        self.press = nil
        if not p or p.moved or b ~= "LeftButton" then return end
        local x, y = cursorIn(self)
        local u = (x - self.ox) / self.canvas:GetWidth()
        local v = (y - self.oy) / self.canvas:GetHeight()
        if u >= 0 and u <= 1 and v >= 0 and v <= 1 then guess(u, v) end
    end)
    mf:EnableMouseWheel(true)
    mf:SetScript("OnMouseWheel", function(self, delta)
        if not self.cont then return end
        local x, y = cursorIn(self)
        setZoom(self, self.zoom * (delta > 0 and 1.5 or 1 / 1.5), x, y)
    end)
    mf:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Klick: Tipp abgeben", 1, 1, 1)
        GameTooltip:AddLine("Mausrad: zoomen · Ziehen: verschieben", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    mf:SetScript("OnLeave", function(self) self.press = nil; GameTooltip_Hide() end)
    win.map = mf
    local hint = K.text(win, 10, K.CYAN, "OUTLINE"); hint:SetPoint("TOPLEFT", mf, "BOTTOMLEFT", 2, -4)
    hint:SetText("MAUSRAD: ZOOMEN  ·  ZIEHEN: VERSCHIEBEN")
    win.zoomText = K.text(win, 10, K.YELL, "OUTLINE"); win.zoomText:SetPoint("TOPRIGHT", mf, "BOTTOMRIGHT", -2, -4)
    -- Lupe: + / – / ganze Karte
    local function zbtn(label, x, fn)
        local b = CreateFrame("Button", nil, mf, "BackdropTemplate")
        b:SetSize(24, 22); b:SetPoint("TOPRIGHT", mf, "TOPRIGHT", x, -4)
        b:SetFrameLevel(mf:GetFrameLevel() + 10)
        b:SetBackdrop({ bgFile = K.WHITE8, edgeFile = K.WHITE8, edgeSize = 1 })
        b:SetBackdropColor(0, 0, 0, 0.7); b:SetBackdropBorderColor(K.CYAN[1], K.CYAN[2], K.CYAN[3], 1)
        local t = K.text(b, 13, K.CYAN, "OUTLINE"); t:SetPoint("CENTER"); t:SetText(label)
        b:SetScript("OnClick", fn)
    end
    zbtn("+", -60, function() setZoom(mf, mf.zoom * 1.5) end)
    zbtn("-", -32, function() setZoom(mf, mf.zoom / 1.5) end)
    zbtn("1×", -4, function() setZoom(mf, 1) end)
    local function pin(c)
        local p = mf.canvas:CreateTexture(nil, "OVERLAY", nil, 2)
        p:SetTexture(K.CIRCLE); p:SetSize(12, 12); p:SetVertexColor(c[1], c[2], c[3], 1)
        p:Hide()
        return p
    end
    win.pinGuess = pin(K.PINK)
    win.pinTrue = pin(K.GREEN)
    win.line = mf.canvas:CreateLine(nil, "OVERLAY", nil, 1)
    win.line:SetThickness(2)
    win.line:SetColorTexture(1, 1, 1, 0.8)
    win.line:Hide()

    win.nextBtn = K.button(win, "WEITER", 14, 90, K.GREEN, function() nextRound() end)
    K.button(win, "NEU", 108, 60, K.CYAN, function() mod_newGame(false) end)
    K.button(win, "TAG", 172, 56, K.PINK, function() mod_newGame(true) end)
    win.knownBtn = K.button(win, "BEKANNT", 232, 86, K.YELL, function()
        db.guessrKnown = not db.guessrKnown
        mod_newGame(false)
    end)
    win.knownBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Nur Zonen, die du schon erkundet hast: " .. (db.guessrKnown and "AN" or "AUS"), 1, 1, 1)
        GameTooltip:Show()
    end)
    win.knownBtn:SetScript("OnLeave", GameTooltip_Hide)
end

local function showRound()
    local rd = game.rounds[game.i]
    if not rd then return end
    -- Ausschnitt um den Zielpunkt
    local layers = C_Map.GetMapArtLayers(rd.zone)
    local L = layers[1]
    local s = VW / (ZOOM * L.layerWidth)
    drawMap(win.view.canvas, rd.zone, s)
    win.view.canvas:ClearAllPoints()
    win.view.canvas:SetPoint("TOPLEFT", win.view, "TOPLEFT",
        VW / 2 - rd.x * L.layerWidth * s, -(VH / 2 - rd.y * L.layerHeight * s))
    -- Kontinentkarte einpassen (jede Runde wieder ganz)
    local m = win.map
    local CL = C_Map.GetMapArtLayers(rd.cont)[1]
    m.cont, m.lw, m.lh = rd.cont, CL.layerWidth, CL.layerHeight
    m.base = math.min(MW / CL.layerWidth, MH / CL.layerHeight)
    m.zoom = 1
    drawMap(m.canvas, rd.cont, m.base)
    clampMap(m)
    win.zoomText:SetText("")
    win.pinGuess:Hide(); win.pinTrue:Hide(); win.line:Hide()
end

refresh = function()
    if not win then return end
    win.hi:SetText(("BESTWERT  %d   ·   SPIELE  %d"):format(db.guessrBest or 0, db.guessrGames or 0))
    if not game or not game.rounds[game.i] then
        win.sub:SetText("Karten nicht verfügbar")
        return
    end
    local rd = game.rounds[game.i]
    win.sub:SetText(("%s   ·   RUNDE %d/%d   ·   PUNKTE %d%s"):format(game.daily and ("TAG " .. game.daily) or "FREI",
        game.i, #game.rounds, game.total, db.guessrKnown and "   ·   BEKANNT" or ""))
    if rd.done then
        place(win.pinGuess, win.map.canvas, rd.gu, rd.gv)
        place(win.pinTrue, win.map.canvas, rd.tu, rd.tv)
        win.line:SetStartPoint("TOPLEFT", win.map.canvas, rd.gu * win.map.canvas:GetWidth(), -rd.gv * win.map.canvas:GetHeight())
        win.line:SetEndPoint("TOPLEFT", win.map.canvas, rd.tu * win.map.canvas:GetWidth(), -rd.tv * win.map.canvas:GetHeight())
        win.line:Show()
        local dist = rd.d >= 1000 and ("%.1f km"):format(rd.d / 1000) or (math.floor(rd.d) .. " m")
        local last = game.i == #game.rounds
        win.msg:SetText(("%s · %s · +%d%s"):format(rd.name, dist, rd.pts,
            last and ("\nGESAMT " .. game.total .. (game.record and " – NEUER BESTWERT!" or "")) or ""))
        win.nextBtn.label:SetText(last and "NOCHMAL" or "WEITER")
        if rd.pts >= 4500 then win.blink:Play() else win.blink:Stop(); win.msg:SetAlpha(1) end
    else
        win.blink:Stop(); win.msg:SetAlpha(1)
        win.msg:SetText("")
        win.nextBtn.label:SetText("WEITER")
    end
end

nextRound = function()
    if not game then return end
    local rd = game.rounds[game.i]
    if rd and not rd.done then return end
    if game.i >= #game.rounds then mod_newGame(false) return end
    game.i = game.i + 1
    showRound()
    refresh()
end

mod_newGame = function(daily)
    local d = K.today()
    local seed = daily and K.daySeed(d, 3131) or nil
    game = { rounds = makeRounds(seed, (not daily) and db.guessrKnown), i = 1, total = 0, daily = daily and d or nil }
    if not win then build() end
    win:Show()
    if game.rounds[1] then showRound() end
    refresh()
end

local function open()
    db = K.db()
    db.last = "guessr"
    if not win or not game then
        mod_newGame(not (db.guessrDaily and db.guessrDaily[K.today()]))
    else
        win:Show(); refresh()
    end
end

GreifzeitRaetsel = GreifzeitRaetsel or { open = {} }
GreifzeitRaetsel.open.guessr = open
