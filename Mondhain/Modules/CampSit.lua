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
local NEAR = { [1283391] = true, [279981] = true }   -- Ben 03.12.: 279981 steht auch am Buff oben
-- diese zählen nie als „in der Nähe“, auch wenn sie per /mh lagerfeuer eingetragen wurden
local NEVER = { [1229739] = true, [1229451] = true, [1328375] = true }
-- Knopf weg, solange man sitzt (1229739) ODER den Lagerfeuer-Bonus schon hat
-- (1229451 – Ben 01.12.: „ich habe die Lagervorteile, der Knopf ist aber noch da“)
local SITTING = { [1229739] = true, [1229451] = true }
-- Ben 02.12.: Symbol vom Zauber „Lagerfeuer“ (279981) statt Elementarfeuer
-- Ben 03.12.: 279981 ist der GEGENSTAND „Einfaches Lagerfeuerset“, kein Zauber
local CAMP_ITEM = 279981
local ICON = "Interface\\Icons\\Spell_Fire_Fire"
local function campIcon()
    local t = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(CAMP_ITEM)
    if not t and GetItemIcon then t = GetItemIcon(CAMP_ITEM) end
    return t or ICON
end
-- Zauber, den das Lagerfeuerset beim Benutzen wirkt
local function campSpell()
    if C_Item and C_Item.GetItemSpell then
        local _, sid = C_Item.GetItemSpell(CAMP_ITEM)
        if sid then return sid end
    elseif GetItemSpell then
        local _, sid = GetItemSpell(CAMP_ITEM)
        if sid then return sid end
    end
end

local db, btn, pending

local function isSecret(v) return ns.isSecret and ns.isSecret(v) end

local seen = {}
local nearInst                 -- Kennung des aktuellen „in der Nähe“-Buffs
local function scan()
    local near, sitting = false, false
    nearInst = nil
    wipe(seen)
    local extra = db.nearIDs or {}
    ns.ForEachAura("player", "HELPFUL", function(d)
        local id = d.spellId
        if id == nil or isSecret(id) then return end
        if NEAR[id] or (extra[id] and not NEVER[id]) then
            near = true; seen[#seen + 1] = id
            local inst = d.auraInstanceID
            if inst ~= nil and not isSecret(inst) then nearInst = inst else nearInst = nearInst or "?" end
        end
        if SITTING[id] then sitting = true end
    end)
    return near, sitting
end

-- Ben 03.12.: Neu und schlicht. Der Knopf erscheint nur, wenn der Buff
-- „Lagerfeuer in der Nähe“ NEU auftaucht (vorher nicht da, jetzt da) oder du
-- selbst ein Feuer stellst. Nach dem Einloggen/Zonenwechsel wird 15 s lang
-- nichts aufgepoppt (Buffs kommen dort verspätet an). Nach 90 s ohne Nutzen weg.
-- Weggeklickt gilt bis du das Feuer verlässt (spätestens 10 Min.).
local GRACE, SHOW_FOR = 30, 90
local quietUntil = 0
local lastNear = nil
local function note(what)
    db.log = db.log or {}
    table.insert(db.log, 1, date("%H:%M:%S") .. " " .. what)
    while #db.log > 12 do table.remove(db.log) end
end
mod.Quiet = function(sec)
    quietUntil = GetTime() + (sec or GRACE)
    lastNear = nil
end

local function update()
    if not btn then return end
    if InCombatLockdown() then pending = true return end
    pending = false
    local near, sitting = scan()
    local now = GetTime()
    if now < quietUntil then
        lastNear = near                      -- Ruhezeit: nur merken, nichts zeigen
        if btn:IsShown() and not mod.popAt then btn:Hide() end
    else
        if near and lastNear == false then
            mod.popAt, mod.dismissed = now, nil
            note("Feuer erkannt → Knopf")
        elseif not near and lastNear then
            mod.dismissed, mod.popAt = nil, nil
            note("Feuer verlassen")
        end
        lastNear = near
    end
    if mod.dismissed and mod.dismissedAt and now - mod.dismissedAt > 600 then mod.dismissed = nil end
    local fresh = mod.popAt and (now - mod.popAt) < SHOW_FOR
    local want = db.enabled ~= false and near and fresh and not sitting and not mod.dismissed and true or false
    if want and not btn:IsShown() then
        btn.icon:SetTexture(campIcon())
        btn.mine = true
        btn:Show()
        note(("zeigen (Feuer %s, sitzt %s)"):format(near and "ja" or "nein", sitting and "ja" or "nein"))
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
    -- Ben 05.12.: verschoben wird ein leerer, immer vorhandener Halter (wie beim Buff-Knopf) –
    -- der Knopf selbst ist geschützt und meist unsichtbar, seine Schablone erschien deshalb nicht
    local h = CreateFrame("Frame", "MondhainLagerfeuerHalter", UIParent)
    h:SetSize(52, 52)
    h:SetFrameStrata("MEDIUM")
    h.IsProtected = function() return true end
    local p = db.point
    h:SetPoint(p[1], UIParent, p[3], p[4], p[5])
    mod.holder = h
    if ns.MakeMovable then ns.MakeMovable(h, db, "Lagerfeuer-Knopf") end
    btn:SetPoint("CENTER", h, "CENTER", 0, 0)
    hooksecurefunc(h, "SetScale", function(_, sc) if not InCombatLockdown() then btn:SetScale(sc or 1) end end)
    btn:RegisterForClicks("AnyUp", "AnyDown")
    btn:SetAttribute("useOnKeyDown", GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false)
    btn:SetAttribute("type1", "macro")
    btn:SetAttribute("macrotext1", "/sit")
    -- Rechtsklick: Knopf für dieses Feuer wegklicken
    btn:SetAttribute("type2", "mhnone")
    btn:HookScript("OnClick", ns.Timed("CampSit Hook OnClick Z.141", function(_, mouse)
        if mouse == "RightButton" and not InCombatLockdown() then
            mod.dismissed, mod.dismissedAt = true, GetTime()
            note("weggeklickt")
            btn:Hide()
        elseif mouse ~= "RightButton" then
            -- Ben 10.12.: Lagerfeuergeschichten erzählt beim Hinsetzen – muss im Klick passieren,
            -- sonst blockt Blizzard das Emote
            local tell = rawget(_G, "LagerfeuerGeschichten_Erzaehlen")
            if type(tell) == "function" then pcall(tell) end
        end
    end))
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
    ag:SetLooping("NONE")
    btn.flash = ag
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Am Lagerfeuer hinsetzen", 1, 0.82, 0.25)
        GameTooltip:AddLine("Aufstehen: einfach loslaufen", 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Rechtsklick: für dieses Feuer ausblenden", 0.6, 0.6, 0.6)
        GameTooltip:AddLine("Umschalt + Ziehen: verschieben", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", GameTooltip_Hide)
    btn:HookScript("OnShow", ns.Timed("CampSit Hook OnShow Z.188", function(self)
        if self.mine then self.mine = nil return end
        note("von außen eingeblendet → wieder aus")
        if not InCombatLockdown() then self:Hide() end
    end))
    btn:Hide()
    if db.scale then btn:SetScale(db.scale) end
    -- Umschalt + Ziehen am Knopf geht weiterhin (schiebt den Halter)
    h:SetMovable(true)
    h:SetClampedToScreen(true)
    btn:RegisterForDrag("LeftButton")
    btn:SetScript("OnDragStart", function(self)
        if InCombatLockdown() then return end
        if IsShiftKeyDown() or (ns.db and ns.db.locked == false) then
            self.dragging = true
            h:StartMoving()
        end
    end)
    btn:SetScript("OnDragStop", function(self)
        if not self.dragging then return end
        self.dragging = nil
        h:StopMovingOrSizing()
        local a, _, c, x, y = h:GetPoint(1)
        db.point = { a, "UIParent", c, x, y }
        note("verschoben")
    end)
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
        ns.Print(("Lagerfeuer-Knopf: %s · Feuer in der Nähe: %s%s · sitzt/Bonus: %s · Knopf sichtbar: %s · seit %s s · weggeklickt: %s"):format(
            db.enabled == false and "|cffff5555aus|r" or "an", near and "ja" or "nein",
            near and (" (" .. table.concat(seen, ", ") .. ")") or "", sitting and "ja" or "nein",
            (btn and btn:IsShown()) and "ja" or "nein", mod.popAt and math.floor(GetTime() - mod.popAt) or "-",
            mod.dismissed and "ja" or "nein"))
        if db.log and #db.log > 0 then
            ns.Print("Lagerfeuer-Knopf – letzte Ereignisse: " .. table.concat(db.log, " | ", 1, math.min(6, #db.log)))
        end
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
    -- Ben 02.12.: beim Einloggen/Reload nicht aufpoppen – ein Buff, der schon da
    -- ist, zählt als „bekannt“; nur ein NEU auftauchendes Feuer zeigt den Knopf
    local function go()
        build()
        mod.Quiet(GRACE)
        update()
    end
    if InCombatLockdown() then ns.AfterCombat(go) else go() end
    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_AURA", "player")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:SetScript("OnEvent", ns.Timed("CampSit OnEvent Z.269", function(_, e, _, _, spellID)
        if e == "PLAYER_REGEN_ENABLED" and not pending then return end
        if e == "PLAYER_ENTERING_WORLD" then
            mod.Quiet(GRACE)
            if btn and btn:IsShown() and not InCombatLockdown() then btn:Hide() end
            return
        end
        -- Ben 02.12.: eigenes Lagerfeuer gestellt, während noch der „in der Nähe“-Buff
        -- eines anderen Feuers lief → kein neuer Buff, Knopf kam nicht. Jetzt: wer
        -- ein Feuer stellt, bekommt den Knopf gleich (auch wenn er weggeklickt war).
        if e == "UNIT_SPELLCAST_SUCCEEDED" then
            local nm = spellID and not isSecret(spellID) and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
            if type(nm) == "string" and isSecret(nm) then nm = nil end
            if spellID and not isSecret(spellID) and (spellID == campSpell() or spellID == 818
                or (nm and (nm:find("Lagerfeuer") or nm:find("Campfire")))) then
                mod.dismissed, mod.popAt = nil, GetTime()
                quietUntil = 0
                note("eigenes Feuer gestellt → Knopf")
                C_Timer.After(0.5, function() pcall(update) end)
            end
            return
        end
        update()
    end))
    -- Ben 01.12.: Knopf blieb stehen, obwohl kein Feuer mehr in der Nähe war –
    -- auf UNIT_AURA allein ist kein Verlass → zusätzlich alle 2 s nachsehen
    C_Timer.NewTicker(2, function() pcall(update) end)
end
