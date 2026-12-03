-- Greifzeit – Rätsel: Gnomengarten (Ben 03.12.)
--
-- Neun Beete. Klick auf ein leeres Beet: Samen setzen (die Sorte wählst du
-- unten). Pflanzen wachsen von selbst – mit der Zeit und bei jedem Flug ein
-- gutes Stück. Gießen (Klick auf eine wachsende Pflanze) beschleunigt sie.
-- Reif = leuchtet → Klick erntet. Selten wächst eine GOLDENE Pflanze.
-- Erntebuch zählt alles. Nichts kann eingehen, nichts eilt.

local K = GreifzeitRaetselKit
local db, win
local STAGES = 3

-- Name, Symbol, Minuten pro Stufe
local SEEDS = {
    { "Friedensblume", "Interface\\Icons\\INV_Misc_Flower_02", 4 },
    { "Silberblatt", "Interface\\Icons\\INV_Misc_Herb_10", 6 },
    { "Erdwurzel", "Interface\\Icons\\INV_Misc_Herb_07", 8 },
    { "Wilddornrose", "Interface\\Icons\\INV_Misc_Flower_01", 12 },
}
local SPROUT = "Interface\\Icons\\INV_Misc_Herb_01"
local GNOME_SAYS = {
    "Gärtnergnom: „Nicht zu viel gießen – die Erdwurzel ist empfindlich.“",
    "Gärtnergnom: „Fliegen tut den Pflanzen gut. Frag nicht, warum.“",
    "Gärtnergnom: „Ich habe mal eine Friedensblume mit Raketenantrieb gezüchtet.“",
    "Gärtnergnom: „Golden? Das ist Glück. Oder Ingenieurskunst.“",
    "Gärtnergnom: „Ruhig, ruhig. Das Silberblatt wächst, wenn es will.“",
}

local refresh

local function beds()
    db.garden = db.garden or {}
    return db.garden
end

-- Wachstum: Zeit + Flüge + Gießen
local function stageOf(p)
    if not p then return 0 end
    local per = SEEDS[p.s][3] * 60
    local grown = (time() - p.t) + (p.boost or 0)
    return math.min(STAGES, math.floor(grown / per))
end

local function plant(i)
    local s = db.gardenSeed or 1
    beds()[i] = { s = s, t = time(), boost = 0, gold = math.random() < 0.06 }
    K.sound("IG_ABILITY_ICON_DROP")
end

local function water(i)
    local p = beds()[i]
    if not p then return end
    local per = SEEDS[p.s][3] * 60
    local now = time()
    if p.watered and now - p.watered < 60 then
        win.msg:SetText("Gärtnergnom: „Die ist noch nass.“")
        return
    end
    p.watered = now
    p.boost = (p.boost or 0) + per * 0.5
    K.sound("UI_QUEST_ROLLING_FORWARD_01")
end

local function harvest(i)
    local p = beds()[i]
    if not p then return end
    db.gardenBook = db.gardenBook or {}
    local key = p.gold and ("gold" .. p.s) or tostring(p.s)
    db.gardenBook[key] = (db.gardenBook[key] or 0) + 1
    db.gardenTotal = (db.gardenTotal or 0) + 1
    win.msg:SetText((p.gold and "|cffffd100GOLDENE " or "|cff7fff7f") .. SEEDS[p.s][1]:upper() .. " GEERNTET!|r")
    beds()[i] = nil
    K.sound("LOOT_WINDOW_COIN_SOUND")
end

local function click(i)
    local p = beds()[i]
    if not p then plant(i)
    elseif stageOf(p) >= STAGES then harvest(i)
    else water(i) end
    refresh()
end

-- jeder Flug: alle Pflanzen eine halbe Stufe weiter
local function onFlight()
    for _, p in pairs(beds()) do
        p.boost = (p.boost or 0) + SEEDS[p.s][3] * 30
    end
end

local function build()
    win = K.window({ name = "GreifzeitGarten", w = 320, h = 470, title = "GNOMENGARTEN",
        c1 = K.GREEN, c2 = K.YELL, bg1 = { 0.03, 0.06, 0.02 }, bg2 = { 0.18, 0.12, 0.05 }, pointKey = "gartenPoint" })
    win.beds = {}
    local S, G = 80, 12
    local gx, gy = (320 - (3 * S + 2 * G)) / 2, -84
    for i = 1, 9 do
        local r, c = math.floor((i - 1) / 3), (i - 1) % 3
        local b = CreateFrame("Button", nil, win, "BackdropTemplate")
        b:SetSize(S, S)
        b:SetPoint("TOPLEFT", gx + c * (S + G), gy - r * (S + G))
        b:SetBackdrop({ bgFile = K.WHITE8, edgeFile = K.WHITE8, edgeSize = 2 })
        b:SetBackdropColor(0.22, 0.14, 0.07, 1)
        b:SetBackdropBorderColor(0.4, 0.28, 0.14, 1)
        for k = 1, 3 do   -- Furchen
            local f = b:CreateTexture(nil, "BACKGROUND", nil, 1)
            f:SetColorTexture(0.15, 0.09, 0.04, 1)
            f:SetHeight(3)
            f:SetPoint("LEFT", 4, (k - 2) * 18); f:SetPoint("RIGHT", -4, (k - 2) * 18)
        end
        b.glow = b:CreateTexture(nil, "ARTWORK", nil, 1)
        b.glow:SetTexture(K.CIRCLE); b.glow:SetPoint("CENTER"); b.glow:SetSize(S, S)
        b.glow:SetBlendMode("ADD")
        b.plant = b:CreateTexture(nil, "ARTWORK", nil, 2)
        b.plant:SetPoint("CENTER")
        b.plant:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.drop = K.text(b, 10, K.CYAN, "OUTLINE")
        b.drop:SetPoint("BOTTOMRIGHT", -4, 4)
        b.bar = b:CreateTexture(nil, "OVERLAY")
        b.bar:SetPoint("BOTTOMLEFT", 4, 4)
        b.bar:SetHeight(4)
        b.bar:SetColorTexture(0.4, 1, 0.45, 0.9)
        b:SetHighlightTexture(K.WHITE8)
        b:GetHighlightTexture():SetVertexColor(1, 1, 0.6, 0.12)
        b:SetScript("OnClick", function() click(i) end)
        b:SetScript("OnEnter", function(self)
            local p = beds()[i]
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if not p then
                GameTooltip:AddLine("Leeres Beet", 1, 1, 1)
                GameTooltip:AddLine("Klick: " .. SEEDS[db.gardenSeed or 1][1] .. " pflanzen", 0.6, 1, 0.6)
            else
                local st = stageOf(p)
                GameTooltip:AddLine((p.gold and "Goldene " or "") .. SEEDS[p.s][1], 1, 0.82, 0)
                if st >= STAGES then
                    GameTooltip:AddLine("Reif – Klick: ernten", 0.6, 1, 0.6)
                else
                    local per = SEEDS[p.s][3] * 60
                    local left = STAGES * per - ((time() - p.t) + (p.boost or 0))
                    GameTooltip:AddLine(("Stufe %d/%d · reif in ca. %d Min."):format(st, STAGES, math.max(1, math.ceil(left / 60))), 1, 1, 1)
                    GameTooltip:AddLine("Klick: gießen (schneller) · Fliegen hilft auch", 0.6, 0.85, 1)
                end
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        win.beds[i] = b
    end
    -- Samenwahl
    win.seeds = {}
    local sy = gy - 3 * (S + G) - 4
    local lbl = K.text(win, 10, K.YELL, "OUTLINE"); lbl:SetPoint("TOPLEFT", 18, sy - 12); lbl:SetText("SAMEN:")
    for k, sd in ipairs(SEEDS) do
        local b = CreateFrame("Button", nil, win, "BackdropTemplate")
        b:SetSize(36, 36)
        b:SetPoint("TOPLEFT", 78 + (k - 1) * 44, sy)
        b:SetBackdrop({ bgFile = K.WHITE8, edgeFile = K.WHITE8, edgeSize = 2 })
        b:SetBackdropColor(0.05, 0.05, 0.05, 1)
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetPoint("TOPLEFT", 2, -2); t:SetPoint("BOTTOMRIGHT", -2, 2)
        t:SetTexture(sd[2]); t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b:SetScript("OnClick", function() db.gardenSeed = k; refresh() end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(sd[1], 1, 0.82, 0)
            GameTooltip:AddLine(("reif nach ca. %d Min. (Fliegen und Gießen beschleunigen)"):format(sd[3] * STAGES), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        win.seeds[k] = b
    end
    K.button(win, "ALLES ERNTEN", 14, 120, K.GREEN, function()
        local n = 0
        for i = 1, 9 do
            local p = beds()[i]
            if p and stageOf(p) >= STAGES then harvest(i); n = n + 1 end
        end
        if n == 0 then win.msg:SetText("Gärtnergnom: „Noch ist nichts reif.“") end
        refresh()
    end)
    K.button(win, "ALLES GIESSEN", 138, 120, K.CYAN, function()
        for i = 1, 9 do
            local p = beds()[i]
            if p and stageOf(p) < STAGES then water(i) end
        end
        refresh()
    end)
    K.button(win, "BUCH", 262, 44, K.YELL, function()
        local book = db.gardenBook or {}
        local parts = {}
        for k, sd in ipairs(SEEDS) do
            local n, g = book[tostring(k)] or 0, book["gold" .. k] or 0
            parts[#parts + 1] = ("%s %d%s"):format(sd[1], n, g > 0 and (" (+" .. g .. " golden)") or "")
        end
        win.msg:SetText(table.concat(parts, " · "))
    end)
    local t = 0
    win:SetScript("OnUpdate", function(_, el)
        t = t + el
        if t > 1 then t = 0; refresh() end
    end)
end

refresh = function()
    if not win then return end
    local ripe, growing = 0, 0
    for i = 1, 9 do
        local b, p = win.beds[i], beds()[i]
        if not p then
            b.plant:Hide(); b.glow:Hide(); b.bar:Hide(); b.drop:SetText("")
        else
            local st = stageOf(p)
            local S = b:GetWidth()
            b.plant:Show()
            if st == 0 then
                b.plant:SetTexture(SPROUT); b.plant:SetSize(S * 0.3, S * 0.3)
            else
                b.plant:SetTexture(SEEDS[p.s][2]); b.plant:SetSize(S * (0.35 + 0.15 * st), S * (0.35 + 0.15 * st))
            end
            if p.gold and st >= 2 then b.plant:SetVertexColor(1, 0.85, 0.3) else b.plant:SetVertexColor(1, 1, 1) end
            if st >= STAGES then
                ripe = ripe + 1
                b.glow:Show(); b.glow:SetVertexColor(p.gold and 1 or 0.5, p.gold and 0.85 or 1, p.gold and 0.2 or 0.5, 0.35)
                b.bar:Hide()
            else
                growing = growing + 1
                b.glow:Hide()
                local per = SEEDS[p.s][3] * 60
                local frac = math.min(1, ((time() - p.t) + (p.boost or 0)) / (STAGES * per))
                b.bar:SetWidth(math.max(1, (S - 8) * frac)); b.bar:Show()
            end
            b.drop:SetText(p.watered and time() - p.watered < 60 and "~" or "")
        end
    end
    for k, b in ipairs(win.seeds) do
        local on = (db.gardenSeed or 1) == k
        b:SetBackdropBorderColor(on and 1 or 0.3, on and 0.85 or 0.25, on and 0.2 or 0.15, 1)
    end
    win.hi:SetText(("GEERNTET  %d"):format(db.gardenTotal or 0))
    win.sub:SetText(("REIF  %d   ·   WÄCHST  %d   ·   FREI  %d"):format(ripe, growing, 9 - ripe - growing))
end

local function open()
    db = K.db()
    db.last = "garten"
    if not win then build() end
    win:Show()
    win.msg:SetText(GNOME_SAYS[math.random(#GNOME_SAYS)])
    refresh()
end

-- Flüge düngen
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    db = K.db()
    local API = rawget(_G, "GreifzeitAPI")
    if API and API.OnLand then API.OnLand(function() pcall(onFlight) end) end
end)

GreifzeitRaetsel = GreifzeitRaetsel or { open = {} }
GreifzeitRaetsel.open.garten = open
