-- Mondhain – Sitz-Knopf am Lagerfeuer (Ben 01.12.)
--
-- Forever gibt einen Buff, solange ein Lagerfeuer in der Nähe (ca. 100 m) ist.
-- Dann erscheint ein großer Knopf im Stil des Extra-Aktionsknopfs: Klick = hinsetzen.
-- Sitzt man (Lagerfeuer-Buff beim Sitzen läuft), verschwindet er wieder.
-- Ein-/Ausblenden nur außerhalb des Kampfes (sicherer Knopf).

local _, ns = ...
local mod = ns.NewModule("CampSit")
ns.CampSit = mod

-- Ben 01.12.: Buffs rund ums Lagerfeuer
--   1283391  Lagerfeuer in der Nähe (Rauch weht herüber, ca. 100 m) → Knopf zeigen
--   1229739  Einladendes Lagerfeuer (läuft beim Sitzen, ~1 min)      → Knopf weg
--   1229451  Lagerfeuer-Bonus danach (1 h, violettes Feuer 2 h)      → egal
--   1328375  Violette Flammen (Spielzeug verlängert den Bonus)        → egal
local NEAR = { [1283391] = true }
-- diese zählen nie als „in der Nähe“, auch wenn sie per /mh lagerfeuer eingetragen wurden
local NEVER = { [1229739] = true, [1229451] = true, [1328375] = true }
-- Knopf weg, solange man sitzt (1229739) ODER den Lagerfeuer-Bonus schon hat
-- (1229451 – Ben 01.12.: „ich habe die Lagervorteile, der Knopf ist aber noch da“)
local SITTING = { [1229739] = true, [1229451] = true }
-- Ben 02.12.: Symbol vom Zauber „Lagerfeuer“ (279981) statt Elementarfeuer
local ICON_SPELL = 279981
local ICON = "Interface\\Icons\\Spell_Fire_Fire"
local function campIcon()
    local t = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(ICON_SPELL)
    if not t and GetSpellTexture then t = GetSpellTexture(ICON_SPELL) end
    return t or ICON
end

local db, btn, pending

local function isSecret(v) return ns.isSecret and ns.isSecret(v) end

local seen = {}
local function scan()
    local near, sitting = false, false
    wipe(seen)
    local extra = db.nearIDs or {}
    ns.ForEachAura("player", "HELPFUL", function(d)
        local id = d.spellId
        if id == nil or isSecret(id) then return end
        if NEAR[id] or (extra[id] and not NEVER[id]) then near = true; seen[#seen + 1] = id end
        if SITTING[id] then sitting = true end
    end)
    return near, sitting
end

local function update()
    if not btn then return end
    if InCombatLockdown() then pending = true return end
    pending = false
    local near, sitting = scan()
    if not near then mod.dismissed = nil end          -- weg vom Feuer: Wegklicken vergessen
    local want = db.enabled ~= false and near and not sitting and not mod.dismissed
    if want and not btn:IsShown() then
        btn.icon:SetTexture(campIcon())   -- Symbol ist evtl. erst später geladen
        btn:Show()
        if btn.flash then btn.flash:Play() end
    elseif not want and btn:IsShown() then
        btn:Hide()
    end
end
mod.Update = update

local function build()
    btn = CreateFrame("Button", "MondhainLagerfeuerKnopf", UIParent, "SecureActionButtonTemplate")
    btn:SetSize(52, 52)
    btn:SetFrameStrata("MEDIUM")
    local p = db.point
    btn:SetPoint(p[1], UIParent, p[3], p[4], p[5])
    btn:RegisterForClicks("AnyUp", "AnyDown")
    btn:SetAttribute("useOnKeyDown", GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false)
    btn:SetAttribute("type1", "macro")
    btn:SetAttribute("macrotext1", "/sit")
    -- Rechtsklick: Knopf für dieses Feuer wegklicken
    btn:SetAttribute("type2", "mhnone")
    btn:HookScript("OnClick", function(_, mouse)
        if mouse == "RightButton" and not InCombatLockdown() then
            mod.dismissed = true
            btn:Hide()
        end
    end)
    if ns.SkinButton then
        ns.SkinButton(btn, 52)
    end
    if not btn.icon then
        btn.icon = btn:CreateTexture(nil, "ARTWORK")
        btn.icon:SetAllPoints()
    end
    btn.icon:SetTexture(campIcon())
    -- Ben 02.12.: kein Extra-Knopf-Rahmen mehr („sieht scheiße aus“) –
    -- Mondhain-Holzrahmen wie an den Fenstern, Rand in der Akzentfarbe
    if btn.border and ns.Accent then
        local r, g, b = ns.Accent()
        btn.border:SetColorTexture(r, g, b, 1)
    end
    if ns.WoodFrame then ns.WoodFrame(btn, 18) end
    -- kurz aufleuchten, wenn er erscheint
    local glow = btn:CreateTexture(nil, "OVERLAY", nil, 3)
    glow:SetAllPoints(btn.icon)
    glow:SetColorTexture(1, 0.6, 0.2, 0.55)
    glow:SetBlendMode("ADD")
    glow:SetAlpha(0)
    local ag = glow:CreateAnimationGroup()
    local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(0); a1:SetToAlpha(1); a1:SetDuration(0.25); a1:SetOrder(1)
    local a2 = ag:CreateAnimation("Alpha"); a2:SetFromAlpha(1); a2:SetToAlpha(0); a2:SetDuration(0.6); a2:SetOrder(2)
    ag:SetLoopingType("NONE")
    btn.flash = ag
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Am Lagerfeuer hinsetzen", 1, 0.82, 0.25)
        GameTooltip:AddLine("Aufstehen: einfach loslaufen", 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Rechtsklick: für dieses Feuer ausblenden", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", GameTooltip_Hide)
    btn:Hide()
    if ns.MakeMovable then ns.MakeMovable(btn, db, "Lagerfeuer-Knopf") end
end

-- /mh lagerfeuer <id>: Zauber-ID des „in der Nähe“-Buffs nachtragen
function mod.Learn(arg)
    if arg == "aus" or arg == "an" then
        db.enabled = (arg == "an")
        ns.Print("Lagerfeuer-Knopf " .. (db.enabled and "an" or "aus") .. ".")
        update()
        return
    end
    local id = tonumber(arg)
    if not id then
        pcall(update)
        local near, sitting = scan()
        ns.Print(("Lagerfeuer-Knopf: %s · Feuer in der Nähe: %s%s · sitzt/Bonus: %s · Knopf sichtbar: %s"):format(
            db.enabled == false and "|cffff5555aus|r" or "an", near and "ja" or "nein",
            near and (" (" .. table.concat(seen, ", ") .. ")") or "", sitting and "ja" or "nein",
            (btn and btn:IsShown()) and "ja" or "nein"))
        local list = {}
        for k in pairs(db.nearIDs or {}) do list[#list + 1] = tostring(k) end
        for k in pairs(NEAR) do list[#list + 1] = tostring(k) end
        ns.Print("Lagerfeuer-Knopf: bekannte IDs " .. (#list > 0 and table.concat(list, ", ") or "keine")
            .. " · am Feuer |cffffd100/mh auren ziel|r ohne Ziel eingeben, dann |cffffd100/mh lagerfeuer ID|r")
        return
    end
    db.nearIDs = db.nearIDs or {}
    db.nearIDs[id] = not db.nearIDs[id] or nil
    ns.Print(("Lagerfeuer-Knopf: ID %d %s."):format(id, db.nearIDs[id] and "gemerkt" or "entfernt"))
    update()
end

function mod:OnEnable()
    ns.db.campSit = ns.db.campSit or {}
    db = ns.db.campSit
    db.point = db.point or { "CENTER", "UIParent", "CENTER", 0, -120 }
    -- 01.12.: von Hand eingetragene IDs von vor der festen Liste verwerfen
    -- (Ben hatte u. a. den Lagerfeuer-Bonus eingetragen → Knopf blieb stehen)
    if not db.idsV2 then db.idsV2 = true; db.nearIDs = nil end
    local function go()
        build()
        update()
    end
    if InCombatLockdown() then ns.AfterCombat(go) else go() end
    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", function(_, e)
        if e == "PLAYER_REGEN_ENABLED" and not pending then return end
        update()
    end)
    -- Ben 01.12.: Knopf blieb stehen, obwohl kein Feuer mehr in der Nähe war –
    -- auf UNIT_AURA allein ist kein Verlass → zusätzlich alle 2 s nachsehen
    C_Timer.NewTicker(2, function() pcall(update) end)
end
