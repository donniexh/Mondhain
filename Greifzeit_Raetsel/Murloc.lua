-- Greifzeit – Rätsel: Murlocs hauen (Ben 03.12.)
--
-- Murlocs ploppen aus neun Löchern am Strand – draufklicken! Ein goldener Murloc
-- bringt 5 Punkte, den Gnom bitte in Ruhe lassen (–2). Eine Runde dauert 45 s.
-- ENTSPANNT: ohne Uhr, ohne Gnom, einfach so lange klopfen, wie man mag.

local K = GreifzeitRaetselKit
local db, win, game
local ROUND = 45
local MURLOC = "Interface\\Icons\\INV_Misc_Head_Murloc_01"
local GNOME = "Interface\\Icons\\INV_Misc_Head_Gnome_01"
local QUIPS = { "Mrgl!", "Mrrrggk!", "Aaaaughibbrgubugbugrguburgle!", "Mglrmglmglmgl!", "Rwlrwlrwl!" }

local refresh, mod_start

local function mrgl()
    -- Murloc-Geräusch (Datei-ID aus dem Spiel); sonst ein Standard-Klick
    if not pcall(PlaySoundFile, 556000, "SFX") then K.sound("IG_ABILITY_ICON_DROP") end
end

local function popOne()
    if not game or game.over then return end
    local free = {}
    for i = 1, 9 do if not game.up[i] then free[#free + 1] = i end end
    if #free == 0 then return end
    local i = free[math.random(#free)]
    local r = math.random()
    local kind = "murloc"
    if r < 0.08 then kind = "gold" elseif r < 0.2 and not game.relaxed then kind = "gnome" end
    local stay = game.relaxed and 1.6 or math.max(0.7, 1.4 - game.score * 0.01)
    game.up[i] = { kind = kind, til = GetTime() + stay }
    local h = win.holes[i]
    h.face:SetTexture(kind == "gnome" and GNOME or MURLOC)
    if kind == "gold" then h.face:SetVertexColor(1, 0.85, 0.2) else h.face:SetVertexColor(1, 1, 1) end
    h.face:Show()
    h.pop:Stop(); h.pop:Play()
end

local function hit(i)
    if not game or game.over then return end
    local u = game.up[i]
    if not u then return end
    local h = win.holes[i]
    if u.kind == "gnome" then
        game.score = math.max(0, game.score - 2)
        h.say:SetText("|cffff6060Au! –2|r")
        K.sound("IG_PLAYER_INVITE_DECLINE")
    else
        local p = u.kind == "gold" and 5 or 1
        game.score = game.score + p
        game.hits = game.hits + 1
        h.say:SetText((u.kind == "gold" and "|cffffd100+5 " or "|cffffffff") .. QUIPS[math.random(#QUIPS)] .. "|r")
        mrgl()
    end
    h.sayAg:Stop(); h.sayAg:Play()
    game.up[i] = nil
    h.face:Hide()
    refresh()
end

local function build()
    win = K.window({ name = "GreifzeitMurloc", w = 320, h = 430, title = "MURLOCS HAUEN",
        c1 = K.CYAN, c2 = K.GREEN, bg1 = { 0.02, 0.05, 0.08 }, bg2 = { 0.25, 0.2, 0.1 }, pointKey = "murlocPoint" })
    win.holes = {}
    local S, G = 80, 14
    local gx, gy = (320 - (3 * S + 2 * G)) / 2, -86
    for i = 1, 9 do
        local r, c = math.floor((i - 1) / 3), (i - 1) % 3
        local h = CreateFrame("Button", nil, win)
        h:SetSize(S, S)
        h:SetPoint("TOPLEFT", gx + c * (S + G), gy - r * (S + G))
        h.hole = h:CreateTexture(nil, "BACKGROUND")
        h.hole:SetTexture(K.CIRCLE)
        h.hole:SetSize(S, S * 0.45)
        h.hole:SetPoint("BOTTOM", 0, 2)
        h.hole:SetVertexColor(0.08, 0.05, 0.02, 1)
        h.sand = h:CreateTexture(nil, "BACKGROUND", nil, -1)
        h.sand:SetTexture(K.CIRCLE)
        h.sand:SetSize(S + 10, S * 0.55)
        h.sand:SetPoint("BOTTOM", 0, -2)
        h.sand:SetVertexColor(0.55, 0.45, 0.25, 0.8)
        h.face = h:CreateTexture(nil, "ARTWORK")
        h.face:SetSize(S * 0.72, S * 0.72)
        h.face:SetPoint("BOTTOM", 0, 10)
        h.face:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        h.face:Hide()
        h.pop = h.face:CreateAnimationGroup()
        local sc = h.pop:CreateAnimation("Scale")
        sc:SetScaleFrom(0.3, 0.3); sc:SetScaleTo(1, 1); sc:SetDuration(0.12); sc:SetOrigin("BOTTOM", 0, 0)
        h.say = K.text(h, 11, K.YELL, "OUTLINE")
        h.say:SetPoint("TOP", 0, 10)
        h.say:SetWidth(S + 40)
        h.sayAg = h.say:CreateAnimationGroup()
        local f = h.sayAg:CreateAnimation("Alpha"); f:SetFromAlpha(1); f:SetToAlpha(0); f:SetStartDelay(0.4); f:SetDuration(0.5)
        h.sayAg:SetScript("OnFinished", function() h.say:SetText("") end)
        h:SetScript("OnMouseDown", function() hit(i) end)
        win.holes[i] = h
    end
    K.button(win, "NEUE RUNDE", 14, 110, K.GREEN, function() mod_start(false) end)
    win.relaxBtn = K.button(win, "ENTSPANNT", 130, 110, K.CYAN, function() mod_start(true) end)
    K.button(win, "STOPP", 246, 60, K.PINK, function()
        if game and not game.over then game.over = true; refresh() end
    end)

    local t = 0
    win:SetScript("OnUpdate", function(_, el)
        if not game or game.over then return end
        local now = GetTime()
        for i = 1, 9 do
            local u = game.up[i]
            if u and now > u.til then game.up[i] = nil; win.holes[i].face:Hide() end
        end
        t = t + el
        local every = game.relaxed and 0.9 or math.max(0.35, 0.8 - game.score * 0.006)
        if t >= every then t = 0; popOne() end
        if not game.relaxed and now >= game.ends then
            game.over = true
            for i = 1, 9 do game.up[i] = nil; win.holes[i].face:Hide() end
            if game.score > (db.murlocBest or 0) then db.murlocBest = game.score; game.record = true end
            db.murlocRounds = (db.murlocRounds or 0) + 1
            K.sound("UI_QUEST_ROLLING_FORWARD_01")
        end
        if math.floor(now * 4) ~= game.lastTick then game.lastTick = math.floor(now * 4); refresh() end
    end)
end

refresh = function()
    if not win then return end
    win.hi:SetText(("REKORD  %d   ·   RUNDEN  %d"):format(db.murlocBest or 0, db.murlocRounds or 0))
    if not game then win.sub:SetText(""); return end
    local left = game.relaxed and "ENTSPANNT" or ("ZEIT  " .. math.max(0, math.ceil(game.ends - GetTime())))
    win.sub:SetText(("PUNKTE  %d   ·   %s"):format(game.score, left))
    if game.over then
        win.msg:SetText(game.record and ("NEUER REKORD: " .. game.score .. "!") or ("ENDE – " .. game.score .. " PUNKTE"))
        win.blink:Play()
    else
        win.blink:Stop(); win.msg:SetAlpha(1)
        win.msg:SetText(game.relaxed and "|cff9fd3ffkein Gnom, keine Uhr – einfach klopfen|r" or "")
    end
end

mod_start = function(relaxed)
    game = { score = 0, hits = 0, up = {}, relaxed = relaxed, ends = GetTime() + ROUND, over = false }
    if not win then build() end
    for i = 1, 9 do win.holes[i].face:Hide() end
    win:Show()
    refresh()
end

local function open()
    db = K.db()
    db.last = "murloc"
    if not win or not game then mod_start(true) else win:Show(); refresh() end
end

GreifzeitRaetsel = GreifzeitRaetsel or { open = {} }
GreifzeitRaetsel.open.murloc = open
