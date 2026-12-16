-- Mondhain – Einheitenfenster
-- Spieler links und Ziel rechts neben den Leisten, so dass ein 16:9-Ausschnitt
-- aus der Bildmitte alles Wichtige zeigt. Dazu Ziel des Ziels, Begleiter und
-- (abschaltbar) Fokus.
--
--   Spieler: Porträt · Leben · Ressource · Druiden-Mana in Gestalt · Kombopunkte
--   Ziel:    Stufe als Plakette oben links · Leben · Ressource · Auren darüber
--
-- Werte absolut („1.240 / 1.800“). Unter den Midnight-Regeln können Leben/Mana
-- im Kampf „geheime Werte“ sein: Balken laufen trotzdem, Texte werden dann
-- vereinfacht angezeigt statt mit ihnen zu rechnen.

local _, ns = ...
local mod = ns.NewModule("UnitFrames")
ns.UnitFrames = mod

local WHITE = "Interface\\Buttons\\WHITE8x8"
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local FONT = STANDARD_TEXT_FONT
local db
local frames = {}

-- Aussehen (in den Optionen einstellbar)
local function look() return db.look end
local function dim(r, g, b, extra)
    local k = math.max(0.2, math.min(1, (look().colorPct or 55) / 100 + (extra or 0)))
    return r * k, g * k, b * k
end

local function isSecret(v) return ns.isSecret(v) end

---------------------------------------------------------------------------
-- Zahlen und Farben
---------------------------------------------------------------------------
-- 2.783 · 45.210 · 1,2 M  (Tausenderpunkt, ab einer Million „M“)
local function fmt(v)
    if v == nil then return nil end
    if isSecret(v) then
        -- Geheime Werte darf nur Blizzards eigener Formatierer anfassen
        if BreakUpLargeNumbers then
            local ok, s = pcall(BreakUpLargeNumbers, v)
            if ok and s then return s end
        end
        return nil
    end
    local ok, s = pcall(function()
        if v >= 1000000 then
            return (("%.1f M"):format(v / 1000000):gsub("%.", ","))
        end
        local str = tostring(math.floor(v + 0.5))
        local out = str:reverse():gsub("(%d%d%d)", "%1."):reverse()
        return (out:gsub("^%.", ""))
    end)
    return ok and s or nil
end
ns.FormatNumber = fmt

-- Wert als „aktuell / Höchstwert“ aus drei Textfeldern. So klappt es auch mit
-- geheimen Werten: die darf das Spiel anzeigen, nur nicht zusammenrechnen.
local function setValue(v, cur, max, hideMax)
    local a, b = fmt(cur), fmt(max)
    if not pcall(v.cur.SetText, v.cur, a or cur) then v.cur:SetText("") end
    if hideMax or max == nil then
        v.sep:Hide(); v.max:Hide()
        return
    end
    if not pcall(v.max.SetText, v.max, b or max) then v.max:SetText("") end
    v.sep:Show(); v.max:Show()
end

local function setBar(bar, cur, max)
    pcall(bar.SetMinMaxValues, bar, 0, max or 1)
    pcall(bar.SetValue, bar, cur or 0)
end

-- Klasse sicher holen: im Schlachtfeld ist sie bei Gegnern oft „geheim“ (Ben 14.12.)
local function unitClass(u)
    local ok, _, class = pcall(UnitClass, u)
    if ok then return class end
end
local function inPvP()
    local _, t = IsInInstance()
    return t == "pvp" or t == "arena"
end

local function rawHealthColor(u)
    if UnitIsTapDenied and UnitIsTapDenied(u) and not UnitPlayerControlled(u) then return 0.5, 0.5, 0.5 end
    if UnitIsPlayer(u) then
        local class = unitClass(u)
        local c = class and not isSecret(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if c then return c.r, c.g, c.b end
    end
    if u == "player" or u == "pet" then return 0.25, 0.72, 0.30 end
    local r = UnitReaction(u, "player")
    if r and not isSecret(r) then
        if r <= 3 then return 0.85, 0.25, 0.20 end
        if r == 4 then return 0.90, 0.78, 0.25 end
    elseif UnitCanAttack then                                -- Reaktion geheim: angreifbar = rot
        local ok, can = pcall(UnitCanAttack, "player", u)
        if ok and can == true then return 0.85, 0.25, 0.20 end
    end
    return 0.25, 0.72, 0.30
end

local function healthColor(u) return dim(rawHealthColor(u)) end

-- Lebensbalken färben; ist die Klasse geheim, rechnet das Spiel die Farbe selbst aus
local function paintHealth(f, u)
    if UnitIsPlayer(u) then
        local class = unitClass(u)
        if class and isSecret(class) and C_ClassColor and C_ClassColor.GetClassColor then
            local ok, col = pcall(C_ClassColor.GetClassColor, class)
            if ok and col and pcall(function() f.health:SetStatusBarColor(col:GetRGB()) end) then return end
        end
    end
    f.health:SetStatusBarColor(healthColor(u))
end

-- Bild: im Schlachtfeld/Arena bei Spielern das Klassensymbol (Porträts zeigen dort oft
-- nur einen Totenkopf), sonst das normale Porträt
local function paintPortrait(f, u)
    local p = f.portrait
    if not p then return end
    if UnitIsPlayer(u) and inPvP() then
        local class = unitClass(u)
        if class and not isSecret(class) and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class] then
            local c = CLASS_ICON_TCOORDS[class]
            p:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
            p:SetTexCoord(c[1], c[2], c[3], c[4])
            f.mhClassIcon = true
            return
        end
        if class and GetClassAtlas then
            local ok, atlas = pcall(GetClassAtlas, class)
            if ok and atlas and pcall(p.SetAtlas, p, atlas) then f.mhClassIcon = true return end
        end
    end
    if f.mhClassIcon then p:SetTexCoord(0.15, 0.85, 0.15, 0.85); f.mhClassIcon = nil end
    SetPortraitTexture(p, u)
end

local function powerColor(ptype, token)
    local c = PowerBarColor and (PowerBarColor[token] or PowerBarColor[ptype])
    if c then return dim(c.r, c.g, c.b, 0.15) end
    return dim(0.2, 0.4, 0.9, 0.15)
end

---------------------------------------------------------------------------
-- Bausteine
---------------------------------------------------------------------------
local allBars, allTexts = {}, {}

local function makeBar(parent, h)
    local b = CreateFrame("StatusBar", nil, parent)
    b:SetStatusBarTexture(WHITE)
    b:SetHeight(h)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.7)
    b.bgTex = bg
    allBars[#allBars + 1] = b
    return b
end

local function applyFont(t)
    local l = look()
    local size = t.baseSize + ((l.fontSize or 13) - 13)
    t:SetFont(FONT, math.max(8, size), l.outline and "OUTLINE" or "")
end

local function makeText(parent, size, justify)
    local t = parent:CreateFontString(nil, "OVERLAY")
    t.baseSize = size
    applyFont(t)
    t:SetShadowOffset(1, -1)
    t:SetShadowColor(0, 0, 0, 1)
    t:SetJustifyH(justify or "LEFT")
    t:SetWordWrap(false)
    allTexts[#allTexts + 1] = t
    return t
end

-- „aktuell / Höchstwert“ rechtsbündig in einem Balken
local function makeValue(bar, size)
    local v = {}
    v.max = makeText(bar, size, "RIGHT")
    v.max:SetPoint("RIGHT", -4, 0)
    v.sep = makeText(bar, size, "RIGHT")
    v.sep:SetPoint("RIGHT", v.max, "LEFT", -2, 0)
    v.sep:SetText("/")
    v.cur = makeText(bar, size, "RIGHT")
    v.cur:SetPoint("RIGHT", v.sep, "LEFT", -2, 0)
    return v
end

local function circleTex(parent, layer, inset)
    local t = parent:CreateTexture(nil, layer)
    t:SetPoint("TOPLEFT", inset, -inset)
    t:SetPoint("BOTTOMRIGHT", -inset, inset)
    local m = parent:CreateMaskTexture()
    m:SetTexture(CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(t)
    t:AddMaskTexture(m)
    return t
end

-- Stufe als runde Plakette (Blizzard-Art): Goldring, dunkle Mitte, Zahl in Schwierigkeitsfarbe
local function makeLevelBadge(f)
    local lv = CreateFrame("Frame", nil, f)
    lv:SetSize(32, 32)
    lv:SetPoint("CENTER", f, "TOPLEFT", 4, -4)
    lv:SetFrameLevel(f:GetFrameLevel() + 8)
    lv.ring = circleTex(lv, "BACKGROUND", 0)
    lv.ring:SetColorTexture(0.80, 0.62, 0.25, 1)
    lv.fill = circleTex(lv, "BORDER", 2)
    lv.fill:SetColorTexture(0.06, 0.05, 0.05, 1)
    lv.text = lv:CreateFontString(nil, "OVERLAY")
    lv.text:SetFont(FONT, 15, "OUTLINE")
    lv.text:SetPoint("CENTER", 0, 0)
    f.levelBadge = lv
end

-- Elite-/Rare-Drache um das Porträt (Blizzard-Grafiken, mehrere Namen je nach Spielversion)
local DRAGON = {
    elite = { "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged", "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold", "nameplates-icon-elite-gold" },
    rare  = { "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Silver", "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Silver", "nameplates-icon-elite-silver" },
}
local function hasAtlas(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

local function updateDragon(f)
    local d = f.dragon
    if not d then return end
    local cls = UnitClassification and UnitClassification(f.unit)
    local kind = (cls == "rare" or cls == "rareelite") and "rare"
        or ((cls == "elite" or cls == "worldboss") and "elite") or nil
    if not kind then d:Hide() return end
    for i, name in ipairs(DRAGON[kind]) do
        if hasAtlas(name) then
            d:SetAtlas(name, true)
            local w, h = d:GetSize()
            local target = f.portrait and (f.portrait:GetHeight() * 1.9) or 34
            if i == #DRAGON[kind] then target = 26 end -- kleines Symbol
            local k = target / math.max(w, h, 1)
            d:SetSize(w * k, h * k)
            d:ClearAllPoints()
            if f.portrait and i < #DRAGON[kind] then
                d:SetPoint("CENTER", f.portrait, "CENTER", 10, 2)
            else
                d:SetPoint("LEFT", f.levelBadge or f, "RIGHT", -6, 0)
            end
            d:Show()
            return
        end
    end
    d:Hide()
end

local function updateLevel(f)
    local lv, u = f.levelBadge, f.unit
    if not lv then return end
    local level = UnitLevel(u)
    local cls = UnitClassification and UnitClassification(u)
    if isSecret(level) then
        pcall(lv.text.SetText, lv.text, level)
        return
    end
    if not level or level < 0 then
        lv.text:SetText("??")
        lv.text:SetTextColor(1, 0.2, 0.15)
    else
        local plus = (cls == "elite" or cls == "rareelite" or cls == "worldboss") and "+" or ""
        lv.text:SetText(level .. plus)
        local c = GetQuestDifficultyColor and GetQuestDifficultyColor(level)
        if c then lv.text:SetTextColor(c.r, c.g, c.b) else lv.text:SetTextColor(1, 0.82, 0) end
    end
    -- Rare: Silberring statt Gold
    if cls == "rare" or cls == "rareelite" then
        lv.ring:SetColorTexture(0.78, 0.80, 0.85, 1)
    else
        lv.ring:SetColorTexture(0.80, 0.62, 0.25, 1)
    end
end

---------------------------------------------------------------------------
-- PvP-Wappen: Schild der Fraktion oben in der Porträt-Ecke (Spieler links,
-- Ziel und Fokus rechts), über einem Elite-/Rare-Drachen.
---------------------------------------------------------------------------
local PVP_ATLAS = {
    Alliance = "UI-HUD-UnitFrame-Player-PVP-AllianceIcon",
    Horde    = "UI-HUD-UnitFrame-Player-PVP-HordeIcon",
    FFA      = "UI-HUD-UnitFrame-Player-PVP-FFAIcon",
}
local PVP_TEX = {
    Alliance = "Interface\\TargetingFrame\\UI-PVP-Alliance",
    Horde    = "Interface\\TargetingFrame\\UI-PVP-Horde",
    FFA      = "Interface\\TargetingFrame\\UI-PVP-FFA",
}

-- Ben 25.11. 10:29: Wappen aus seiner Vorlage (freigestellt, Edelstein statt
-- Zahl) oben in der Porträt-Ecke – Spieler links, Ziel rechts, Fokus rechts
-- oben am Rahmen. Stufe bleibt links in ihrer Plakette.
local CREST = {
    Alliance = { tex = "Interface\\AddOns\\Mondhain\\media\\schild_allianz", w = 178 },
    Horde    = { tex = "Interface\\AddOns\\Mondhain\\media\\schild_horde", w = 186 },
}
local function makePvP(f, corner, size)
    local b = CreateFrame("Frame", nil, f)
    b:SetSize(size, size)
    local anchor = f.portrait or f
    if corner == "left" then
        b:SetPoint("CENTER", anchor, "TOPLEFT", 3, -4)
    else
        b:SetPoint("CENTER", anchor, "TOPRIGHT", -3, -4)
    end
    b:SetFrameLevel(f:GetFrameLevel() + 10)   -- über dem Elite-Drachen
    b.icon = b:CreateTexture(nil, "OVERLAY")
    b.icon:SetPoint("CENTER", 0, 0)
    b.size = size
    b:Hide()
    f.pvp = b
end

-- Abfrage, die nie einen Fehler wirft und geheime Werte als „unbekannt“ behandelt
local function ask(fn, u)
    if not fn then return nil end
    local ok, v = pcall(fn, u)
    if not ok or isSecret(v) then return nil end
    return v
end

local function updatePvP(f)
    local b = f.pvp
    if not b then return end
    local u = f.unit
    local kind
    if db.pvpIcon ~= false and UnitExists(u) then
        if ask(UnitIsPVPFreeForAll, u) then
            kind = "FFA"
        elseif ask(UnitIsPVP, u) then
            local fac = ask(UnitFactionGroup, u)
            if fac == "Alliance" or fac == "Horde" then kind = fac else kind = "FFA" end
        end
    end
    if not kind then b:Hide() return end
    if b.kind ~= kind then
        b.kind = kind
        local cr = CREST[kind]
        if cr then
            -- Schild im 256er-Bild: mittig, 248 hoch, cr.w breit
            local u0 = (256 - cr.w) / 2 / 256
            b.icon:SetTexture(cr.tex)
            b.icon:SetTexCoord(u0, 1 - u0, 4 / 256, 252 / 256)
            b.icon:SetSize(b.size * cr.w / 248, b.size)
        elseif hasAtlas(PVP_ATLAS[kind]) then
            b.icon:SetTexCoord(0, 1, 0, 1)
            b.icon:SetAtlas(PVP_ATLAS[kind], true)
            local w, h = b.icon:GetSize()
            local k = b.size / math.max(w, h, 1)
            b.icon:SetSize(w * k, h * k)
        else
            b.icon:SetTexture(PVP_TEX[kind])
            b.icon:SetTexCoord(0.03, 0.62, 0.02, 0.64)
            b.icon:SetSize(b.size, b.size)
        end
    end
    b:Show()
end

---------------------------------------------------------------------------
-- Auren über dem Ziel: Größe, Anzahl und Filter in den Optionen
-- (Einheiten → Auren am Ziel). Reihen wachsen nach oben, so breit wie der Rahmen.
---------------------------------------------------------------------------
local function auraCfg()
    local c = db.targetAuras or {}
    db.targetAuras = c
    return c
end

-- Ben 07.12.: Stärkungen sitzen direkt am Rahmen, die Schwächungs-Reihen
-- (TargetDebuffs) hängen oben an dieser Leiste. Ohne Stärkungen fällt sie auf
-- 1 Pixel zusammen, damit nichts in der Luft schwebt. Im Kampf ist die Leiste
-- über die Anker evtl. geschützt – dann erst nach dem Kampf anpassen.
local function setAuraBox(a, per, size, n)
    if InCombatLockdown() and a.IsProtected and a:IsProtected() then
        a.mhPending = true
        return
    end
    a.mhPending = nil
    local rows = math.ceil(n / per)
    if rows < 1 then rows = ns.TargetDebuffs and 0 or 1 end
    a:SetSize(per * (size + 3), math.max(1, rows * (size + 3)))
end

local function makeAuras(f)
    local a = CreateFrame("Frame", nil, f)
    a:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 22, 6)
    a:SetSize(f:GetWidth() - 22, 22)
    a.icons = {}
    f.auras = a
end

local function auraIcon(a, i)
    if a.icons[i] then return a.icons[i] end
    local b = CreateFrame("Frame", nil, a)
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 1, -1)
    b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints(b.icon)
    b.cd:SetDrawEdge(false)
    b.cd:SetHideCountdownNumbers(true)
    -- abgelaufener Teil dunkel (war andersherum: dunkel = Restzeit)
    b.cd:SetReverse(true)
    if b.cd.SetDrawBling then b.cd:SetDrawBling(false) end
    if b.cd.SetSwipeColor then b.cd:SetSwipeColor(0, 0, 0, 0.65) end
    b.cd.noCooldownCount = true
    b.count = b:CreateFontString(nil, "OVERLAY")
    b.count:SetPoint("BOTTOMRIGHT", 1, -1)
    b:EnableMouse(true)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if self.auraID and GameTooltip.SetUnitAuraByAuraInstanceID then
            pcall(GameTooltip.SetUnitAuraByAuraInstanceID, GameTooltip, self.unit, self.auraID, self.filter)
        else
            pcall(GameTooltip.SetUnitAura, GameTooltip, self.unit, self.index, self.filter)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    a.icons[i] = b
    return b
end

local function placeAura(a, b, i, size, per)
    local col, row = (i - 1) % per, math.floor((i - 1) / per)
    b:SetSize(size, size)
    b:ClearAllPoints()
    b:SetPoint("BOTTOMLEFT", a, "BOTTOMLEFT", col * (size + 3), row * (size + 3))
    b.count:SetFont(FONT, math.max(9, math.floor(size * 0.45)), "OUTLINE")
end

-- Stärkung am Gegner bannbar/stehlbar? (nil = nicht lesbar → zeigen)
local function dispellable(data)
    local ok, v = pcall(function()
        if data.isStealable then return true end
        return data.dispelName == "Magic"
    end)
    if ok then return v end
end

---------------------------------------------------------------------------
-- Ben 01.12.: allein (ohne Gruppenfenster) bannbare Schwächung auf dir am
-- Spielerfenster zeigen – farbiger Rand wie im Gruppenfenster. In der Gruppe
-- zeigt das Gruppenfenster es, dann bleibt das Spielerfenster ruhig.
---------------------------------------------------------------------------
local DCOL = { Magic = { 0.20, 0.60, 1.00 }, Curse = { 0.60, 0.00, 1.00 },
    Disease = { 0.60, 0.40, 0.00 }, Poison = { 0.00, 0.60, 0.00 } }
function mod.SoloDispel(f)
    if not f.dispelGlow then
        local g = CreateFrame("Frame", nil, f, "BackdropTemplate")
        g:SetPoint("TOPLEFT", -3, 3)
        g:SetPoint("BOTTOMRIGHT", 3, -3)
        g:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 3 })
        g:SetFrameLevel(f:GetFrameLevel() + 8)
        g:Hide()
        f.dispelGlow = g
    end
    -- Ben 08.12.: der Rand kam nur außerhalb des Kampfes – Forever gibt Addons im
    -- Kampf keine Aurendaten. Gibt es den AuraContainer, übernimmt der Symbole
    -- und Bannrand (wie im Gruppenfenster); der alte Weg bleibt nur als Ersatz.
    local GA = ns.GroupAuras
    if GA and GA.BuildPlayer and not f.acTried then
        local can = ns.DispelCan and ns.DispelCan() or {}
        local ok, on = pcall(GA.BuildPlayer, f, can)
        if not (ok and on) then f.acTried = true end
    end
    if f.acHigh then
        f.dispelGlow:Hide()
        -- in der Gruppe zeigt es das Gruppenfenster
        f.acHigh:SetAlpha((IsInGroup and IsInGroup()) and 0 or 1)
        return
    end
    local found, kind, color
    if not (IsInGroup and IsInGroup()) and ns.FindDispellable then
        found, kind, color = ns.FindDispellable("player")
    end
    if found then
        local r, g, b = 1, 0.5, 0
        if kind and DCOL[kind] then r, g, b = unpack(DCOL[kind])
        elseif color then r, g, b = color:GetRGB() end
        pcall(f.dispelGlow.SetBackdropBorderColor, f.dispelGlow, r, g, b, 1)
        f.dispelGlow:Show()
    else
        f.dispelGlow:Hide()
    end
end

---------------------------------------------------------------------------
-- Ziel-Auren aus Blizzards eigenem Zielfenster: Forever gibt Addons im Kampf
-- keine Aurendaten, Blizzards (verstecktes) Zielfenster bekommt sie aber und
-- aktualisiert seine Symbole weiter. Mondhain hängt diese Symbole in seine
-- Auren-Leiste um und ordnet sie im eigenen Raster (Größe, Anzahl, Filter
-- aus den Optionen). Wie oben rechts bei den eigenen Stärkungen.
---------------------------------------------------------------------------
local function useBlizzAuras()
    if frames.target and frames.target.acTarget then return false end   -- AuraContainer übernimmt
    local c = db and db.targetAuras
    return c and c.blizzard ~= false and _G.TargetFrame ~= nil
end

local regOrder, regN = setmetatable({}, { __mode = "k" }), 0

local function blizzAuraList()
    local list, seen = {}, {}
    local tf = _G.TargetFrame
    if not tf then return list end
    local function add(fr, debuff)
        if type(fr) ~= "table" or not fr.GetObjectType or seen[fr] then return end
        if fr.IsForbidden and fr:IsForbidden() then return end
        seen[fr] = true
        if not regOrder[fr] then regN = regN + 1; regOrder[fr] = regN end
        list[#list + 1] = { f = fr, debuff = debuff }
    end
    for _, pre in ipairs({ { "TargetFrameDebuff", true }, { "TargetFrameBuff", false } }) do
        for i = 1, 40 do
            local b = _G[pre[1] .. i]
            if b then add(b, pre[2]) elseif i > 3 then break end
        end
    end
    local pools = tf.auraPools
    if pools and pools.EnumerateActive then
        pcall(function()
            for fr in pools:EnumerateActive() do
                -- Schwächungen haben einen (nach Art gefärbten) Rand, Stärkungen „Stealable“
                local deb = fr.mhDebuff
                if deb == nil then
                    deb = (fr.Border ~= nil and fr.Stealable == nil) or false
                    fr.mhDebuff = deb
                end
                add(fr, deb)
            end
        end)
    end
    return list
end

local function clean(v) if v == nil or isSecret(v) then return nil end return v end

-- außerhalb des Kampfs lesbar: von mir? bannbar?
local function blizzAuraData(fr)
    local id = clean(fr.auraInstanceID)
    if not id or not (C_UnitAuras and C_UnitAuras.GetAuraDataByAuraInstanceID) then return nil end
    local ok, d = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, "target", id)
    if ok and type(d) == "table" then return d end
end

local function skinBlizzAura(fr)
    if fr.mhSkinned then return end
    fr.mhSkinned = true
    local name = fr.GetName and fr:GetName()
    local icon = fr.Icon or fr.icon or (name and _G[name .. "Icon"])
    if icon and icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    fr.mhIcon = icon
    local border = fr.Border or (name and _G[name .. "Border"])
    if border and border.ClearAllPoints then
        border:ClearAllPoints()
        border:SetPoint("TOPLEFT", fr, "TOPLEFT", -1, 1)
        border:SetPoint("BOTTOMRIGHT", fr, "BOTTOMRIGHT", 1, -1)
    end
    if not border then
        local e = fr:CreateTexture(nil, "BACKGROUND", nil, -7)
        e:SetPoint("TOPLEFT", -1, 1)
        e:SetPoint("BOTTOMRIGHT", 1, -1)
        e:SetColorTexture(unpack(ns.colors.border))
    end
    if icon and icon.ClearAllPoints then
        icon:ClearAllPoints()
        icon:SetAllPoints(fr)
    end
    local cd = fr.Cooldown or fr.cooldown or (name and _G[name .. "Cooldown"])
    if cd and cd.ClearAllPoints then
        cd:ClearAllPoints()
        cd:SetAllPoints(fr)
        if cd.SetReverse then cd:SetReverse(true) end
        if cd.SetDrawEdge then cd:SetDrawEdge(false) end
        if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, 0.65) end
    end
    fr.mhCount = fr.Count or fr.count or (name and _G[name .. "Count"])
end

local blizzLaying = false
local blizzStats = {}
local blizzMissing = false                 -- Blizzard liefert keine Symbole → eigener Weg
local ownAuras                             -- eigener Weg (weiter unten)
local function layoutInner(f)
    local a = f.auras
    local c = auraCfg()
    local size = c.size or 22
    local maxN = c.max or 16
    local per = math.max(3, math.floor((f:GetWidth() - 22 + 3) / (size + 3)))
    local list = blizzAuraList()
    -- Ben 25.11. 10:37: Auren waren weg – findet Blizzards Zielfenster keine
    -- Symbole, zeichnet Mondhain sie selbst (geht außerhalb des Kampfs immer)
    local anyShown = 0
    for _, it in ipairs(list) do if it.f:IsShown() then anyShown = anyShown + 1 end end
    if anyShown == 0 then
        blizzMissing = true
        blizzStats = { found = #list, shown = 0, placed = 0, own = true }
        if ownAuras then ownAuras(f) end
        return
    end
    if blizzMissing then
        blizzMissing = false
        for i = 1, #a.icons do a.icons[i]:Hide() end
    end
    local items = {}
    local st = { found = #list, shown = 0, placed = 0 }
    local enemy = false
    pcall(function() enemy = UnitCanAttack("player", "target") and true or false end)
    for _, it in ipairs(list) do
        local fr = it.f
        if fr:IsShown() then
            st.shown = st.shown + 1
            local want = (it.debuff and c.debuffs ~= false and not ns.TargetDebuffs) or (not it.debuff and c.buffs ~= false)
            if want and (c.onlyMine and it.debuff or (c.enemyDispel and enemy and not it.debuff)) then
                local d = blizzAuraData(fr)          -- nur prüfbar, wenn lesbar
                if d then
                    local ok, keep = pcall(function()
                        if it.debuff then return d.isFromPlayerOrPlayerPet or d.sourceUnit == "player" or d.sourceUnit == "pet" end
                        return d.isStealable or d.dispelName == "Magic"
                    end)
                    if ok and keep == false then want = false end
                    if ok and keep == nil then want = false end
                end
            end
            local key = clean(fr.auraInstanceID)
            if type(key) ~= "number" then key = (fr.GetID and fr:GetID() or 0) * 1000 + regOrder[fr] end
            items[#items + 1] = { fr = fr, debuff = it.debuff, want = want, key = key }
        end
    end
    table.sort(items, function(x, y)
        if x.debuff ~= y.debuff then return x.debuff end
        return x.key < y.key
    end)
    local n = 0
    for _, it in ipairs(items) do
        local fr = it.fr
        if fr:GetParent() ~= a then fr:SetParent(a) end
        fr:SetFrameLevel(a:GetFrameLevel() + 2)
        skinBlizzAura(fr)
        if not fr.mhHooked then
            fr.mhHooked = true
            hooksecurefunc(fr, "SetPoint", function() if not blizzLaying then mod:RequestTargetAuras() end end)
        end
        if it.want and n < maxN then
            n = n + 1
            local col, row = (n - 1) % per, math.floor((n - 1) / per)
            fr:SetSize(size, size)
            fr:ClearAllPoints()
            fr:SetPoint("BOTTOMLEFT", a, "BOTTOMLEFT", col * (size + 3), row * (size + 3))
            fr:SetAlpha(1)
            if fr.EnableMouse then fr:EnableMouse(true) end
            if fr.mhCount and fr.mhCount.SetFont then
                fr.mhCount:SetFont(FONT, math.max(9, math.floor(size * 0.45)), "OUTLINE")
                fr.mhCount:ClearAllPoints()
                fr.mhCount:SetPoint("BOTTOMRIGHT", fr, "BOTTOMRIGHT", 1, -1)
            end
        else
            fr:SetAlpha(0)
            if fr.EnableMouse then fr:EnableMouse(false) end
        end
    end
    st.placed = n
    blizzStats = st
    setAuraBox(a, per, size, n)
end
-- ein Fehler darf die Anordnung nicht für immer sperren
local function layoutBlizzAuras(f)
    if not (f and f.auras) or blizzLaying then return end
    blizzLaying = true
    local ok, err = pcall(layoutInner, f)
    blizzLaying = false
    if not ok then blizzStats.err = tostring(err) end
end

local auraDirty = false
local auraDriver = CreateFrame("Frame")
auraDriver:Hide()
auraDriver:SetScript("OnUpdate", ns.Timed("UnitFrames OnUpdate Z.694", function(self)
    self:Hide()
    auraDirty = false
    local f = frames.target
    if f and useBlizzAuras() then pcall(layoutBlizzAuras, f) end
end))
function mod:RequestTargetAuras()
    if auraDirty then return end
    auraDirty = true
    auraDriver:Show()
end

function mod:TargetAuraStats()
    return blizzStats
end

ownAuras = function(f)
    local a, u = f.auras, f.unit
    if not a or not C_UnitAuras or not C_UnitAuras.GetAuraDataByIndex then return end
    local c = auraCfg()
    local size = c.size or 22
    local maxN = c.max or 16
    local per = math.max(3, math.floor((f:GetWidth() - 22 + 3) / (size + 3)))
    local enemy = false
    pcall(function() enemy = UnitCanAttack("player", u) and true or false end)
    local passes = {}
    if c.debuffs ~= false and not (ns.TargetDebuffs and u == "target") then passes[#passes + 1] = c.onlyMine and "HARMFUL|PLAYER" or "HARMFUL" end
    if c.buffs ~= false then passes[#passes + 1] = "HELPFUL" end
    local n = 0
    for _, filter in ipairs(passes) do
        -- 30.11.: über Plätze lesen (geht auch im Kampf), jede Aura einzeln geschützt
        ns.ForEachAura(u, filter, function(data, idx)
            if n >= maxN then return true end
            local show = true
            if filter == "HELPFUL" and enemy and c.enemyDispel then
                local okD, dv = pcall(dispellable, data)
                show = not okD or dv ~= false
            end
            if not show then return end
            n = n + 1
            local b = auraIcon(a, n)
            placeAura(a, b, n, size, per)
            b.unit, b.index, b.filter = u, idx, filter
            local okI, iid = pcall(function() return (not isSecret(data.auraInstanceID)) and data.auraInstanceID or nil end)
            b.auraID = okI and iid or nil
            pcall(b.icon.SetTexture, b.icon, data.icon)
            if filter ~= "HELPFUL" then
                b.edge:SetColorTexture(0.75, 0.15, 0.10, 1)
            else
                b.edge:SetColorTexture(unpack(ns.colors.border))
            end
            if not pcall(function()
                if data.duration and data.duration > 0 then
                    local start = data.expirationTime - data.duration
                    if b.cd.mhS ~= start or b.cd.mhD ~= data.duration then
                        b.cd.mhS, b.cd.mhD = start, data.duration
                        b.cd:SetCooldown(start, data.duration)
                    end
                else
                    b.cd.mhS, b.cd.mhD = nil, nil
                    b.cd:Clear()
                end
            end) then
                -- geheime Werte: Blizzards Dauer-Objekt kann die Uhr trotzdem stellen
                b.cd.mhS, b.cd.mhD = nil, nil
                local ok2 = pcall(function()
                    local obj = C_UnitAuras.GetAuraDuration(u, data.auraInstanceID)
                    b.cd:SetCooldownFromDurationObject(obj)
                end)
                if not ok2 then b.cd:Clear() end
            end
            if not pcall(function()
                b.count:SetText((data.applications and data.applications > 1) and data.applications or "")
            end) then
                -- geheime Stapelzahl: Blizzard liefert einen fertigen Anzeigetext
                local okC = pcall(function()
                    b.count:SetText(C_UnitAuras.GetAuraApplicationDisplayCount(u, data.auraInstanceID, 2, 99))
                end)
                if not okC then b.count:SetText("") end
            end
            b:Show()
        end)
    end
    for i = n + 1, #a.icons do a.icons[i]:Hide() end
    setAuraBox(a, per, size, n)
    if u == "target" then blizzStats.ownShown = n end
end

-- Ben 14.12.: Ziel-Auren über Forevers AuraContainer (läuft im Kampf und im
-- Schlachtfeld weiter). Einmal außerhalb des Kampfes gebaut; aus mit
-- db.targetAuras.container = false (dann die alten Wege).
local function targetContainer(f)
    if f.acTarget or f.acTargetTried then return f.acTarget end
    if InCombatLockdown() then return nil end
    f.acTargetTried = true
    local GA = ns.GroupAuras
    local c = auraCfg()
    if c.container == false or not (GA and GA.BuildTarget) then return nil end
    local size = c.size or 22
    local per = math.max(3, math.floor((f:GetWidth() - 22 + 3) / (size + 3)))
    local ok, list = pcall(GA.BuildTarget, f.auras, size, per, c.max or 16, c.buffs ~= false,
        c.debuffs ~= false and not ns.TargetDebuffs, c.onlyMine)
    if ok and list then
        f.acTarget = list
        for i = 1, #f.auras.icons do f.auras.icons[i]:Hide() end
        setAuraBox(f.auras, per, size, per)                   -- eine Reihe Platz
    end
    return f.acTarget
end

local function updateAuras(f)
    local a, u = f.auras, f.unit
    if a and u == "target" and targetContainer(f) then
        -- Ben 14.12. (Ruckeln): der Container aktualisiert sich selbst – neu setzen
        -- nur beim Zielwechsel, nicht bei jeder Auren-Änderung
        local has = UnitExists(u) and true or false
        if f.acDirty or f.acHas ~= has then
            f.acDirty, f.acHas = false, has
            ns.GroupAuras.SetTargetUnit(f.acTarget, has and u or nil)
        end
        if blizzStats then blizzStats.container = true end
        return
    end
    if a and u == "target" and useBlizzAuras() then
        if blizzMissing then pcall(ownAuras, f) end
        mod:RequestTargetAuras()
        return
    end
    pcall(ownAuras, f)
end

function mod:RefreshAuras()
    for _, f in pairs(frames) do
        if f.auras and f:IsVisible() then updateAuras(f) end
    end
    if useBlizzAuras() then mod:RequestTargetAuras() end
end

---------------------------------------------------------------------------
-- Kombopunkte (Katze) über dem Spielerfenster
---------------------------------------------------------------------------
local function makeCombo(f)
    local c = CreateFrame("Frame", nil, f)
    c:SetSize(5 * 18 + 4 * 4, 8)
    c:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -4, 4)
    c.pips = {}
    for i = 1, 5 do
        local p = c:CreateTexture(nil, "ARTWORK")
        p:SetSize(18, 8)
        p:SetPoint("LEFT", (i - 1) * 22, 0)
        p:SetTexture(WHITE)
        c.pips[i] = p
    end
    f.combo = c
end

local function updateCombo(f)
    local c = f.combo
    if not c then return end
    local cp = 0
    if GetComboPoints then
        local ok, v = pcall(GetComboPoints, "player", "target")
        if ok and v and not isSecret(v) then cp = v end
    end
    if cp == 0 and Enum and Enum.PowerType and Enum.PowerType.ComboPoints then
        local ok, v = pcall(UnitPower, "player", Enum.PowerType.ComboPoints)
        if ok and v and not isSecret(v) then cp = v end
    end
    local energy = (select(1, UnitPowerType("player")) == 3)
    c:SetShown(energy or cp > 0)
    for i, p in ipairs(c.pips) do
        if i <= cp then
            p:SetVertexColor(0.95, 0.78, 0.25, 1)
        else
            p:SetVertexColor(0.15, 0.12, 0.08, 0.8)
        end
    end
end

---------------------------------------------------------------------------
-- Ein Einheitenfenster
---------------------------------------------------------------------------
local function updateHealth(f)
    local u = f.unit
    setBar(f.health, UnitHealth(u), UnitHealthMax(u))
    ns.UpdateHealPrediction(f.health, u)
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost(u) then
        f.hp.cur:SetText("tot"); f.hp.sep:Hide(); f.hp.max:Hide()
    else
        setValue(f.hp, UnitHealth(u), UnitHealthMax(u), f.small)
    end
end

local function updatePower(f)
    if not f.power then return end
    local u = f.unit
    local ptype, token = UnitPowerType(u)
    f.power:SetStatusBarColor(powerColor(ptype, token))
    setBar(f.power, UnitPower(u), UnitPowerMax(u))
    if f.pw then
        -- Ziele ohne Ressource: keine „0“ anzeigen
        local okE, empty = pcall(function() return (UnitPowerMax(u) or 0) == 0 end)
        if okE and empty then
            f.pw.cur:SetText(""); f.pw.sep:Hide(); f.pw.max:Hide()
        else
            setValue(f.pw, UnitPower(u), UnitPowerMax(u))
        end
    end
    -- Druiden-Mana: dünner Balken, solange eine andere Ressource angezeigt wird
    if f.mana then
        local okM, hasMana = pcall(function() return (UnitPowerMax(u, 0) or 0) > 0 end)
        local showMana = ptype ~= 0 and (not okM or hasMana)
        f.mana:SetShown(showMana and true or false)
        if showMana then
            setBar(f.mana, UnitPower(u, 0), UnitPowerMax(u, 0))
            if f.mv then setValue(f.mv, UnitPower(u, 0), UnitPowerMax(u, 0)) end
        end
    end
end

local function updateAll(f)
    local u = f.unit
    if not UnitExists(u) then return end
    pcall(f.name.SetText, f.name, UnitName(u))
    -- Ben 14.12.: jeder Schritt einzeln abgesichert – bricht einer ab (z. B. an
    -- gesperrten Werten im Schlachtfeld), laufen Auren & Co. trotzdem weiter
    pcall(paintHealth, f, u)
    pcall(updateHealth, f)
    pcall(updatePower, f)
    if f.portrait then pcall(paintPortrait, f, u) end
    pcall(updateLevel, f)
    pcall(updateDragon, f)
    pcall(updatePvP, f)
    if f.auras then pcall(updateAuras, f) end
    if f.combo then pcall(updateCombo, f) end
end

local UNIT_EVENTS = {
    UNIT_HEALTH = updateHealth, UNIT_MAXHEALTH = updateHealth,
    UNIT_HEAL_PREDICTION = updateHealth, UNIT_ABSORB_AMOUNT_CHANGED = updateHealth,
    UNIT_HEAL_ABSORB_AMOUNT_CHANGED = updateHealth,
    UNIT_POWER_FREQUENT = updatePower, UNIT_MAXPOWER = updatePower, UNIT_DISPLAYPOWER = updatePower,
    UNIT_NAME_UPDATE = updateAll, UNIT_PORTRAIT_UPDATE = updateAll, UNIT_LEVEL = updateAll,
    UNIT_FACTION = updateAll, UNIT_CLASSIFICATION_CHANGED = updateAll,
    UNIT_AURA = function(f)
        if f.auras then updateAuras(f) end
        if f.unit == "player" then pcall(mod.SoloDispel, f) end
    end,
}

-- Ben 26.11. 21:04: Rechtsklick aufs Porträt → kleines Spieler-Menü mit Flüstern
local pmenu
local function playerMenu(owner, unit)
    if not UnitIsPlayer(unit) then return end
    local name = GetUnitName(unit, true)
    if not name then return end
    if not pmenu then
        pmenu = CreateFrame("Frame", "MondhainPlayerMenu", UIParent, "BackdropTemplate")
        pmenu:SetFrameStrata("FULLSCREEN_DIALOG")
        pmenu:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        pmenu:SetBackdropColor(0.05, 0.045, 0.04, 0.97)
        pmenu:SetBackdropBorderColor(ns.Accent(0.8))
        pmenu:EnableMouse(true)
        pmenu.title = pmenu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        pmenu.title:SetPoint("TOPLEFT", 8, -6)
        pmenu.items = {}
        pmenu:SetScript("OnUpdate", ns.Timed("UnitFrames OnUpdate Z.960", function(self)
            if not self:IsMouseOver(20, -20, -20, 20) and IsMouseButtonDown() then self:Hide() end
        end))
    end
    local function tell(n)
        if ChatFrameUtil and ChatFrameUtil.SendTell then ChatFrameUtil.SendTell(n)
        elseif ChatFrame_SendTell then ChatFrame_SendTell(n) end
    end
    local entries = {
        { "Flüstern", function() tell(name) end },
        { "In Gruppe einladen", function()
            if C_PartyInfo and C_PartyInfo.InviteUnit then C_PartyInfo.InviteUnit(name) elseif InviteUnit then InviteUnit(name) end
        end, not UnitInParty(unit) },
        { "Betrachten", function() if InspectUnit then InspectUnit(unit) end end, CheckInteractDistance and CheckInteractDistance(unit, 1) },
        { "Handeln", function() if InitiateTrade then InitiateTrade(unit) end end, CheckInteractDistance and CheckInteractDistance(unit, 2) },
        { "Folgen", function() if FollowUnit then FollowUnit(unit) end end },
    }
    pmenu.title:SetText(name)
    local y, n = -24, 0
    for _, it in ipairs(pmenu.items) do it:Hide() end
    for _, e in ipairs(entries) do
        if e[3] ~= false then
            n = n + 1
            local b = pmenu.items[n]
            if not b then
                b = CreateFrame("Button", nil, pmenu)
                b:SetSize(150, 18)
                b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                b.t:SetPoint("LEFT", 8, 0)
                b:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight", "ADD")
                pmenu.items[n] = b
            end
            b:SetPoint("TOPLEFT", 2, y)
            b.t:SetText(e[1])
            b:SetScript("OnClick", function() pmenu:Hide(); e[2]() end)
            b:Show()
            y = y - 18
        end
    end
    pmenu:SetSize(156, -y + 6)
    pmenu:ClearAllPoints()
    local x, cy = GetCursorPosition()
    local sc = UIParent:GetEffectiveScale()
    pmenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / sc + 4, cy / sc - 4)
    pmenu:Show()
end

-- opts: w, h, healthH, powerH, portrait ("left"/"right"), druidMana, level, auras, combo, label
---------------------------------------------------------------------------
-- Schnell-Markierung am Zielfenster (Ben 01.12.): Totenkopf, Kreuz, Quadrat, Mond
-- unten links am Zielfenster – Mob anklicken, Symbol klicken. Nochmal = weg.
-- Sichere Knöpfe mit /tm, damit es auch im Kampf geht.
---------------------------------------------------------------------------
local MARKS = { 8, 7, 6, 5 }   -- Totenkopf, Kreuz, Quadrat, Mond
local MARK_NAMES = { [8] = "Totenkopf", [7] = "Kreuz", [6] = "Quadrat", [5] = "Mond" }
function mod.BuildTargetMarkers(f)
    if f.mhMarks then return end
    local row = CreateFrame("Frame", nil, f)
    -- Ben 01.12.: doppelt so groß
    local MS, MG = 40, 4
    row:SetSize(#MARKS * (MS + MG), MS)
    row:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 4, -8)
    row:SetFrameLevel(f:GetFrameLevel() + 6)
    local down = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
    local r, g, b = 1, 0.49, 0.04
    if ns.Accent then r, g, b = ns.Accent() end
    row.btn = {}
    for i, m in ipairs(MARKS) do
        local bt = CreateFrame("Button", nil, row, "SecureActionButtonTemplate, BackdropTemplate")
        bt:SetSize(MS, MS)
        bt:SetPoint("LEFT", (i - 1) * (MS + MG), 0)
        -- Ben 05.12.: beides registrieren + Attribut setzen (sonst nach dem Patch tot)
        bt:RegisterForClicks(down and "AnyDown" or "AnyUp")   -- nur eins: nie doppelt auslösen
        bt:SetAttribute("useOnKeyDown", down and true or false)
        -- Ben 05.12.: /tm im Makro markierte nicht mehr → sichere Aktion „raidtarget“
        bt:SetAttribute("type", "raidtarget")
        bt:SetAttribute("unit", "target")
        bt:SetAttribute("marker", m)
        bt:SetAttribute("action", "toggle")
        bt:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2 })
        bt:SetBackdropColor(0.06, 0.05, 0.04, 0.9)
        bt:SetBackdropBorderColor(r * 0.45, g * 0.45, b * 0.45, 1)
        local t = bt:CreateTexture(nil, "ARTWORK")
        t:SetPoint("TOPLEFT", 4, -4); t:SetPoint("BOTTOMRIGHT", -4, 4)
        t:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. m)
        bt:SetHighlightTexture(WHITE)
        bt:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.15)
        bt:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:AddLine(MARK_NAMES[m], 1, 0.82, 0.25)
            GameTooltip:AddLine("Klick: Ziel markieren · nochmal: entfernen", 0.85, 0.85, 0.85)
            GameTooltip:Show()
        end)
        bt:SetScript("OnLeave", GameTooltip_Hide)
        bt.mark = m
        row.btn[i] = bt
    end
    -- gesetztes Symbol leuchtet in der Akzentfarbe
    local function light()
        local cur
        if UnitExists("target") and GetRaidTargetIndex then
            local ok, v = pcall(GetRaidTargetIndex, "target")
            if ok and not ns.isSecret(v) then cur = v end
        end
        for _, bt in ipairs(row.btn) do
            if bt.mark == cur then
                bt:SetBackdropBorderColor(r, g, b, 1)
                bt:SetBackdropColor(r * 0.35, g * 0.35, b * 0.35, 0.95)
            else
                bt:SetBackdropBorderColor(r * 0.45, g * 0.45, b * 0.45, 1)
                bt:SetBackdropColor(0.06, 0.05, 0.04, 0.9)
            end
        end
    end
    ns.RegisterEvent("CVAR_UPDATE", function()
        if InCombatLockdown() then return end
        local d = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false
        for _, bt in ipairs(row.btn) do
            bt:SetAttribute("useOnKeyDown", d)
            bt:RegisterForClicks(d and "AnyDown" or "AnyUp")
        end
    end)
    ns.RegisterEvent("RAID_TARGET_UPDATE", light)
    ns.RegisterEvent("PLAYER_TARGET_CHANGED", light)
    f.mhMarks = row
end

local function createFrame(unit, key, opts)
    local cfg = db[key]
    local f = CreateFrame("Button", "MondhainUnit_" .. key, UIParent, "SecureUnitButtonTemplate,BackdropTemplate")
    f.unit, f.key = unit, key
    f:SetAttribute("unit", unit)
    f:SetAttribute("type1", "target")
    f:SetAttribute("type2", "togglemenu")
    f:RegisterForClicks("AnyUp")
    f:SetSize(opts.w, opts.h)
    f:SetPoint(cfg.point[1], UIParent, cfg.point[3], cfg.point[4], cfg.point[5])
    f:SetFrameStrata("LOW")
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(0.04, 0.05, 0.05, (look().frameAlpha or 85) / 100)
    f:SetBackdropBorderColor(0, 0, 0, 0)
    ns.WoodFrame(f, opts.small and 14 or 20)

    local left, right = 2, -2
    if opts.portrait and cfg.portrait ~= false then
        local p = f:CreateTexture(nil, "ARTWORK")
        p:SetSize(opts.h - 4, opts.h - 4)
        if opts.portrait == "left" then
            p:SetPoint("TOPLEFT", 2, -2)
            left = opts.h
        else
            p:SetPoint("TOPRIGHT", -2, -2)
            right = -opts.h
        end
        p:SetTexCoord(0.15, 0.85, 0.15, 0.85)
        f.portrait = p
        if unit ~= "player" then
            -- Ben 27.11.: die eigene geschützte Klickfläche übers Porträt hat in
            -- Forever den Aufbau des Zielfensters abgebrochen (leerer Rahmen,
            -- Blizzard-Rahmen wieder da). Jetzt ohne zusätzlichen geschützten
            -- Knopf: Rechtsklick aufs Fenster, Maus über dem Porträt → Menü.
            -- IsMouseOver liefert in Forever teils einen geheimen Wahrheitswert
            -- (Fehler 15.12.) → erst prüfen, sonst selbst über die Ecken rechnen
            local function overPortrait()
                local ok, over = pcall(p.IsMouseOver, p)
                if ok and not ns.isSecret(over) then return over and true or false end
                local l, r, t, b = p:GetLeft(), p:GetRight(), p:GetTop(), p:GetBottom()
                if not (l and r and t and b) or ns.isSecret(l) or ns.isSecret(r) or ns.isSecret(t) or ns.isSecret(b) then return false end
                local s = p:GetEffectiveScale()
                local x, y = GetCursorPosition()
                x, y = x / s, y / s
                return x >= l and x <= r and y >= b and y <= t
            end
            f:HookScript("PostClick", function(self, btn)
                if btn ~= "RightButton" then return end
                local ok, over = pcall(overPortrait)
                if ok and over then pcall(playerMenu, self, unit) end
            end)
        end
    end

    f.health = makeBar(f, opts.healthH)
    f.health:SetPoint("TOPLEFT", left, -2)
    f.health:SetPoint("TOPRIGHT", right, -2)
    local nameX = opts.level and 20 or 4
    f.small = opts.small
    f.name = makeText(f.health, opts.small and 11 or 13, "LEFT")
    f.name:SetPoint("LEFT", nameX, 0)
    f.hp = makeValue(f.health, opts.small and 10 or 12)
    f.name:SetPoint("RIGHT", f.hp.cur, "LEFT", -6, 0)

    local below = f.health
    if opts.powerH then
        f.power = makeBar(f, opts.powerH)
        f.power:SetPoint("TOPLEFT", f.health, "BOTTOMLEFT", 0, -1)
        f.power:SetPoint("TOPRIGHT", f.health, "BOTTOMRIGHT", 0, -1)
        if opts.powerH >= 10 then f.pw = makeValue(f.power, 10) end
        below = f.power
    end
    if opts.druidMana then
        f.mana = makeBar(f, 6)
        f.mana:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -1)
        f.mana:SetPoint("TOPRIGHT", below, "BOTTOMRIGHT", 0, -1)
        f.mana:SetStatusBarColor(powerColor(0, "MANA"))
        f.mana:SetHeight(9)
        f.mv = makeValue(f.mana, 9) -- Zahlen hängen am Balken und verschwinden mit ihm
        f.mana:Hide()
    end
    ns.AttachHealPrediction(f.health)
    if opts.level then makeLevelBadge(f) end
    if opts.dragon then
        local holder = CreateFrame("Frame", nil, f)
        holder:SetAllPoints()
        holder:SetFrameLevel(f:GetFrameLevel() + 6)
        f.dragon = holder:CreateTexture(nil, "OVERLAY")
        f.dragon:Hide()
    end
    -- Ben 25.11. 13:40: so groß wie die Stufen-Plakette, damit man das Wappen erkennt
    if opts.pvp then makePvP(f, opts.pvp, opts.small and 26 or (opts.h >= 50 and 40 or 32)) end
    if opts.auras then makeAuras(f) end
    if opts.playerDebuffs then pcall(mod.SoloDispel, f) end
    if opts.combo then makeCombo(f) end
    if opts.combat then
        -- Gekreuzte Schwerter an der Porträt-Ecke, pulsieren im Kampf (Ben 25.11.
        -- 13:40: Blizzards Bild fehlt in Forever → eigenes Bild, mit rotem Schein)
        local holder = CreateFrame("Frame", nil, f)
        holder:SetSize(28, 28)
        holder:SetPoint("CENTER", f.portrait or f, "BOTTOMRIGHT", -4, 4)
        holder:SetFrameLevel(f:GetFrameLevel() + 9)
        local glow = holder:CreateTexture(nil, "ARTWORK")
        glow:SetPoint("CENTER")
        glow:SetSize(46, 46)
        glow:SetTexture("Interface\\AddOns\\Mondhain\\media\\punkt")
        glow:SetBlendMode("ADD")
        glow:SetVertexColor(1, 0.25, 0.15, 0.8)
        local t = holder:CreateTexture(nil, "OVERLAY")
        t:SetAllPoints()
        t:SetTexture("Interface\\AddOns\\Mondhain\\media\\kampf_schwerter")
        local ag = holder:CreateAnimationGroup()
        ag:SetLooping("BOUNCE")
        local a = ag:CreateAnimation("Alpha")
        a:SetFromAlpha(1); a:SetToAlpha(0.35); a:SetDuration(0.7)
        holder.anim = ag
        holder:Hide()
        f.combat = holder
    end

    -- Ereignisse nur für diese Einheit
    if unit ~= "targettarget" then
        local ev = CreateFrame("Frame")
        for e in pairs(UNIT_EVENTS) do ev:RegisterUnitEvent(e, unit) end
        ev:SetScript("OnEvent", ns.Timed("UnitFrames Ereignis " .. unit, function(_, e) if f:IsVisible() or unit == "player" then UNIT_EVENTS[e](f) end end))
    else
        -- Ben 10.12.: „Ziel des Ziels“ bekommt von WoW keine Lebens-Ereignisse – im Kampf
        -- blieb es auf dem alten Wert stehen. Darum regelmäßig selbst nachsehen.
        local t = 0
        f:HookScript("OnUpdate", ns.Timed("UnitFrames OnUpdate Z.1202", function(_, el)
            t = t + el
            if t < 0.2 then return end
            t = 0
            if UnitExists(unit) then
                pcall(updateHealth, f)
                pcall(updatePower, f)
            end
        end))
    end

    if unit ~= "player" then
        if InCombatLockdown() then
            -- im Kampf eingeloggt: leeres Fenster bis Kampfende nicht stehen lassen
            f:SetAlpha(0)
            ns.AfterCombat(function() RegisterUnitWatch(f); f:SetAlpha(1) end)
        else
            RegisterUnitWatch(f)
        end
    end
    f.mhLabel = opts.label
    f:HookScript("OnShow", updateAll)
    -- Tooltip beim Drüberfahren (wie bei Blizzard), am Mondhain-Tooltipanker
    f:HookScript("OnEnter", ns.Timed("UnitFrames Hook OnEnter Z.1225", function(self)
        if not UnitExists(self.unit) then return end
        GameTooltip_SetDefaultAnchor(GameTooltip, self)
        if pcall(GameTooltip.SetUnit, GameTooltip, self.unit) then GameTooltip:Show() end
    end))
    f:HookScript("OnLeave", function() GameTooltip:Hide() end)
    ns.MakeMovable(f, cfg, opts.label, opts.onMoved)
    frames[key] = f
    updateAll(f)
    return f
end

---------------------------------------------------------------------------
-- Blizzards Einheitenfenster wegstecken
---------------------------------------------------------------------------
local hider
local function hideBlizzard()
    if InCombatLockdown() then return end
    hider = hider or CreateFrame("Frame")
    hider:Hide()
    local list = { "PlayerFrame", "TargetFrame", "PetFrame", "TargetFrameToT" }
    if db.focus.enabled then list[#list + 1] = "FocusFrame" end
    for _, n in ipairs(list) do
        local f = _G[n]
        if f and f.SetParent and f:GetParent() ~= hider then
            f:SetParent(hider)
            if not f.mondhainHooked then
                f.mondhainHooked = true
                hooksecurefunc(f, "SetParent", ns.Timed("UnitFrames Hook f, SetParent Z.1253", function(self, parent)
                    if parent ~= hider and not self.mondhainBusy and not InCombatLockdown() then
                        self.mondhainBusy = true
                        self:SetParent(hider)
                        self.mondhainBusy = false
                    end
                end))
            end
        end
    end
end

---------------------------------------------------------------------------
-- Aussehen neu anwenden (aus den Optionen, sofort sichtbar)
---------------------------------------------------------------------------
function mod:ApplyLook()
    if not db then return end
    local l = look()
    for _, t in ipairs(allTexts) do applyFont(t) end
    for _, b in ipairs(allBars) do b.bgTex:SetColorTexture(0, 0, 0, (l.barBgAlpha or 70) / 100) end
    for _, f in pairs(frames) do
        f:SetBackdropColor(0.04, 0.05, 0.05, (l.frameAlpha or 85) / 100)
        if f.mana then f.mana:SetStatusBarColor(powerColor(0, "MANA")) end
        if UnitExists(f.unit) then updateAll(f) end
    end
end

---------------------------------------------------------------------------
-- Spiegeln: das andere Fenster steht auf gleicher Höhe, gespiegelt an der
-- Mitte der Aktionsleisten (gleiche Größe)
---------------------------------------------------------------------------
function mod:Mirror(fromKey, toKey)
    if db.mirror == false or InCombatLockdown() then return end
    local a, b = frames[fromKey], frames[toKey]
    if not (a and b) then return end
    local k = UIParent:GetEffectiveScale()
    local bars = _G.MondhainBars_center
    local axis = UIParent:GetWidth() / 2
    if bars and bars:GetCenter() then axis = bars:GetCenter() * bars:GetEffectiveScale() / k end
    local r, bo = a:GetRight(), a:GetBottom()
    local l = a:GetLeft()
    if not (r and bo and l) then return end
    local as = a:GetEffectiveScale() / k
    l, r, bo = l * as, r * as, bo * as
    db[toKey].scale = db[fromKey].scale
    b:SetScale(db[fromKey].scale or 1)
    local bs = b:GetEffectiveScale() / k
    local nx, ny = (2 * axis - r) / bs, bo / bs
    b:ClearAllPoints()
    b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", nx, ny)
    db[toKey].point = { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", nx, ny }
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
function mod:OnEnable()
    db = ns.db.unitFrames
    if not db.enabled then return end
    -- Ben 27.11. 06:15: ein Fehler in einem Fenster darf die anderen (und das
    -- Ausblenden von Blizzards Rahmen) nicht mehr mitreißen
    local rawCreate = createFrame
    local function createFrame(...)
        local ok, err = pcall(rawCreate, ...)
        if not ok then ns.Print("|cffff5555Fehler beim Einheitenfenster " .. tostring((...)) .. ":|r " .. tostring(err)) end
    end

    createFrame("player", "player", { w = 260, h = 54, healthH = 28, powerH = 12, portrait = "left",
        druidMana = true, combo = true, combat = true, pvp = "left", playerDebuffs = true, label = "Spieler",
        onMoved = function() mod:Mirror("player", "target") end })
    createFrame("target", "target", { w = 260, h = 54, healthH = 34, powerH = 14, portrait = "right",
        level = true, auras = true, dragon = true, pvp = "right", label = "Ziel",
        onMoved = function() mod:Mirror("target", "player") end })
    -- Spieler und Ziel spiegelgleich zur Mitte der Leisten
    C_Timer.After(1.5, function() mod:Mirror("player", "target") end)
    ns.On("LOCK_CHANGED", function()
        if ns.db.locked then C_Timer.After(0.1, function() mod:Mirror("player", "target") end) end
    end)
    if frames.target and db.target.markers ~= false then pcall(mod.BuildTargetMarkers, frames.target) end
    if db.targettarget.enabled then
        createFrame("targettarget", "targettarget", { w = 130, h = 26, healthH = 22, small = true, label = "Ziel des Ziels" })
    end
    if db.pet.enabled then
        createFrame("pet", "pet", { w = 150, h = 30, healthH = 18, powerH = 7, small = true, label = "Begleiter" })
    end
    if db.focus.enabled then
        createFrame("focus", "focus", { w = 200, h = 40, healthH = 26, powerH = 9, level = true, dragon = true, pvp = "right", label = "Fokus" })
    end

    mod:ApplyLook()

    -- Ben 26.11. 16:50: im Bearbeiten-Modus auch ohne Ziel greifbar –
    -- Fenster bleiben als Platzhalter stehen, danach wieder normal
    local function preview(f)
        if UnitExists(f.unit) then updateAll(f) return end
        f.name:SetText((f.mhLabel or f.unit) .. " |cff999999(Platzhalter)|r")
        f.health:SetMinMaxValues(0, 1)
        f.health:SetValue(1)
        f.health:SetStatusBarColor(0.35, 0.35, 0.32)
        if f.power then f.power:SetMinMaxValues(0, 1); f.power:SetValue(1); f.power:SetStatusBarColor(0.25, 0.30, 0.45) end
        if f.portrait then f.portrait:SetTexture(nil) end
    end
    ns.On("LOCK_CHANGED", function()
        if InCombatLockdown() then return end
        for _, f in pairs(frames) do
            if f.unit ~= "player" then
                if not ns.db.locked then
                    UnregisterUnitWatch(f)
                    f:Show()
                    pcall(preview, f)
                else
                    RegisterUnitWatch(f)
                    if UnitExists(f.unit) then pcall(updateAll, f) end
                end
            end
        end
    end)

    if db.hideBlizzard then
        hideBlizzard()
        C_Timer.After(1, hideBlizzard)
    end

    local function refresh(key) if frames[key] and frames[key]:IsVisible() then updateAll(frames[key]) end end
    ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
        for _, f in pairs(frames) do updateAll(f) end
    end)
    ns.RegisterEvent("PLAYER_TARGET_CHANGED", function()
        if frames.target then frames.target.acDirty = true end
        refresh("target"); refresh("targettarget")
        if frames.player then updateCombo(frames.player) end
        mod:RequestTargetAuras()
    end)
    -- Blizzards verstecktes Zielfenster ordnet seine Symbole neu → wir ziehen nach
    local tf = _G.TargetFrame
    if tf and type(tf.UpdateAuras) == "function" then
        hooksecurefunc(tf, "UpdateAuras", function() mod:RequestTargetAuras() end)
    end
    if type(_G.TargetFrame_UpdateAuras) == "function" then
        hooksecurefunc("TargetFrame_UpdateAuras", function() mod:RequestTargetAuras() end)
    end
    if type(_G.TargetFrame_UpdateAuraPositions) == "function" then
        hooksecurefunc("TargetFrame_UpdateAuraPositions", function() mod:RequestTargetAuras() end)
    end
    C_Timer.NewTicker(0.5, ns.Timed("UnitFrames Ticker Z.1397", function()
        if useBlizzAuras() and UnitExists("target") then mod:RequestTargetAuras() end
    end))
    ns.RegisterEvent("PLAYER_FOCUS_CHANGED", function() refresh("focus") end)
    ns.RegisterUnitEvent("UNIT_PET", "player", function(_, u) if u == "player" then refresh("pet") end end)
    ns.RegisterEvent("GROUP_ROSTER_UPDATE", function() if frames.player then pcall(mod.SoloDispel, frames.player) end end)
    ns.RegisterUnitEvent("UNIT_TARGET", "target", function(_, u) if u == "target" then refresh("targettarget") end end)
    ns.RegisterUnitEvent("UNIT_POWER_FREQUENT", "player", function(_, u, kind)
        if u == "player" and frames.player and (kind == "COMBO_POINTS" or kind == "ENERGY") then updateCombo(frames.player) end
    end)
    ns.RegisterUnitEvent("UNIT_COMBO_POINTS", "player", function() if frames.player then updateCombo(frames.player) end end)
    ns.RegisterEvent("UPDATE_SHAPESHIFT_FORM", function() if frames.player then updateAll(frames.player) end end)
    -- PvP an/aus (eigenes Flag; bei anderen kommt UNIT_FACTION)
    local function pvpAll() for _, f in pairs(frames) do if (f.pvp or f.levelBadge) and f:IsVisible() then updatePvP(f) end end end
    ns.RegisterEvent("PLAYER_FLAGS_CHANGED", pvpAll)
    ns.RegisterEvent("UNIT_FACTION", pvpAll)
    function mod:RefreshPvP() pvpAll() end

    -- Kampfsymbol am Spieler
    local function combatIcon(on)
        local c = frames.player and frames.player.combat
        if not c then return end
        if on and db.combatIcon ~= false then c:Show(); c.anim:Play() else c.anim:Stop(); c:Hide() end
    end
    ns.RegisterEvent("PLAYER_REGEN_DISABLED", function() combatIcon(true) end)
    ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() combatIcon(false) end)
    combatIcon(UnitAffectingCombat("player"))

    -- Ziel des Ziels meldet keine eigenen Ereignisse: leise alle 0,25 s nachsehen
    if frames.targettarget then
        C_Timer.NewTicker(0.5, function()   -- Ben 14.12.: Leistung (war 0,25 s)
            local f = frames.targettarget
            if f:IsVisible() then updateAll(f) end
        end)
    end
end
