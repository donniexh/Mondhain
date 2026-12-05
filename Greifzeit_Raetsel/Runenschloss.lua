-- Greifzeit – Rätsel: Runenschloss (Ben 01.12.)
--
-- Ein Schloss mit 4 Runen. Rate die Folge – nach jedem Versuch zeigen Steine:
--   gold   = richtige Rune an der richtigen Stelle
--   silber = Rune kommt vor, steht aber woanders
-- 8 Versuche. Kein Zeitdruck: das Fenster bleibt nach der Landung offen.
-- „Rätsel des Tages“: für alle gleich (aus dem Datum) – später für die Gildenhalle.
-- Öffnet sich beim Abflug (abschaltbar) oder über das Greifzeit-Menü / /raetsel.

local RUNES = {
    { icon = "Interface\\Icons\\Spell_Fire_Fire", name = "Feuer" },
    { icon = "Interface\\Icons\\Spell_Frost_FrostBolt02", name = "Frost" },
    { icon = "Interface\\Icons\\Spell_Nature_Lightning", name = "Natur" },
    { icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt", name = "Schatten" },
    { icon = "Interface\\Icons\\Spell_Holy_HolyBolt", name = "Licht" },
    { icon = "Interface\\Icons\\Spell_Arcane_StarFire", name = "Arkan" },
}
local SLOTS, TRIES = 4, 8
local GOLD, WHITE8 = { 1, 0.82, 0.25 }, "Interface\\Buttons\\WHITE8x8"

local db
local game        -- { code = {…}, rows = { {…}, … }, cur = {…}, daily = "2026-12-01", over = nil|"won"|"lost" }
local win

local function Say(m) print("|cffffd100Runenschloss|r: " .. m) end
local function today() return date("%Y-%m-%d") end

-- kleiner Zufall mit Startwert (Rätsel des Tages: für alle gleich)
local function rng(seed)
    local s = seed % 2147483647
    if s <= 0 then s = s + 2147483646 end
    return function(n)
        s = (s * 16807) % 2147483647
        return (s % n) + 1
    end
end
local function makeCode(seed)
    local r = rng(seed)
    local pool, code = { 1, 2, 3, 4, 5, 6 }, {}
    for i = 1, SLOTS do                       -- 4 verschiedene Runen
        local k = r(#pool)
        code[i] = table.remove(pool, k)
    end
    return code
end
local function daySeed(d)
    local y, m, dd = d:match("(%d+)-(%d+)-(%d+)")
    return tonumber(y) * 10000 + tonumber(m) * 100 + tonumber(dd) + 7331
end

local function score(code, guess)
    local gold, silver = 0, 0
    local restC, restG = {}, {}
    for i = 1, SLOTS do
        if guess[i] == code[i] then gold = gold + 1
        else restC[code[i]] = (restC[code[i]] or 0) + 1; restG[#restG + 1] = guess[i] end
    end
    for _, g in ipairs(restG) do
        if (restC[g] or 0) > 0 then silver = silver + 1; restC[g] = restC[g] - 1 end
    end
    return gold, silver
end

---------------------------------------------------------------------------
-- Fenster – Arcade-Automat (Ben 01.12.: „Arcade, japanisch, darf drüber sein“)
-- Neonrahmen in Pink und Cyan, der pulsiert, Bildröhren-Streifen, HI-SCORE-Zeile,
-- blinkendes PRESS START / GAME OVER. Steine groß und eindeutig:
--   grün gefüllt  = richtige Rune an der richtigen Stelle
--   gelber Ring   = Rune kommt vor, steht aber woanders
---------------------------------------------------------------------------
local PINK, CYAN, YELL = { 1, 0.18, 0.75 }, { 0.15, 0.95, 1 }, { 1, 0.92, 0.15 }
local HIT, NEAR = { 0.2, 1, 0.35 }, { 1, 0.85, 0.1 }
local CIRCLE = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local FONT = "Fonts\\FRIZQT__.TTF"

local function neonEdge(f, inset, c, th, layer)
    local t = {}
    for k, pts in pairs({ top = { "TOPLEFT", "TOPRIGHT" }, bottom = { "BOTTOMLEFT", "BOTTOMRIGHT" },
                          left = { "TOPLEFT", "BOTTOMLEFT" }, right = { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local x = f:CreateTexture(nil, layer or "BORDER")
        x:SetColorTexture(c[1], c[2], c[3], 1)
        local horiz = (k == "top" or k == "bottom")
        local sx = (k == "right") and -inset or inset
        local sy = (k == "bottom") and inset or -inset
        x:SetPoint(pts[1], f, pts[1], horiz and inset or sx, horiz and sy or -inset)
        x:SetPoint(pts[2], f, pts[2], horiz and -inset or sx, horiz and sy or inset)
        if horiz then x:SetHeight(th) else x:SetWidth(th) end
        t[#t + 1] = x
    end
    return t
end

local function slotButton(parent, size)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(size, size)
    b:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
    b:SetBackdropColor(0.05, 0.02, 0.09, 0.95)
    b:SetBackdropBorderColor(0.3, 0.12, 0.35, 1)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 3, -3); b.icon:SetPoint("BOTTOMRIGHT", -3, 3)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return b
end

local function neonText(parent, size, c, outline)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, outline or "THICKOUTLINE")
    fs:SetTextColor(c[1], c[2], c[3])
    fs:SetShadowColor(c[1] * 0.5, c[2] * 0.5, c[3] * 0.5, 0.9)
    fs:SetShadowOffset(2, -2)
    return fs
end

local refresh
local mod_new, mod_check

local function build()
    win = CreateFrame("Frame", "GreifzeitRunenschloss", UIParent, "BackdropTemplate")
    win:SetSize(300, 540)
    local p = db.point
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
        db.point = { a, "UIParent", c, x, y }
    end)
    win:SetBackdrop({ bgFile = WHITE8 })
    win:SetBackdropColor(0.03, 0.01, 0.07, 0.97)

    -- Hintergrund: Verlauf Violett → Schwarz + Bildröhren-Streifen
    local grad = win:CreateTexture(nil, "BACKGROUND", nil, 1)
    grad:SetAllPoints()
    grad:SetTexture(WHITE8)
    if grad.SetGradient and CreateColor then
        pcall(grad.SetGradient, grad, "VERTICAL", CreateColor(0.02, 0.01, 0.05, 1), CreateColor(0.16, 0.03, 0.22, 1))
    end
    for y = 0, 540, 3 do
        local ln = win:CreateTexture(nil, "BACKGROUND", nil, 3)
        ln:SetColorTexture(0, 0, 0, 0.22)
        ln:SetHeight(1)
        ln:SetPoint("TOPLEFT", 0, -y); ln:SetPoint("TOPRIGHT", 0, -y)
    end
    -- Sonne hinter dem Titel (Synthwave)
    local sun = win:CreateTexture(nil, "BACKGROUND", nil, 2)
    sun:SetTexture(CIRCLE)
    sun:SetSize(120, 120)
    sun:SetPoint("TOP", 0, 30)
    sun:SetVertexColor(1, 0.35, 0.55, 0.28)

    -- Doppelter Neonrahmen, der pulsiert
    local outer = neonEdge(win, 0, PINK, 3)
    local inner = neonEdge(win, 6, CYAN, 2)
    local glow = CreateFrame("Frame", nil, win)
    glow:SetAllPoints()
    local ag = glow:CreateAnimationGroup()
    ag:SetLooping("BOUNCE")
    local a1 = ag:CreateAnimation("Alpha")
    a1:SetFromAlpha(1); a1:SetToAlpha(0.45); a1:SetDuration(0.9)
    for _, t in ipairs(outer) do t:SetParent(glow) end
    ag:Play()
    -- Ecken-Sterne
    for _, pt in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
        local st = neonText(win, 16, YELL)
        st:SetText("*")
        st:SetPoint("CENTER", win, pt, (pt:find("LEFT") and 10 or -10), (pt:find("TOP") and -10 or 10))
    end

    -- Titel
    win.title = neonText(win, 24, PINK)
    win.title:SetPoint("TOP", 0, -18)
    win.title:SetText("RUNEN-SCHLOSS")
    local title2 = neonText(win, 24, CYAN)          -- versetzter Schatten-Titel
    title2:SetPoint("CENTER", win.title, "CENTER", -2, 2)
    title2:SetText("RUNEN-SCHLOSS")
    title2:SetAlpha(0.45)
    title2:SetDrawLayer("ARTWORK")
    win.hi = neonText(win, 11, YELL, "OUTLINE")
    win.hi:SetPoint("TOP", win.title, "BOTTOM", 0, -6)
    win.sub = neonText(win, 10, CYAN, "OUTLINE")
    win.sub:SetPoint("TOP", win.hi, "BOTTOM", 0, -3)

    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)

    -- Legende
    local function legend(x, c, filled, text)
        local d = win:CreateTexture(nil, "ARTWORK")
        d:SetTexture(CIRCLE); d:SetSize(12, 12)
        d:SetPoint("TOPLEFT", x, -86)
        d:SetVertexColor(c[1], c[2], c[3], filled and 1 or 0.9)
        local lt = neonText(win, 10, c, "OUTLINE")
        lt:SetPoint("LEFT", d, "RIGHT", 4, 0)
        lt:SetText(text)
    end
    legend(20, HIT, true, "RICHTIG + PLATZ")
    legend(160, NEAR, true, "RICHTIG, ANDERER PLATZ")

    -- 8 Reihen: Nummer, 4 Runen, 4 große Steine
    win.rows = {}
    local top = -108
    for row = 1, TRIES do
        local rw = { slots = {}, pins = {} }
        local num = neonText(win, 12, PINK, "OUTLINE")
        num:SetPoint("TOPLEFT", 14, top - (row - 1) * 40 - 10)
        num:SetText(row)
        rw.num = num
        for i = 1, SLOTS do
            local sl = slotButton(win, 34)
            sl:SetPoint("TOPLEFT", 34 + (i - 1) * 38, top - (row - 1) * 40)
            sl:SetScript("OnClick", function()
                if game and not game.over and row == #game.rows + 1 and game.cur[i] then
                    game.cur[i] = nil
                    refresh()
                end
            end)
            rw.slots[i] = sl
        end
        for i = 1, SLOTS do
            local ring = win:CreateTexture(nil, "ARTWORK", nil, 1)
            ring:SetTexture(CIRCLE)
            ring:SetSize(16, 16)
            local col, ln = (i - 1) % 2, math.floor((i - 1) / 2)
            ring:SetPoint("TOPLEFT", 34 + SLOTS * 38 + 10 + col * 20, top - (row - 1) * 40 - ln * 18)
            local core = win:CreateTexture(nil, "ARTWORK", nil, 2)
            core:SetTexture(CIRCLE)
            core:SetPoint("CENTER", ring)
            core:SetSize(10, 10)
            rw.pins[i] = { ring = ring, core = core }
        end
        win.rows[row] = rw
    end

    -- Runen zur Auswahl
    win.pick = {}
    local py = top - TRIES * 40 - 6
    for k, ru in ipairs(RUNES) do
        local pb = slotButton(win, 38)
        pb:SetPoint("TOPLEFT", 20 + (k - 1) * 44, py)
        pb.icon:SetTexture(ru.icon)
        pb:SetBackdropBorderColor(CYAN[1], CYAN[2], CYAN[3], 1)
        pb:SetHighlightTexture(WHITE8)
        pb:GetHighlightTexture():SetVertexColor(1, 0.3, 0.8, 0.25)
        pb:SetScript("OnClick", function()
            if not game or game.over then return end
            for i = 1, SLOTS do
                if not game.cur[i] then game.cur[i] = k; refresh() return end
            end
        end)
        pb:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(ru.name); GameTooltip:Show()
        end)
        pb:SetScript("OnLeave", GameTooltip_Hide)
        win.pick[k] = pb
    end

    -- Neon-Knöpfe
    local function btn(text, x, w, c, fn)
        local bt = CreateFrame("Button", nil, win, "BackdropTemplate")
        bt:SetSize(w, 26)
        bt:SetPoint("BOTTOMLEFT", x, 16)
        bt:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
        bt:SetBackdropColor(c[1] * 0.15, c[2] * 0.15, c[3] * 0.15, 0.95)
        bt:SetBackdropBorderColor(c[1], c[2], c[3], 1)
        bt.t = neonText(bt, 12, c, "OUTLINE")
        bt.t:SetPoint("CENTER")
        bt.t:SetText(text)
        bt:SetHighlightTexture(WHITE8)
        bt:GetHighlightTexture():SetVertexColor(c[1], c[2], c[3], 0.25)
        bt:SetScript("OnClick", fn)
        bt.SetLit = function(self, on) self:SetAlpha(on and 1 or 0.35); self:EnableMouse(on) end
        return bt
    end
    win.check = btn("PRÜFEN!", 16, 84, YELL, function() mod_check() end)
    win.daily = btn("TAGESRÄTSEL", 104, 112, PINK, function() mod_new(true) end)
    win.new = btn("NEU", 220, 64, CYAN, function() mod_new(false) end)

    win.msg = neonText(win, 14, YELL)
    win.msg:SetPoint("BOTTOM", 0, 50)
    win.msg:SetWidth(280)
    -- Blinken für PRESS START / GAME OVER
    local blink = win.msg:CreateAnimationGroup()
    blink:SetLooping("BOUNCE")
    local b1 = blink:CreateAnimation("Alpha"); b1:SetFromAlpha(1); b1:SetToAlpha(0.15); b1:SetDuration(0.5)
    win.blink = blink
end

refresh = function()
    if not win then return end
    win.hi:SetText(("HI-SCORE  %s VERSUCHE   ·   GELÖST  %d"):format(db.best and tostring(db.best) or "-", db.solved or 0))
    win.sub:SetText(game and (game.daily and ("TAGESRÄTSEL  " .. game.daily) or "FREIES SPIEL") or "")
    for row = 1, TRIES do
        local rw = win.rows[row]
        local guess = game and (game.rows[row] or (row == #game.rows + 1 and not game.over and game.cur))
        local active = game and not game.over and row == #game.rows + 1
        rw.num:SetTextColor(active and YELL[1] or PINK[1], active and YELL[2] or PINK[2], active and YELL[3] or PINK[3])
        rw.num:SetAlpha((active or (game and game.rows[row])) and 1 or 0.35)
        for i = 1, SLOTS do
            local sl = rw.slots[i]
            local v = guess and guess[i]
            sl.icon:SetTexture(v and RUNES[v].icon or nil)
            if active then sl:SetBackdropBorderColor(YELL[1], YELL[2], YELL[3], 1)
            else sl:SetBackdropBorderColor(0.3, 0.12, 0.35, 1) end
        end
        local res = game and game.res and game.res[row]
        for i = 1, SLOTS do
            local pin = rw.pins[i]
            if res and i <= res[1] then                       -- richtig + Platz: grün, voll
                pin.ring:SetVertexColor(HIT[1], HIT[2], HIT[3], 1)
                pin.core:SetVertexColor(HIT[1], HIT[2], HIT[3], 1); pin.core:Show()
            elseif res and i <= res[1] + res[2] then          -- anderer Platz: gelber Ring
                pin.ring:SetVertexColor(NEAR[1], NEAR[2], NEAR[3], 1)
                pin.core:SetVertexColor(0.05, 0.02, 0.09, 1); pin.core:Show()
            else                                              -- nichts
                pin.ring:SetVertexColor(0.25, 0.12, 0.3, res and 0.9 or 0.4)
                pin.core:Hide()
            end
        end
    end
    if game and game.over then
        if game.over == "won" then
            win.msg:SetText(("GEKNACKT!  %d %s"):format(#game.rows, #game.rows == 1 and "VERSUCH" or "VERSUCHE"))
            win.msg:SetTextColor(HIT[1], HIT[2], HIT[3])
        else
            local code = {}
            for i, v in ipairs(game.code) do code[i] = RUNES[v].name:upper() end
            win.msg:SetText("GAME OVER\n" .. table.concat(code, " · "))
            win.msg:SetTextColor(PINK[1], PINK[2], PINK[3])
        end
        win.blink:Play()
    else
        win.blink:Stop(); win.msg:SetAlpha(1)
        win.msg:SetTextColor(YELL[1], YELL[2], YELL[3])
        local any = game and game.cur and next(game.cur)
        win.msg:SetText((game and #game.rows == 0 and not any) and "PRESS START" or "")
        if game and #game.rows == 0 and not any then win.blink:Play() end
    end
    local full = game and not game.over and game.cur[1] and game.cur[2] and game.cur[3] and game.cur[4]
    win.check:SetLit(full and true or false)
end

---------------------------------------------------------------------------
-- Spiel
---------------------------------------------------------------------------
mod_new = function(daily)
    local d = today()
    if daily then
        local saved = db.dailyGame
        if saved and saved.daily == d then
            game = saved                               -- heutiges Rätsel fortsetzen
        else
            game = { code = makeCode(daySeed(d)), rows = {}, res = {}, cur = {}, daily = d }
            db.dailyGame = game
        end
    else
        game = { code = makeCode(math.floor(GetTime() * 1000) + time()), rows = {}, res = {}, cur = {} }
    end
    if not win then build() end
    win:Show()
    refresh()
end

mod_check = function()
    if not game or game.over then return end
    local guess = {}
    for i = 1, SLOTS do if not game.cur[i] then return end guess[i] = game.cur[i] end
    local gold, silver = score(game.code, guess)
    game.rows[#game.rows + 1] = guess
    game.res[#game.rows] = { gold, silver }
    game.cur = {}
    if gold == SLOTS then
        game.over = "won"
        db.solved = (db.solved or 0) + 1
        if not db.best or #game.rows < db.best then db.best = #game.rows end
        if game.daily then
            db.dailyDone = db.dailyDone or {}
            db.dailyDone[game.daily] = #game.rows
        end
        PlaySound(SOUNDKIT and SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01 or 3093)
    elseif #game.rows >= TRIES then
        game.over = "lost"
    end
    refresh()
end

local function open()
    db.last = "schloss"
    if not win or not game then
        -- heutiges Rätsel, falls noch offen – sonst ein freies
        local dd = db.dailyDone and db.dailyDone[today()]
        mod_new(not dd)
    else
        win:Show()
        refresh()
    end
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, _, name)
    if name ~= "Greifzeit_Raetsel" then return end
    GreifzeitRaetselDB = GreifzeitRaetselDB or {}
    db = GreifzeitRaetselDB
    if db.auto == nil then db.auto = true end
    local API = rawget(_G, "GreifzeitAPI")
    if API then
        -- beim Abflug: das zuletzt gespielte Rätsel
        API.OnTakeOff(function()
            if not db.auto then return end
            C_Timer.After(2, function()
                local fn = GreifzeitRaetsel.open[db.last or "schloss"] or GreifzeitRaetsel.open.schloss or open
                fn()
            end)
        end)
        API.MenuItems[#API.MenuItems + 1] = { "Runenschloss", open }
        API.MenuItems[#API.MenuItems + 1] = { "Tavernenzauber (Kartenspiel)", function() GreifzeitRaetsel.open.duell() end }
        API.MenuItems[#API.MenuItems + 1] = { "Wo ist das? (Karten raten)", function() GreifzeitRaetsel.open.guessr() end }
        API.MenuItems[#API.MenuItems + 1] = { "Murlocs hauen", function() GreifzeitRaetsel.open.murloc() end }
        API.MenuItems[#API.MenuItems + 1] = { "Gnomengarten", function() GreifzeitRaetsel.open.garten() end }
        API.MenuItems[#API.MenuItems + 1] = { "Grabräuber von Ahn'Qiraj", function() GreifzeitRaetsel.open.grab() end }
        API.MenuItems[#API.MenuItems + 1] = { "Beim Abflug automatisch öffnen (zuletzt gespielt)",
            function() db.auto = not db.auto end, check = function() return db.auto end }
    end
end)

GreifzeitRaetsel = GreifzeitRaetsel or { open = {} }
GreifzeitRaetsel.open.schloss = function() open() end

SLASH_GREIFZEITRAETSEL1 = "/raetsel"
SLASH_GREIFZEITRAETSEL2 = "/rätsel"
SlashCmdList.GREIFZEITRAETSEL = function(msg)
    msg = (msg or ""):lower()
    if msg == "neu" then mod_new(false)
    elseif msg == "tag" then mod_new(true)
    elseif msg == "auto" then
        db.auto = not db.auto
        Say("beim Abflug öffnen: " .. (db.auto and "an" or "aus"))
    elseif msg == "guessr" or msg == "wo" or msg == "karte" then GreifzeitRaetsel.open.guessr()
    elseif msg == "murloc" or msg == "mrgl" or msg == "hauen" then GreifzeitRaetsel.open.murloc()
    elseif msg == "garten" or msg == "gnom" then GreifzeitRaetsel.open.garten()
    elseif msg == "grab" or msg == "grabraeuber" then GreifzeitRaetsel.open.grab()
    elseif msg == "duell" or msg == "karten" or msg == "taverne" then GreifzeitRaetsel.open.duell()
    elseif msg == "stats" then
        Say(("gelöst: %d · bester Versuch: %s"):format(db.solved or 0, db.best and tostring(db.best) or "–"))
    else open() end
end
