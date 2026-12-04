-- Mondhain – Multibox (privat, nur für Ben und Steve, Ben 26.11.)
--
-- Multibox-Modus an → die Tasten 1, 2, 3 bekommen neue Aufgaben; aus → alles wie vorher:
--   1  Assist auf den Anführer + Zauberfolge (/castsequence, bis zu 5 Zauber hineinziehen)
--   2  dem Anführer folgen
--   3  Heilzauber auf den Anführer
--   4  Segen/Buff nachlegen – wer seinen festgelegten Buff nicht (mehr) hat
-- Anführer = eingetragener Name, leer = „party1“ (in einer Zweiergruppe immer der andere).
-- Jeder Tastendruck löst genau eine Aktion aus – reine Blizzard-Makros, nichts läuft
-- von selbst. Tasten und Makros lassen sich nur außerhalb des Kampfes ändern.
--
-- Leiste: links der Haken „aktiv“ (Tasten 1–3 → Multibox), rechts die drei Knöpfe,
-- Rechtsklick → Einstellungen
-- /mbx         Fenster auf/zu
-- /mbx an|aus  Modus schalten
-- /mbx fern    Fernsteuerung (Fenster beim Anführer) an/aus · /mbx status  wer ist wer
-- /mbx teilen  neue Quests automatisch teilen an/aus
-- /mbx partner Liste der Partner (Einladung wird angenommen) · /mbx partner Name · /mbx partner aus|an

local API = MondhainAPI
local db
local SIZE = 46            -- Ben 26.11. 05:13: größer
local PAD = 8
local CHECK_W = 58          -- Spalte links für den Haken „aktiv“

local DEFAULTS = {
    on = false,
    leader = "",
    seq = {},
    seqLen = 5,                -- wie viele Zauber die Folge hat (1–10)
    queue = true,              -- Zauberfolge als Reihe über der Leiste zeigen
    reset = "target",
    heal = nil,
    mount = nil,
    keys = { "1", "2", "3", "4" },
    buffs = {},                -- [Charname] = Zaubername
    showButtons = true,
    bar = { point = { "CENTER", "UIParent", "CENTER", 0, -190 } },
    -- Ben 28.11.: einzelner Segen-Knopf (wie PallyPower), frei verschiebbar
    blessBtn = { point = { "CENTER", "UIParent", "CENTER", 220, -120 } },
}
local RESETS = {
    { key = "30/alt",        label = "Neustart nach 30 s ohne Tastendruck oder mit Alt" },
    { key = "alt",           label = "Neustart nur mit Alt+Taste" },
    -- Ben 30.11.: Schadensrotation → nach Zeit statt bei Ziel-/Kampfwechsel
    -- (die Zeit zählt ab dem letzten Tastendruck, wie bei Blizzards /castsequence)
    { key = "30",            label = "Neustart nach 30 s ohne Tastendruck" },
    { key = "15",            label = "Neustart nach 15 s ohne Tastendruck" },
    { key = "60",            label = "Neustart nach 60 s ohne Tastendruck" },
    { key = "target",        label = "Neustart bei neuem Ziel" },
    { key = "target/combat", label = "Neustart bei neuem Ziel oder Kampfende" },
    { key = "",              label = "kein Neustart" },
}
local ICON_ASSIST = "Interface\\Icons\\Ability_DualWield"
local ICON_FOLLOW = "Interface\\Icons\\Ability_Rogue_Sprint"
local ICON_HEAL   = "Interface\\Icons\\Spell_Holy_Heal"
local ICON_MOUNT  = "Interface\\Icons\\Ability_Mount_RidingHorse"
local ICON_BUFF   = "Interface\\Icons\\Spell_Holy_FistOfJustice"
local ICON_DONE   = "Interface\\RaidFrame\\ReadyCheck-Ready"   -- Ben 28.11.: alles sitzt
local N = 4
local REBUFF = 30           -- Sekunden Rest, ab dann gilt der Buff als „fällig“
-- Auswahl im Fenster: nur, was der Char kennt
local BUFF_CANDIDATES = {
    "Segen der Macht", "Segen der Weisheit", "Segen der Könige", "Segen des Refugiums",
    "Segen des Lichts", "Segen der Rettung",
    "Mal der Wildnis", "Gabe der Wildnis", "Dornen",
    "Machtwort: Seelenstärke", "Gebet der Seelenstärke", "Göttlicher Willen", "Schattenschutz",
    "Arkane Intelligenz", "Arkane Brillanz", "Magie dämpfen", "Magie verstärken",
}
local following = false     -- AUTOFOLLOW_BEGIN/END
local refollowWanted = false -- Ben 30.11.: nach dem Aufsitzen von selbst wieder folgen

local function say(msg)
    if API and API.Print then API.Print(msg) else print("|cffff7d0aMultibox:|r " .. msg) end
end

local function leader()
    local n = db.leader and db.leader:gsub("^%s+", ""):gsub("%s+$", "") or ""
    return n ~= "" and n or "party1"
end

local function spellIcon(name)
    if not name then return nil end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, t = pcall(C_Spell.GetSpellTexture, name)
        if ok and t then return t end
    end
    if GetSpellTexture then
        local ok, t = pcall(GetSpellTexture, name)
        if ok and t then return t end
    end
    return nil
end

---------------------------------------------------------------------------
-- Makros
---------------------------------------------------------------------------
local SEQ_MAX = 10
local function seqList()
    local list = {}
    for i = 1, math.max(1, math.min(SEQ_MAX, db.seqLen or 5)) do
        if db.seq[i] and db.seq[i] ~= "" then list[#list + 1] = db.seq[i] end
    end
    return list
end

-- Folgen abbrechen: ein eigenes /stopfollow gibt es nicht, FollowUnit auf sich selbst beendet es
local STOPFOLLOW = "/run FollowUnit(\"player\")"

-- Ben 01.12.: im Kampf lassen sich die Tasten nicht umschreiben – war beim
-- Kampfbeginn gerade „Folgen“ an, blieb Taste 2 als „Folgen beenden“ (oder
-- „Reittier“) stehen und er folgte nicht mehr. Darum stellt Mondhain die Tasten
-- in dem Moment, in dem der Kampf beginnt (das geht noch), fest ein:
-- 1 = Folgen beenden + Angriff + Zauberfolge, 2 = immer Folgen.
local inFight = false
local function macro1()
    -- Ben 26.11. 13:48: jeder Druck startet den Nahkampf, auch wenn die
    -- Zauberfolge gerade auf eine Abklingzeit wartet
    -- Ben 26.11. 15:25: Taste 1 beendet sofort das Folgen
    local t = ((following or inFight) and (STOPFOLLOW .. "\n") or "") .. "/assist " .. leader() .. "\n/startattack"
    local list = seqList()
    if #list > 0 then
        local r = (db.reset and db.reset ~= "") and ("reset=" .. db.reset .. " ") or ""
        t = t .. "\n/castsequence " .. r .. table.concat(list, ", ")
    end
    return t
end
-- Ben 26.11.: Taste 2 wechselt nach Lage – läuft schon Folgen und sitzt der
-- Char nicht auf, wird daraus „Reittier rufen“; danach wieder Folgen.
-- Ben 26.11. 15:25: Taste 2 schaltet um – folgt er, bricht sie das Folgen ab
-- (und ruft, falls eingestellt, gleich das Reittier); sonst folgen.
-- Ben 01.12.: sitzt der Anführer auf und der Mitläufer nicht, ruft Taste 2 das
-- Reittier (Folgen endet beim Aufsitzen ohnehin); sitzt er oben, folgt Taste 2.
-- Also: 2 = aufsitzen, 2 = folgen. Den Reittier-Zustand meldet der Anführer.
-- FESTGELEGT (Ben 01.12. 15:38 – so beibehalten, nur auf ausdrücklichen Wunsch ändern):
-- Anführer sitzt auf, Mitläufer nicht → Taste 2 = Reittier; sitzt er oben → Taste 2 = folgen.
-- Folgt er schon → Taste 2 = Folgen beenden + Reittier. Im Kampf immer folgen.
local function mountMode()
    if not (db.mount and db.mount ~= "") or IsMounted() then return false end
    return following or rawget(_G, "MondhainMultiboxLeaderMounted") == true
end
local function macro2()
    if inFight then return "/follow " .. leader() end
    if not following and mountMode() then
        return "/cast " .. db.mount
    end
    if following then
        local t = STOPFOLLOW
        if mountMode() then
            -- 30.11.: /run sperrt Forever (ForceTaint) → Reittier per Namen wirken
            t = t .. "\n/cast " .. db.mount
            refollowWanted = true
        end
        return t
    end
    return "/follow " .. leader()
end
local function macro3()
    if db.heal then return ("/cast [@%s,help,nodead] %s"):format(leader(), db.heal) end
    return "/target " .. leader()
end

-- Taste 4: wer braucht seinen Buff? Fehlend zuerst, sonst der kürzeste Rest.
local UNITS = { "player", "party1", "party2", "party3", "party4" }
-- Ben 02.12.: Gruppen-Version zählt auch für den Einzelbuff und umgekehrt
local SAME = {
    ["Mal der Wildnis"] = "Gabe der Wildnis", ["Gabe der Wildnis"] = "Mal der Wildnis",
    ["Machtwort: Seelenstärke"] = "Gebet der Seelenstärke", ["Gebet der Seelenstärke"] = "Machtwort: Seelenstärke",
    ["Arkane Intelligenz"] = "Arkane Brillanz", ["Arkane Brillanz"] = "Arkane Intelligenz",
}
local function auraLeft(unit, spell)
    for _, n in ipairs({ spell, "Großer " .. spell, SAME[spell] or spell }) do
        local exp
        if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
            local ok, a = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, n, "HELPFUL")
            if ok and type(a) == "table" then
                exp = a.expirationTime
                if type(exp) ~= "number" then return 9999 end   -- geschützt/unbekannt: als da werten
            end
        elseif AuraUtil and AuraUtil.FindAuraByName then
            local ok, name, _, _, _, _, e = pcall(AuraUtil.FindAuraByName, n, unit, "HELPFUL")
            if ok and name then exp = type(e) == "number" and e or 0 end
        end
        if exp then
            if exp == 0 then return 9999 end
            return exp - GetTime()
        end
    end
    return nil
end
local buffFor
-- Ben 28.11.: außer Reichweite → nicht umspringen (sonst bufft man sich selbst).
-- Im Zweifel gilt „nicht in Reichweite“.
local function inRange(spell, unit)
    if unit == "player" then return true end
    if UnitIsVisible and not UnitIsVisible(unit) then return false end
    local f = (C_Spell and C_Spell.IsSpellInRange) or IsSpellInRange
    if f then
        local ok, r = pcall(f, spell, unit)
        if ok and r ~= nil and not (issecretvalue and issecretvalue(r)) then
            return r == true or r == 1
        end
    end
    if UnitInRange then
        local ok, r, checked = pcall(UnitInRange, unit)
        if ok and checked and not (issecretvalue and (issecretvalue(r) or issecretvalue(checked))) then return r and true or false end
    end
    if CheckInteractDistance and not InCombatLockdown() then
        local ok, near = pcall(CheckInteractDistance, unit, 4)   -- ~28 m
        if ok and near ~= nil then return near and true or false end
    end
    return false
end
-- Ben 26.11. 21:04: ganze Gruppe vorher festlegen, dann nur noch drücken.
-- db.buffDefault gilt für alle; je Char: nil = wie Gruppe, "none" = keiner
local recent = {}          -- gerade gebufft → 3 s überspringen (Aura kommt verzögert)
local lastBuff             -- Ziel des letzten Makros
buffFor = function(name)
    local v = db.buffs[name]
    if v == "none" then return nil end
    return v or db.buffDefault
end
-- Ben 28.11.: zweiter Buff je Char (z. B. Mal der Wildnis für alle + Dornen für den Tank)
local function buffFor2(name)
    local v = db.buffs2 and db.buffs2[name]
    if v == "none" then return nil end
    return v or db.buffDefault2
end
local function buffsFor(name)
    local a, b = buffFor(name), buffFor2(name)
    if a and b and a ~= b then return { a, b } end
    return { a or b }
end

local function buffTarget()
    local best, bestLeft
    for _, u in ipairs(UNITS) do
        if UnitExists(u) and UnitIsConnected(u) and not UnitIsDeadOrGhost(u) then
            local nm = UnitName(u) or ""
            for _, spell in ipairs(buffsFor(nm)) do
                local rk = nm .. "|" .. spell
                if recent[rk] and GetTime() - recent[rk] < 3 then spell = nil end
                if spell and inRange(spell, u) then
                    local left = auraLeft(u, spell)
                    if not left then left = -1 end
                    if left < REBUFF and (not bestLeft or left < bestLeft) then
                        best, bestLeft = { unit = u, spell = spell, name = UnitName(u) }, left
                    end
                end
            end
        end
    end
    return best
end
local function macro4()
    local t = buffTarget()
    lastBuff = t
    if t then return ("/cast [@%s] %s"):format(t.unit, t.spell), t end
    return "", nil
end

---------------------------------------------------------------------------
-- Knöpfe (auch auf dem Bildschirm) und Tasten
---------------------------------------------------------------------------
local bar, check, checkText, owner, holder
local buildTab, skinBar
local TAB_W = 18
local btn = {}
local pending = false
local refreshPanel

local LABELS = { "Assist + Zauberfolge", "Folgen", "Heilen", "Buffs nachlegen" }
-- Ben 28.11. 20:14: StartMoving greift bei der Leiste in Forever nicht (der
-- Reset per SetPoint schon) → selbst verschieben: Rahmen folgt der Maus
-- 29.11.: noch robuster – ein eigener, immer laufender Treiber bewegt den Rahmen
-- (unabhängig davon, ob der Rahmen selbst Maus-/Update-Ereignisse bekommt).
-- Ohne lesbare Position wird die Mitte an die Maus gehängt. Losgelassen wird
-- über das globale Maus-Ereignis – egal, wo die Maus gerade ist.
local dragging
local driver = CreateFrame("Frame")
driver:Hide()
local function cursorUI()
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale() or 1
    return x / s, y / s
end
local function dragStop()
    if not dragging then return end
    driver:Hide()
    if driver.UnregisterEvent then pcall(driver.UnregisterEvent, driver, "GLOBAL_MOUSE_UP") end
    local d = dragging
    dragging = nil
    if d.threshold and not d.moved then
        if d.onClick then d.onClick() end
        return
    end
    local x, y = cursorUI()
    local k = (UIParent:GetEffectiveScale() or 1) / (d.frame:GetEffectiveScale() or 1)
    local cx, cy = (x + d.dx) * k, (y + d.dy) * k
    d.db.point = { "CENTER", "UIParent", "BOTTOMLEFT", cx, cy }
    d.frame:ClearAllPoints()
    d.frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)
    if d.onDone then d.onDone() end
end
driver:SetScript("OnUpdate", function()
    local d = dragging
    if not d then driver:Hide() return end
    if InCombatLockdown() then dragStop() return end
    local x, y = cursorUI()
    -- Rechts ziehen: erst ab ein paar Pixeln bewegen, sonst zählt es als Klick
    if d.threshold and not d.moved then
        if math.abs(x - d.x0) + math.abs(y - d.y0) < 6 then return end
        d.moved = true
    end
    local k = (UIParent:GetEffectiveScale() or 1) / (d.frame:GetEffectiveScale() or 1)
    d.frame:ClearAllPoints()
    d.frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", (x + d.dx) * k, (y + d.dy) * k)
end)
driver:SetScript("OnEvent", function(_, e)
    if e == "GLOBAL_MOUSE_UP" and dragging and not dragging.sticky then dragStop() end
    if e == "GLOBAL_MOUSE_DOWN" and dragging and dragging.sticky and GetTime() - dragging.t > 0.2 then dragStop() end
end)
-- sticky = true: folgt der Maus bis zum nächsten Klick (Knopf „Leiste verschieben“)
local function dragStart(frame, dbt, sticky, onDone)
    if InCombatLockdown() then say("Im Kampf nicht verschiebbar.") return end
    local x, y = cursorUI()
    local dx, dy = 0, 0
    local cx, cy = frame:GetCenter()
    if cx and cy and not sticky then
        local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
        dx, dy = cx * k - x, cy * k - y
    end
    dragging = { frame = frame, db = dbt, dx = dx, dy = dy, sticky = sticky, t = GetTime(), onDone = onDone,
        x0 = x, y0 = y }
    pcall(driver.RegisterEvent, driver, "GLOBAL_MOUSE_UP")
    pcall(driver.RegisterEvent, driver, "GLOBAL_MOUSE_DOWN")
    driver:Show()
    if sticky then say("Leiste folgt der Maus – Klick setzt sie ab.") end
end

-- Ben 01.12.: mit gedrückter rechter Maustaste verschieben (Lasche, Leiste,
-- Fernsteuerung); kurzer Rechtsklick ohne Bewegen bleibt ein Klick (onClick)
local function rightDrag(frame, onClick)
    frame:EnableMouse(true)
    frame:HookScript("OnMouseDown", function(_, mouse)
        if mouse ~= "RightButton" then return end
        if InCombatLockdown() then return end
        dragStart(holder, db.bar)
        if dragging then dragging.threshold = true; dragging.onClick = onClick end
    end)
end
MondhainMultiboxRightDrag = function(frame, onClick) rightDrag(frame, onClick) end

local function makeButton(i)
    local b = CreateFrame("CheckButton", "MondhainMultiboxButton" .. i, bar, "SecureActionButtonTemplate")
    b:SetSize(SIZE, SIZE)
    if API and API.SkinButton then
        API.SkinButton(b, SIZE)
    else
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b.HotKey = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
        b.HotKey:SetPoint("TOPRIGHT", -2, -2)
    end
    b:RegisterForClicks("AnyUp", "AnyDown")
    -- Leiste auch über die Knöpfe verschieben: Umschalt gedrückt halten und ziehen
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function()
        if IsShiftKeyDown() and not InCombatLockdown() then dragStart(holder, db.bar) end
    end)
    b:SetScript("OnDragStop", function() dragStop() end)
    b:SetAttribute("useOnKeyDown", GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false)
    b:SetAttribute("type", "macro")
    -- Ben 26.11. 08:10: Rechtsklick öffnet die Einstellungen (Zauber, Reittier, Segen)
    b:SetAttribute("type2", "mbxnone")
    if API and API.NoSelfCast then API.NoSelfCast(b) end
    b:HookScript("OnClick", function(_, mouse, down)
        if mouse ~= "RightButton" or down then return end
        local p = _G.MondhainMultiboxPanel
        if p then p:SetShown(not p:IsShown()) end
    end)
    b:SetPoint("LEFT", bar, "LEFT", PAD + CHECK_W + (i - 1) * (SIZE + 6), 0)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(LABELS[i], 1, 0.49, 0.04)
        local mt = self:GetAttribute("macrotext") or ""
        if i == 4 and mt == "" then mt = "alle haben ihren Buff" end
        GameTooltip:AddLine(mt:gsub("\n", "|n"), 1, 1, 1, true)
        GameTooltip:AddLine(({ "Rechtsklick: Zauberfolge einstellen", "Rechtsklick: Reittier einstellen",
            "Rechtsklick: Heilzauber einstellen", "Rechtsklick: Segen pro Char einstellen" })[i], 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    btn[i] = b
end

local last4
local function apply()
    if not bar then return end
    if InCombatLockdown() then
        pending = true
        -- Symbole sind keine geschützten Teile: wenigstens zeigen, was belegt ist
        local list = seqList()
        local ic = { spellIcon(list[1]) or ICON_ASSIST, ICON_FOLLOW, spellIcon(db.heal) or ICON_HEAL, ICON_BUFF }
        for i = 1, N do if btn[i] and btn[i].icon and not btn[i].icon:GetTexture() then btn[i].icon:SetTexture(ic[i]) end end
        return
    end
    pending = false
    local m4, t4 = macro4()
    last4 = m4
    local texts = { macro1(), macro2(), macro3(), m4 }
    local list = seqList()
    local icons = { spellIcon(list[1]) or ICON_ASSIST,
        mountMode() and (db.mountIcon or spellIcon(db.mount) or ICON_MOUNT)
            or (following and "Interface\\Icons\\Spell_Nature_Slow") or ICON_FOLLOW,
        spellIcon(db.heal) or ICON_HEAL,
        t4 and spellIcon(t4.spell) or ICON_DONE }
    for i = 1, N do
        local b = btn[i]
        b:SetAttribute("macrotext", texts[i])
        b.icon:SetTexture(icons[i])
        -- aus: Knöpfe bleiben zum Zeigen, nur blass; die Tasten gehören dann den Leisten
        -- aus: Symbole bleiben gut sichtbar, nur etwas zurückgenommen
        b.icon:SetDesaturated(false)
        b:SetAlpha(db.on and 1 or 0.75)
        if b.HotKey then
            b.HotKey:SetText(db.on and (db.keys[i] or "") or "")
            b.HotKey:Show()
        end
        b:Show()
    end
    ClearOverrideBindings(owner)
    if db.on then
        for i = 1, N do
            local k = db.keys[i]
            if k and k ~= "" then
                SetOverrideBindingClick(owner, true, k, btn[i]:GetName(), "LeftButton")
            end
        end
    end
    bar:SetShown(db.showButtons ~= false and not db.collapsed)
    if tab then tab:SetShown(db.showButtons ~= false) end
    check:SetChecked(db.on)
    checkText:SetText(db.on and "|cff7fff7faktiv|r" or "|cff999999aus|r")
    if bar.mondhainSkin then
        -- Rand zeigt „aktiv“: Akzent hell, sonst gedämpft
        local r, g, b = 1, 0.49, 0.04
        if API and API.Accent then r, g, b = API.Accent() end
        local k = db.on and 0.9 or 0.35
        bar:SetBackdropBorderColor(r * k, g * k, b * k, 1)
    else
        bar:SetBackdropBorderColor(db.on and 0.95 or 0.55, db.on and 0.70 or 0.40, db.on and 0.25 or 0.15, 1)
    end
    if refreshPanel then refreshPanel() end
end

-- nur Taste 4 frisch halten (Ticker/Auren), ohne Tasten neu zu binden
local blessUpdateRef
local function updateBuff()
    if blessUpdateRef and not InCombatLockdown() then blessUpdateRef() end
    if not bar or not btn[4] or InCombatLockdown() then return end
    local m4, t4 = macro4()
    if m4 == last4 then return end
    last4 = m4
    local b = btn[4]
    b:SetAttribute("macrotext", m4)
    b.icon:SetTexture(t4 and spellIcon(t4.spell) or ICON_DONE)
    b.icon:SetDesaturated(not db.on)
end

local function setMode(v)
    if InCombatLockdown() then
        say("Im Kampf lässt sich der Modus nicht umschalten.")
        return
    end
    db.on = v and true or false
    apply()
    say(db.on and ("Multibox-Modus |cff7fff7fan|r – 1 Assist + Zauberfolge, 2 Folgen, 3 Heilen, 4 Buffs (Anführer: " .. leader() .. ")")
        or "Multibox-Modus |cffff5555aus|r – Tasten wie vorher")
end

local function openPanel()
    if MondhainMultiboxPanel then MondhainMultiboxPanel:SetShown(not MondhainMultiboxPanel:IsShown()) end
end

local mod_updateQueue

---------------------------------------------------------------------------
-- Zauberfolge sichtbar (Ben 26.11. 15:29, „wie der Ein-Knopf-Assistent“):
-- Reihe über der Leiste, der nächste Zauber groß und golden umrandet, mit
-- Abklingzeit; Taste 1 zeigt selbst den nächsten Zauber. Leuchtet die Taste,
-- ist der nächste Zauber bereit.
---------------------------------------------------------------------------
local queue, qPos = nil, 1
local QS, QB = 26, 36

local function spellCD(name)
    local st, du
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, c = pcall(C_Spell.GetSpellCooldown, name)
        if ok and type(c) == "table" then st, du = c.startTime, c.duration end
    elseif GetSpellCooldown then
        local ok, a, b = pcall(GetSpellCooldown, name)
        if ok then st, du = a, b end
    end
    if type(st) ~= "number" or type(du) ~= "number" then return 0, 0 end
    return st, du
end

-- welcher Schritt kommt? Erst das Spiel fragen, sonst selbst mitzählen
local function nextIndex(list)
    if QueryCastSequence then
        local r = (db.reset and db.reset ~= "") and ("reset=" .. db.reset .. " ") or ""
        local ok, idx = pcall(QueryCastSequence, r .. table.concat(list, ", "))
        if ok and type(idx) == "number" and idx >= 1 and idx <= #list then return idx end
    end
    if qPos > #list then qPos = 1 end
    return qPos
end

-- 30.11.: für die Fernsteuerung (Remote.lua) – Folge und nächster Schritt
-- vom Fernsteuerungsteil aufgerufen, wenn der Anführer auf-/absitzt
MondhainMultiboxRefresh = function()
    if not (db and bar) then return end
    if InCombatLockdown() then pending = true else apply() end
end
MondhainMultiboxSequence = function()
    if not db then return {}, 1 end
    local list = seqList()
    return list, (#list > 0 and nextIndex(list) or 1)
end

local function cdFrame(parent, over)
    -- Eltern müssen ein Rahmen sein (keine Textur – Ben 30.11.: „Wrong object type …
    -- in CreateFrame“); „over“ gibt die Fläche an, die die Uhr bedeckt
    local c = CreateFrame("Cooldown", nil, parent, "CooldownFrameTemplate")
    c:SetAllPoints(over or parent)
    if c.SetHideCountdownNumbers then c:SetHideCountdownNumbers(false) end
    return c
end

local function buildQueue()
    queue = CreateFrame("Frame", "MondhainMultiboxQueue", bar)
    queue:SetHeight(QB)
    queue:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", PAD + CHECK_W, 4)
    queue.icons = {}
    for i = 1, 10 do
        local f = CreateFrame("Frame", nil, queue, "BackdropTemplate")
        f:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
        f.tex = f:CreateTexture(nil, "ARTWORK")
        f.tex:SetPoint("TOPLEFT", 2, -2)
        f.tex:SetPoint("BOTTOMRIGHT", -2, 2)
        f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        f.cd = cdFrame(f, f.tex)
        f:Hide()
        queue.icons[i] = f
    end
    -- Taste 1 bekommt eine Abklingzeit-Anzeige und ein Bereit-Leuchten
    local b1 = btn[1]
    b1.mbxCD = cdFrame(b1)
    b1.mbxGlow = b1:CreateTexture(nil, "OVERLAY")
    b1.mbxGlow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    b1.mbxGlow:SetBlendMode("ADD")
    b1.mbxGlow:SetPoint("CENTER")
    b1.mbxGlow:SetSize(SIZE * 1.9, SIZE * 1.9)
    b1.mbxGlow:SetVertexColor(1, 0.85, 0.3)
    b1.mbxGlow:Hide()

    local acc = 0
    queue:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.1 then return end
        acc = 0
        mod_updateQueue()
    end)
end

mod_updateQueue = function()
    if not queue then return end
    local list = seqList()
    if not db.on or db.queue == false or #list == 0 then
        queue:Hide(); btn[1].mbxGlow:Hide(); btn[1].mbxCD:SetCooldown(0, 0)
        return
    end
    queue:Show()
    local cur = nextIndex(list)
    local x = 0
    for i = 1, 10 do
        local f = queue.icons[i]
        local name = list[i]
        if name then
            local big = (i == cur)
            local sz = big and QB or QS
            f:SetSize(sz, sz)
            f:ClearAllPoints()
            f:SetPoint("BOTTOMLEFT", queue, "BOTTOMLEFT", x, 0)
            x = x + sz + 3
            f.tex:SetTexture(spellIcon(name) or 134400)
            f.tex:SetDesaturated(not big)
            f:SetAlpha(big and 1 or 0.55)
            if big then f:SetBackdropBorderColor(1, 0.82, 0.3, 1) else f:SetBackdropBorderColor(0.25, 0.22, 0.18, 1) end
            local st, du = spellCD(name)
            if du > 0 then f.cd:SetCooldown(st, du) else f.cd:SetCooldown(0, 0) end
            f:Show()
        else
            f:Hide()
        end
    end
    queue:SetWidth(math.max(x, 1))
    -- Taste 1: nächster Zauber, Abklingzeit, Leuchten wenn bereit
    local name = list[cur]
    local b1 = btn[1]
    local ic = spellIcon(name)
    if ic and b1.icon then b1.icon:SetTexture(ic) end
    local st, du = spellCD(name)
    if du > 0 then b1.mbxCD:SetCooldown(st, du) else b1.mbxCD:SetCooldown(0, 0) end
    local ready = (du == 0) or (st + du - GetTime() <= 0.05)
    local usable = true
    if C_Spell and C_Spell.IsSpellUsable then
        local ok, u = pcall(C_Spell.IsSpellUsable, name); if ok and u == false then usable = false end
    elseif IsUsableSpell then
        local ok, u = pcall(IsUsableSpell, name); if ok and not u then usable = false end
    end
    if ready and usable and UnitExists("target") then
        b1.mbxGlow:Show()
        b1.mbxGlow:SetAlpha(0.55 + 0.45 * math.abs(math.sin(GetTime() * 4)))
    else
        b1.mbxGlow:Hide()
    end
end

-- eigenes Mitzählen, falls das Spiel QueryCastSequence nicht kennt
local onReset
local lastCastAt = 0
local function onCast(spellName)
    local list = seqList()
    if #list == 0 or not spellName then return end
    -- Zeit-Neustart (reset=30 …): nach langer Pause beginnt die Folge von vorn
    local secs = tonumber(db.reset or "")
    local now = GetTime()
    if secs and now - lastCastAt > secs then qPos = 1 end
    if list[qPos] == spellName then qPos = qPos % #list + 1; lastCastAt = now end
    if secs then
        C_Timer.After(secs + 0.1, function()
            if GetTime() - lastCastAt >= secs and qPos ~= 1 then qPos = 1; onReset("__redraw") end
        end)
    end
end
onReset = function(kind)
    local r = db.reset or ""
    if kind == "__redraw" or r:find(kind, 1, true) then qPos = 1 end
end

---------------------------------------------------------------------------
-- Lasche links (Ben 01.12.): klappt Leiste + Fernsteuerung nach links weg,
-- wie die Schlachtzugsteuerung; rechts ziehen = verschieben. Auch im Kampf:
-- ein sicherer Umschalter blendet die Leiste aus, die Fernsteuerung folgt.
---------------------------------------------------------------------------
local tab
local function remotePanel() return _G.MondhainRemotePanel end
local function tabLook()
    if not tab then return end
    local open = not db.collapsed
    if tab.place and not InCombatLockdown() then tab.place(not open) end
    tab.arrow:SetRotation(open and math.pi or 0)   -- offen: Pfeil nach links (einklappen)
    tab.label:SetShown(not open)
end
MondhainMultiboxCollapsed = function() return db and db.collapsed and true or false end
local function setCollapsed(c)
    db.collapsed = c and true or false
    if not InCombatLockdown() then bar:SetShown(not db.collapsed and db.showButtons ~= false) end
    local rp = remotePanel()
    if rp then
        if db.collapsed then rp:Hide() elseif MondhainMultiboxRemote and MondhainMultiboxRemote.Update then MondhainMultiboxRemote.Update() end
    end
    tabLook()
end
buildTab = function()
    tab = CreateFrame("Button", "MondhainMultiboxLasche", UIParent, "SecureHandlerClickTemplate, BackdropTemplate")
    if not tab.SetFrameRef and SecureHandler_OnLoad then pcall(SecureHandler_OnLoad, tab) end
    tab:SetSize(TAB_W, SIZE + PAD * 2)
    tab:SetFrameStrata("MEDIUM")
    -- Ben 01.12.: Lasche rechts; eingeklappt rutscht sie an den Anfang (links),
    -- aufgeklappt wächst die Leiste von dort nach rechts heraus
    local function place(collapsed)
        tab:ClearAllPoints()
        if collapsed then tab:SetPoint("LEFT", bar, "LEFT", 0, 0)
        else tab:SetPoint("LEFT", bar, "RIGHT", 2, 0) end
    end
    tab.place = place
    place(db.collapsed)
    tab:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    tab:SetBackdropColor(0.05, 0.045, 0.04, 0.9)
    tab:SetBackdropBorderColor(0.55, 0.40, 0.15, 1)
    tab.arrow = tab:CreateTexture(nil, "OVERLAY")
    tab.arrow:SetSize(14, 14)
    tab.arrow:SetPoint("CENTER", 0, 6)
    tab.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
    tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    tab.label:SetPoint("TOP", tab.arrow, "BOTTOM", 0, -2)
    tab.label:SetText("M\nB")
    tab:RegisterForClicks("LeftButtonUp")
    local ok = pcall(function()
        tab:SetFrameRef("bar", bar)
        tab:SetAttribute("_onclick", [=[
            if not PlayerInCombat() then return end
            local b = self:GetFrameRef("bar")
            self:ClearAllPoints()
            if b:IsShown() then
                b:Hide()
                self:SetPoint("LEFT", b, "LEFT", 0, 0)
            else
                b:Show()
                self:SetPoint("LEFT", b, "RIGHT", 2, 0)
            end
        ]=])
    end)
    tab:HookScript("OnClick", function()
        if InCombatLockdown() then
            -- die Leiste hat der sichere Teil umgeschaltet – Rest nachziehen
            db.collapsed = not bar:IsShown()
            local rp = remotePanel()
            if rp and db.collapsed then rp:Hide() end
            tabLook()
            return
        end
        setCollapsed(not db.collapsed)
    end)
    if not ok then tab.noCombat = true end
    rightDrag(tab)
    tab:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Multibox", 1, 0.49, 0.04)
        GameTooltip:AddLine(db.collapsed and "Klick: aufklappen" or "Klick: einklappen", 1, 1, 1)
        GameTooltip:AddLine("Rechte Maustaste gedrückt halten: verschieben", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    tab:SetScript("OnLeave", GameTooltip_Hide)
    tabLook()
end

-- Mit Mondhain: Rahmen im Gewand-Stil, sonst schlichter Goldrand
skinBar = function()
    if not (API and API.SkinPanel) then
        if API and API.WoodFrame then pcall(API.WoodFrame, bar, 14) ; bar.mondhainSkin = true end
        return
    end
    pcall(API.SkinPanel, bar, 14)
    if tab then
        pcall(API.SkinPanel, tab, 0)
        if API.Accent then
            local r, g, b = API.Accent()
            tab.label:SetTextColor(r, g, b)
            tab.arrow:SetVertexColor(r, g, b)
        end
    end
    bar.mondhainSkin = true
end

local function buildBar()
    owner = CreateFrame("Frame")
    -- Leiste mit Rahmen: links der Haken „aktiv“, rechts die drei Knöpfe
    -- 01.12.: geschützt, damit die Lasche sie auch im Kampf ein-/ausklappen kann
    bar = CreateFrame("Frame", "MondhainMultiboxBar", UIParent, "SecureHandlerBaseTemplate, BackdropTemplate")
    bar:SetSize(PAD * 2 + CHECK_W + N * SIZE + (N - 1) * 6, SIZE + PAD * 2)
    bar:SetFrameStrata("MEDIUM")
    bar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
    bar:SetBackdropColor(0.05, 0.045, 0.04, 0.85)
    bar:SetBackdropBorderColor(0.55, 0.40, 0.15, 1)
    -- Ben 29.11.: Die Leiste trägt sichere Knöpfe und ließ sich in Forever weder
    -- ziehen noch per Schablone verschieben. Jetzt hängt sie an einem leeren
    -- Halter (wie die Gruppenfenster) – verschoben wird nur der Halter.
    holder = CreateFrame("Frame", "MondhainMultiboxHalter", UIParent)
    -- 01.12.: Platz für die Lasche links (sonst rutscht sie am Bildschirmrand raus)
    holder:SetSize(PAD * 2 + CHECK_W + N * SIZE + (N - 1) * 6 + TAB_W + 2, SIZE + PAD * 2)
    holder:SetFrameStrata("MEDIUM")
    holder.IsProtected = function() return true end   -- im Kampf sperren (bewegt sichere Knöpfe mit)
    local p = db.bar.point
    holder:SetPoint(p[1], UIParent, p[3], p[4], p[5])
    bar:SetPoint("LEFT", holder, "LEFT", 0, 0)
    bar:EnableMouse(true)
    rightDrag(bar, function() openPanel() end)

    -- Haken an: Tasten 1–3 gehören dem Multibox; Haken aus: wieder den Leisten
    check = CreateFrame("CheckButton", nil, bar, "UICheckButtonTemplate")
    check:SetSize(32, 32)
    check:SetPoint("TOP", bar, "TOPLEFT", PAD + CHECK_W / 2 - 2, -PAD + 2)
    check:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    check:SetScript("OnClick", function(self, mouse)
        if mouse == "RightButton" then
            self:SetChecked(db.on)
            openPanel()
            return
        end
        if InCombatLockdown() then
            self:SetChecked(db.on)
            say("Im Kampf lässt sich der Modus nicht umschalten.")
            return
        end
        setMode(self:GetChecked())
    end)
    check:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Multibox", 1, 0.49, 0.04)
        GameTooltip:AddLine("Haken drin: Taste 1 Assist + Zauberfolge, 2 Folgen, 3 Heilen, 4 Buffs", 1, 1, 1, true)
        GameTooltip:AddLine("Haken raus: Tasten wie auf deinen Leisten", 1, 1, 1, true)
        GameTooltip:AddLine("Rechtsklick: Einstellungen · am Rahmen ziehen: verschieben", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    check:SetScript("OnLeave", GameTooltip_Hide)
    checkText = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    checkText:SetPoint("TOP", check, "BOTTOM", 0, 2)

    for i = 1, N do makeButton(i) end
    buildQueue()
    -- Ben 26.11. 06:34: jederzeit verschiebbar – am Rahmen ziehen (nicht im Kampf)
    holder:SetMovable(true)
    holder:SetClampedToScreen(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() dragStart(holder, db.bar) end)
    bar:SetScript("OnDragStop", function() dragStop() end)
    -- Größe des Halters gilt auch für die Leiste
    hooksecurefunc(holder, "SetScale", function(_, sc)
        if InCombatLockdown() then return end
        bar:SetScale(sc or 1)
    end)
    if API and API.MakeMovable then API.MakeMovable(holder, db.bar, "Multibox-Leiste") end
    -- Ben 28.11.: Griff oben links – immer ziehbar, ohne Bearbeitungsmodus
    local grip = CreateFrame("Frame", nil, bar)
    grip:SetSize(18, 18)
    grip:SetPoint("TOPLEFT", bar, "TOPLEFT", -6, 6)
    grip:SetFrameLevel((bar:GetFrameLevel() or 0) + 15)
    local gt = grip:CreateTexture(nil, "OVERLAY")
    gt:SetAllPoints()
    gt:SetTexture("Interface\\CURSOR\\UI-Cursor-Move")
    gt:SetAlpha(0.7)
    grip:EnableMouse(true)
    grip:RegisterForDrag("LeftButton")
    -- sofort beim Drücken greifen (nicht erst nach ein paar Pixeln Ziehen)
    grip:SetScript("OnMouseDown", function(_, mouse) if mouse == "LeftButton" then dragStart(holder, db.bar) end end)
    grip:SetScript("OnMouseUp", function() dragStop() end)
    grip:SetScript("OnEnter", function(self)
        gt:SetAlpha(1)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Multibox-Leiste verschieben", 1, 0.82, 0.25)
        GameTooltip:AddLine("Ziehen oder klicken: verschieben · /mbx reset: zurück in die Mitte", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function() gt:SetAlpha(0.7); GameTooltip:Hide() end)
    buildTab()
    skinBar()
end

local function resetPositions()
    if InCombatLockdown() then say("Im Kampf nicht möglich.") return end
    db.bar.point = { "CENTER", "UIParent", "CENTER", 0, 0 }
    db.bar.scale = nil
    if holder then holder:ClearAllPoints(); holder:SetPoint("CENTER", UIParent, "CENTER", 0, 0); holder:SetScale(1) end
    db.blessBtn.point = { "CENTER", "UIParent", "CENTER", 0, -60 }
    db.blessBtn.scale = nil
    local b = _G.MondhainSegenHalter
    if b then b:ClearAllPoints(); b:SetPoint("CENTER", UIParent, "CENTER", 0, -60); b:SetScale(1) end
    say("Leiste und Buff-Knopf stehen wieder in der Bildmitte.")
end

---------------------------------------------------------------------------
-- Einstellungsfenster: Anführer, 5 Plätze für die Zauberfolge, Heilzauber
---------------------------------------------------------------------------
local function cursorSpell()
    local kind, a, b, c = GetCursorInfo()
    if kind == "mount" then
        -- Reittier aus der Sammlung: Werte je nach Client mountID oder Listenplatz
        local J = C_MountJournal
        if not (J and J.GetMountInfoByID) then return nil end
        local function info(id)
            local ok, n, sp, ic, _, _, _, _, _, _, _, coll = pcall(J.GetMountInfoByID, id)
            if ok and n then return n, sp, ic, coll end
        end
        local disp = J.GetDisplayedMountID
        local id
        if type(a) == "number" and type(b) == "number" and disp then
            local okb, vb = pcall(disp, b)
            local oka, va = pcall(disp, a)
            if okb and vb == a then id = a elseif oka and va == b then id = b end
        end
        if not id and type(a) == "number" then
            local n, _, _, coll = info(a)
            if n and coll then id = a
            elseif disp then
                local ok, v = pcall(disp, a)
                if ok and type(v) == "number" then id = v end
            end
        end
        if id then
            local n, sp, ic = info(id)
            if n then
                local sn = sp and C_Spell and C_Spell.GetSpellName and select(2, pcall(C_Spell.GetSpellName, sp))
                return (type(sn) == "string" and sn) or n, { mountID = id, icon = ic, label = n }
            end
        end
        say(("Reittier nicht erkannt (%s, %s, %s) – bitte Ben melden"):format(tostring(a), tostring(b), tostring(c)))
        return nil
    end
    if kind ~= "spell" then return nil end
    local name
    if type(c) == "number" and C_Spell and C_Spell.GetSpellName then
        local ok, n = pcall(C_Spell.GetSpellName, c)
        if ok then name = n end
    end
    if not name and type(c) == "number" and GetSpellInfo then
        local ok, n = pcall(GetSpellInfo, c)
        if ok then name = n end
    end
    if not name and GetSpellBookItemName and a and b then
        local ok, n = pcall(GetSpellBookItemName, a, b)
        if ok then name = n end
    end
    return name
end

local function slotButton(parent, get, set)
    local s = CreateFrame("Button", nil, parent, "BackdropTemplate")
    s:SetSize(34, 34)
    s:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    s:SetBackdropColor(0.10, 0.08, 0.06, 0.9)
    s:SetBackdropBorderColor(0.55, 0.40, 0.15, 1)
    s.icon = s:CreateTexture(nil, "ARTWORK")
    s.icon:SetPoint("TOPLEFT", 2, -2)
    s.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    s.plus = s:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    s.plus:SetPoint("CENTER")
    s.plus:SetText("+")
    local function take()
        local name, extra = cursorSpell()
        if name then
            ClearCursor()
            set(name, extra)
            apply()
        end
    end
    s:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    s:SetScript("OnReceiveDrag", take)
    s:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then
            set(nil)
            apply()
        else
            take()
        end
    end)
    s:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        local n = get()
        if n then GameTooltip:AddLine(n, 1, 1, 1) else GameTooltip:AddLine("Zauber aus dem Zauberbuch hierher ziehen", 1, 1, 1) end
        GameTooltip:AddLine("Rechtsklick: leeren", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    s:SetScript("OnLeave", GameTooltip_Hide)
    s.refresh = function()
        local n = get()
        local ic = (n and s.iconFn and s.iconFn()) or spellIcon(n)
        s.icon:SetTexture(ic)
        s.icon:SetShown(ic ~= nil)
        s.plus:SetShown(not n)
    end
    return s
end

local function buildPanel()
    local f = CreateFrame("Frame", "MondhainMultiboxPanel", UIParent, "BackdropTemplate")
    f:SetSize(460, 706)
    f:SetPoint("CENTER", 0, 60)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    f:SetBackdropColor(0.05, 0.045, 0.04, 0.96)
    f:SetBackdropBorderColor(0.55, 0.40, 0.15, 1)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    tinsert(UISpecialFrames, "MondhainMultiboxPanel")

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText("|cffff7d0aMultibox|r  |cff888888(privat)|r")

    local y = -46
    local function label(text, yy, font)
        local t = f:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
        t:SetPoint("TOPLEFT", 16, yy)
        t:SetJustifyH("LEFT")
        t:SetText(text)
        return t
    end

    local mode = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    mode:SetSize(220, 26)
    mode:SetPoint("TOPLEFT", 16, y)
    mode:SetScript("OnClick", function() setMode(not db.on) end)
    y = y - 38

    label("Anführer (Name; leer = Gruppenmitglied 1)", y)
    local eb = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    eb:SetSize(180, 22)
    eb:SetPoint("TOPLEFT", 260, y + 4)
    eb:SetAutoFocus(false)
    local function saveLeader(self)
        db.leader = self:GetText() or ""
        self:ClearFocus()
        apply()
    end
    eb:SetScript("OnEnterPressed", saveLeader)
    eb:SetScript("OnEditFocusLost", saveLeader)
    eb:SetScript("OnEscapePressed", function(self) self:SetText(db.leader or ""); self:ClearFocus() end)
    y = y - 34

    label("Taste 1 – Assist + Zauberfolge (Zauber hineinziehen, Rechtsklick leert)", y)
    y = y - 22
    -- Länge der Folge: [-] n [+]
    local lenText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    lenText:SetPoint("TOPLEFT", 16, y - 5)
    lenText:SetWidth(92)
    lenText:SetJustifyH("LEFT")
    lenText:SetText("Zauber in Folge:")
    local function lenBtn(txt, dx, d)
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(24, 22)
        b:SetPoint("TOPLEFT", dx, y)
        b:SetText(txt)
        b:SetScript("OnClick", function()
            db.seqLen = math.max(1, math.min(SEQ_MAX, (db.seqLen or 5) + d))
            apply()
        end)
        return b
    end
    lenBtn("–", 110, -1)
    lenBtn("+", 168, 1)
    local lenNum = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    lenNum:SetPoint("TOPLEFT", 136, y - 5)
    lenNum:SetWidth(30)
    local resetBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    resetBtn:SetSize(220, 24)
    resetBtn:SetPoint("TOPLEFT", 226, y)
    y = y - 30
    local slots = {}
    for i = 1, SEQ_MAX do
        local s = slotButton(f, function() return db.seq[i] end, function(n) db.seq[i] = n end)
        s:SetPoint("TOPLEFT", 16 + (i - 1) * 40, y)
        slots[i] = s
    end
    resetBtn:SetScript("OnClick", function()
        local idx = 1
        for i, r in ipairs(RESETS) do if r.key == db.reset then idx = i end end
        db.reset = RESETS[idx % #RESETS + 1].key
        apply()
    end)
    y = y - 46

    label("Taste 2 – dem Anführer folgen; folgst du schon, ruft sie dein Reittier", y)
    y = y - 22
    local mountSlot = slotButton(f, function() return db.mount end, function(n, x)
        db.mount = n
        db.mountID = x and x.mountID or nil
        db.mountIcon = x and x.icon or nil
        if n then say("Reittier für Taste 2: " .. ((x and x.label) or n)) end
    end)
    mountSlot.iconFn = function() return db.mountIcon end
    mountSlot:SetPoint("TOPLEFT", 16, y)
    local mt = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    mt:SetPoint("LEFT", mountSlot, "RIGHT", 8, 0)
    mt:SetWidth(380)
    mt:SetJustifyH("LEFT")
    mt:SetText("Reittier aus der Sammlung oder Zauber (z. B. Schlachtross beschwören) hierher ziehen. Leer = immer nur Folgen.")
    y = y - 46

    label("Taste 3 – Heilzauber auf den Anführer", y)
    y = y - 22
    local healSlot = slotButton(f, function() return db.heal end, function(n) db.heal = n end)
    healSlot:SetPoint("TOPLEFT", 16, y)
    y = y - 46

    label("Taste 4 – Buffs nachlegen: wer seinen Buff nicht hat oder unter 30 Sek.", y)
    y = y - 22
    -- Auswahlliste (eigenes kleines Menü, kein UIDropDownMenu)
    local menu = CreateFrame("Frame", nil, f, "BackdropTemplate")
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    menu:SetBackdropColor(0.06, 0.05, 0.04, 0.98)
    menu:SetBackdropBorderColor(0.55, 0.40, 0.15, 1)
    menu:EnableMouse(true)
    menu:Hide()
    menu.items = {}
    local function openMenu(anchor, who, onPick)
        local list = (who == "*") and { "none" } or { "group", "none" }
        local base = #list
        for _, n in ipairs(BUFF_CANDIDATES) do if spellIcon(n) then list[#list + 1] = n end end
        if #list == base then for _, n in ipairs(BUFF_CANDIDATES) do list[#list + 1] = n end end
        for k, it in ipairs(menu.items) do it:Hide() end
        for k, n in ipairs(list) do
            local it = menu.items[k]
            if not it then
                it = CreateFrame("Button", nil, menu)
                it:SetSize(200, 18)
                it.t = it:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                it.t:SetPoint("LEFT", 6, 0)
                it:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight", "ADD")
                menu.items[k] = it
            end
            it:SetPoint("TOPLEFT", 4, -4 - (k - 1) * 18)
            it.t:SetText(n == "group" and "|cff999999– wie Gruppe –|r" or n == "none" and "|cff999999– kein Buff –|r" or n)
            it:SetScript("OnClick", function() menu:Hide(); onPick(n) end)
            it:Show()
        end
        menu:SetSize(208, 8 + #list * 18)
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
        menu:Show()
    end
    -- ganze Gruppe
    local gl = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    gl:SetPoint("TOPLEFT", 20, y - 5)
    gl:SetText("Ganze Gruppe")
    local gpick = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    gpick:SetSize(220, 22)
    gpick:SetPoint("TOPLEFT", 156, y)
    gpick:SetScript("OnClick", function(self)
        if menu:IsShown() then menu:Hide() return end
        openMenu(self, "*", function(n) db.buffDefault = (n ~= "none") and n or nil; apply() end)
    end)
    y = y - 26
    local rows = {}
    for r = 1, 5 do
        local row = {}
        row.name = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.name:SetPoint("TOPLEFT", 20, y - 5)
        row.name:SetWidth(130)
        row.name:SetJustifyH("LEFT")
        row.pick = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        row.pick:SetSize(220, 22)
        row.pick:SetPoint("TOPLEFT", 156, y)
        row.pick:SetScript("OnClick", function(self)
            local who = row.who
            if not who then return end
            if menu:IsShown() then menu:Hide() return end
            openMenu(self, who, function(n) db.buffs[who] = (n ~= "group") and n or nil; apply() end)
        end)
        rows[r] = row
        y = y - 24
    end
    y = y - 10

    local show = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    show:SetSize(24, 24)
    show:SetPoint("TOPLEFT", 12, y)
    show:SetScript("OnClick", function(self)
        if InCombatLockdown() then self:SetChecked(db.showButtons ~= false) return end
        db.showButtons = self:GetChecked() and true or false
        apply()
    end)
    local st = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    st:SetPoint("LEFT", show, "RIGHT", 4, 0)
    st:SetText("Leiste auf dem Bildschirm zeigen (verschieben: Griff oben links)")
    local rb = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    rb:SetSize(200, 22)
    rb:SetPoint("TOPLEFT", 16, y - 30)
    rb:SetText("Leiste in die Bildmitte")
    rb:SetScript("OnClick", function() resetPositions() end)
    local bb = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    bb:SetSize(200, 22)
    bb:SetPoint("LEFT", rb, "RIGHT", 8, 0)
    bb:SetText("Buff-Knopf zurückholen")
    bb:SetScript("OnClick", function() SlashCmdList.MONDHAINMULTIBOX("buff") end)
    local mvb = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    mvb:SetSize(200, 22)
    mvb:SetPoint("TOPLEFT", rb, "BOTTOMLEFT", 0, -4)
    mvb:SetText("Leiste verschieben (Maus)")
    mvb:SetScript("OnClick", function() f:Hide(); SlashCmdList.MONDHAINMULTIBOX("move") end)
    y = y - 34 - 28 - 26

    label("So sehen die Makros aus:", y, "GameFontNormalSmall")
    y = y - 16
    local preview = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    preview:SetPoint("TOPLEFT", 16, y)
    preview:SetWidth(428)
    preview:SetJustifyH("LEFT")
    preview:SetJustifyV("TOP")

    refreshPanel = function()
        mode:SetText(db.on and "Multibox-Modus: |cff7fff7fAN|r" or "Multibox-Modus: |cffff5555AUS|r")
        if not eb:HasFocus() then eb:SetText(db.leader or "") end
        local n = math.max(1, math.min(SEQ_MAX, db.seqLen or 5))
        lenNum:SetText(n)
        for i = 1, SEQ_MAX do
            slots[i]:SetShown(i <= n)
            if i <= n then slots[i].refresh() end
        end
        healSlot.refresh()
        mountSlot.refresh()
        gpick:SetText(db.buffDefault or "|cff999999– kein Buff –|r")
        for r = 1, 5 do
            local u = UNITS[r]
            local row = rows[r]
            local nm = UnitExists(u) and UnitName(u) or nil
            row.who = nm
            if nm then
                row.name:SetText((r == 1 and "|cffd8b26eDu|r  " or "") .. nm)
                local v = db.buffs[nm]
                row.pick:SetText(v == "none" and "|cff999999– kein Buff –|r"
                    or v or ("|cff999999wie Gruppe|r" .. (db.buffDefault and (" (" .. db.buffDefault .. ")") or "")))
                row.pick:Show()
            else
                row.name:SetText(r == 2 and "|cff777777(niemand in der Gruppe)|r" or "")
                row.pick:Hide()
            end
        end
        local lbl = RESETS[1].label
        for _, r in ipairs(RESETS) do if r.key == db.reset then lbl = r.label end end
        resetBtn:SetText(lbl)
        show:SetChecked(db.showButtons ~= false)
        local m4 = macro4()
        preview:SetText(("|cffd8b26e1:|r %s\n|cffd8b26e2:|r %s\n|cffd8b26e3:|r %s\n|cffd8b26e4:|r %s"):format(
            macro1():gsub("\n", "  ·  "), macro2(), macro3(), m4 ~= "" and m4 or "(alle gebufft)"))
    end
    f:SetScript("OnShow", refreshPanel)
end

---------------------------------------------------------------------------
-- Segen-Knopf (Ben 28.11.): ein einzelner Knopf, frei über den Bildschirm
-- verschiebbar (Mondhain-Bearbeitungsmodus). Linksklick = nächsten fälligen
-- Segen wirken (gleiche Liste wie Taste 4), Rechtsklick = wer bekommt was.
-- Läuft unabhängig vom Multibox-Modus.
---------------------------------------------------------------------------
local bless, blessPanel, blessLast
local function dueCount()
    local n = 0
    for _, u in ipairs(UNITS) do
        if UnitExists(u) and UnitIsConnected(u) and not UnitIsDeadOrGhost(u) then
            for _, spell in ipairs(buffsFor(UnitName(u) or "")) do
                local left = auraLeft(u, spell) or -1
                if left < REBUFF and inRange(spell, u) then n = n + 1 end
            end
        end
    end
    return n
end

local function blessUpdate()
    if not bless or InCombatLockdown() then return end
    local m4, t4 = macro4()
    local key = m4 .. "|" .. dueCount()
    -- Ben 28.11. 20:37: Knopf war weg – die Automatik hatte beim Einloggen (Zauber
    -- noch nicht geladen) „aus“ gespeichert. Jetzt wird nur gespeichert, was du
    -- selbst umschaltest; sonst jedes Mal neu geprüft.
    -- 29.11.: Zauber-Erkennung war unzuverlässig → nach Klasse entscheiden
    -- Ben 04.12.: Bei Steve war der Knopf weg. Er darf nie von selbst oder aus Versehen verschwinden:
    -- keine Automatik nach Klasse mehr, aus nur über das Mondhain-Menü (Stärkungen › Buff-Knopf).
    local show = db.blessBtn.show ~= false
    bless:SetShown(show)
    local h = _G.MondhainSegenHalter
    if h then h:SetShown(show) end
    if key == blessLast then return end
    blessLast = key
    bless:SetAttribute("macrotext", m4)
    bless.icon:SetTexture(t4 and spellIcon(t4.spell) or ICON_DONE)
    bless.icon:SetDesaturated(false)
    if bless.icon.SetTexCoord then
        if t4 then bless.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) else bless.icon:SetTexCoord(0, 1, 0, 1) end
    end
    local n = dueCount()
    if type(bless.Count) == "table" then bless.Count:SetText(n > 0 and n or "") end
    bless.target = t4
end

local function toggleBlessPanel()
    if blessPanel then blessPanel:SetShown(not blessPanel:IsShown()) end
end

-- Ben 28.11.: Taste oder Maustaste (z. B. Maustaste 4) für den Buff-Knopf
local bindOwner, bindPending
local function applyBlessKey()
    if InCombatLockdown() then bindPending = true return end
    bindPending = nil
    bindOwner = bindOwner or CreateFrame("Frame")
    ClearOverrideBindings(bindOwner)
    local key = db.blessBtn.key
    if key and key ~= "" and _G.MondhainSegenKnopf then
        SetOverrideBindingClick(bindOwner, true, key, "MondhainSegenKnopf", "LeftButton")
    end
end
local KEYNAME = { BUTTON3 = "Mitte", BUTTON4 = "Maus 4", BUTTON5 = "Maus 5", MOUSEWHEELUP = "Rad hoch", MOUSEWHEELDOWN = "Rad runter" }
local function keyLabel(k)
    if not k or k == "" then return "keine" end
    local mods, base = k:match("^(.-)([^%-]+)$")
    mods = (mods or ""):gsub("CTRL%-", "Strg+"):gsub("ALT%-", "Alt+"):gsub("SHIFT%-", "Umschalt+")
    return mods .. (KEYNAME[base] or (base:match("^BUTTON(%d+)$") and ("Maus " .. base:match("%d+"))) or base)
end
local function withMods(k)
    local m = ""
    if IsAltKeyDown() then m = m .. "ALT-" end
    if IsControlKeyDown() then m = m .. "CTRL-" end
    if IsShiftKeyDown() then m = m .. "SHIFT-" end
    return m .. k
end

local function buildBlessPanel()
    local f = CreateFrame("Frame", "MondhainSegenFenster", UIParent, "BackdropTemplate")
    blessPanel = f
    f:SetSize(500, 292)
    f:SetPoint("CENTER", 0, 80)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    f:SetBackdropColor(0.06, 0.05, 0.04, 0.96)
    f:SetBackdropBorderColor(0.95, 0.70, 0.25, 1)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    tinsert(UISpecialFrames, "MondhainSegenFenster")
    f:Hide()
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("Buffs verteilen")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 14, -36)
    hint:SetText("Knopf drücken = wer seinen Buff nicht (mehr) hat oder unter 30 s, bekommt ihn.")
    local h1 = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h1:SetPoint("TOPLEFT", 168, -54); h1:SetText("Buff 1")
    local h2 = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h2:SetPoint("TOPLEFT", 330, -54); h2:SetText("Buff 2 (z. B. Dornen)")

    local menu = CreateFrame("Frame", nil, f, "BackdropTemplate")
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    menu:SetBackdropColor(0.06, 0.05, 0.04, 0.98)
    menu:SetBackdropBorderColor(0.55, 0.40, 0.15, 1)
    menu:EnableMouse(true)
    menu:Hide()
    menu.items = {}
    local function openMenu(anchor, who, onPick)
        local list = (who == "*") and { "none" } or { "group", "none" }
        local base = #list
        for _, n in ipairs(BUFF_CANDIDATES) do if spellIcon(n) then list[#list + 1] = n end end
        if #list == base then for _, n in ipairs(BUFF_CANDIDATES) do list[#list + 1] = n end end
        for _, it in ipairs(menu.items) do it:Hide() end
        for k, n in ipairs(list) do
            local it = menu.items[k]
            if not it then
                it = CreateFrame("Button", nil, menu)
                it:SetSize(200, 18)
                it.ic = it:CreateTexture(nil, "ARTWORK")
                it.ic:SetSize(14, 14)
                it.ic:SetPoint("LEFT", 4, 0)
                it.t = it:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                it.t:SetPoint("LEFT", 22, 0)
                it:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight", "ADD")
                menu.items[k] = it
            end
            it:SetPoint("TOPLEFT", 4, -4 - (k - 1) * 18)
            it.ic:SetTexture(spellIcon(n))
            it.t:SetText(n == "group" and "|cff999999– wie Gruppe –|r" or n == "none" and "|cff999999– kein Buff –|r" or n)
            it:SetScript("OnClick", function() menu:Hide(); onPick(n) end)
            it:Show()
        end
        menu:SetSize(208, 8 + #list * 18)
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
        menu:Show()
    end

    local y = -70
    local gl = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    gl:SetPoint("TOPLEFT", 16, y - 5)
    gl:SetText("Ganze Gruppe")
    local gpick = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    gpick:SetSize(156, 22)
    gpick:SetPoint("TOPLEFT", 164, y)
    gpick:SetScript("OnClick", function(self)
        if menu:IsShown() then menu:Hide() return end
        openMenu(self, "*", function(n) db.buffDefault = (n ~= "none") and n or nil; apply(); f.refresh() end)
    end)
    local gpick2 = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    gpick2:SetSize(156, 22)
    gpick2:SetPoint("TOPLEFT", 326, y)
    gpick2:SetScript("OnClick", function(self)
        if menu:IsShown() then menu:Hide() return end
        openMenu(self, "*", function(n) db.buffDefault2 = (n ~= "none") and n or nil; apply(); f.refresh() end)
    end)
    y = y - 30
    local rows = {}
    for r = 1, 5 do
        local row = {}
        row.name = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.name:SetPoint("TOPLEFT", 16, y - 5)
        row.name:SetWidth(148)
        row.name:SetJustifyH("LEFT")
        row.pick = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        row.pick:SetSize(156, 22)
        row.pick:SetPoint("TOPLEFT", 164, y)
        row.pick:SetScript("OnClick", function(self)
            if not row.who then return end
            if menu:IsShown() then menu:Hide() return end
            openMenu(self, row.who, function(n) db.buffs[row.who] = (n ~= "group") and n or nil; apply(); f.refresh() end)
        end)
        row.pick2 = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        row.pick2:SetSize(156, 22)
        row.pick2:SetPoint("TOPLEFT", 326, y)
        row.pick2:SetScript("OnClick", function(self)
            if not row.who then return end
            if menu:IsShown() then menu:Hide() return end
            openMenu(self, row.who, function(n) db.buffs2[row.who] = (n ~= "group") and n or nil; apply(); f.refresh() end)
        end)
        rows[r] = row
        y = y - 26
    end
    -- Ben 04.12.: kein Ausschalter mehr hier (aus Versehen weggeklickt) – an/aus im Mondhain-Menü
    local st = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    st:SetPoint("TOPLEFT", 16, y - 10)
    st:SetText("Verschieben: Mondhain-Bearbeitungsmodus · An/aus: Mondhain-Menü › Stärkungen")

    -- Taste festlegen: Knopf drücken, dann gewünschte Taste/Maustaste
    local kb = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    kb:SetSize(220, 22)
    kb:SetPoint("TOPLEFT", 16, y - 32)
    local kt = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    kt:SetPoint("LEFT", kb, "RIGHT", 8, 0)
    kt:SetText("Rechtsklick: Taste löschen")
    local catcher = CreateFrame("Button", nil, kb)
    catcher:SetAllPoints(kb)
    catcher:SetFrameLevel((kb:GetFrameLevel() or 0) + 2)
    catcher:Hide()
    local function stopCatch()
        catcher:Hide()
        catcher:EnableKeyboard(false)
        kb:SetText("Taste: " .. keyLabel(db.blessBtn.key))
    end
    local function setKey(k)
        db.blessBtn.key = k
        applyBlessKey()
        stopCatch()
        say("Buff-Knopf liegt jetzt auf: " .. keyLabel(k))
    end
    catcher:RegisterForClicks("AnyUp")
    catcher:SetScript("OnClick", function(_, mouse)
        local map = { LeftButton = "BUTTON1", RightButton = "BUTTON2", MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }
        local k = map[mouse] or mouse:upper()
        if (k == "BUTTON1" or k == "BUTTON2") and not (IsAltKeyDown() or IsControlKeyDown() or IsShiftKeyDown()) then
            say("Links-/Rechtsklick nur mit Alt, Strg oder Umschalt.")
            return
        end
        setKey(withMods(k))
    end)
    catcher:SetScript("OnMouseWheel", function(_, d) setKey(withMods(d > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")) end)
    catcher:SetScript("OnKeyDown", function(_, key)
        if key == "ESCAPE" then stopCatch() return end
        if key:match("^[LR]?SHIFT$") or key:match("^[LR]?CTRL$") or key:match("^[LR]?ALT$") then return end
        setKey(withMods(key))
    end)
    kb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    kb:SetScript("OnClick", function(_, mouse)
        if InCombatLockdown() then say("Im Kampf nicht möglich.") return end
        if mouse == "RightButton" then setKey(nil) return end
        kb:SetText("|cffffd100Taste drücken … (Esc = abbrechen)|r")
        catcher:Show()
        catcher:EnableKeyboard(true)
        catcher:EnableMouseWheel(true)
    end)
    kb:SetText("Taste: " .. keyLabel(db.blessBtn.key))

    f.refresh = function()
        gpick:SetText(db.buffDefault or "|cff999999– kein Buff –|r")
        gpick2:SetText(db.buffDefault2 or "|cff999999– kein Buff –|r")
        for r = 1, 5 do
            local u = UNITS[r]
            local row = rows[r]
            local nm = UnitExists(u) and UnitName(u) or nil
            row.who = nm
            if nm then
                row.name:SetText((r == 1 and "|cffd8b26eDu|r  " or "") .. nm)
                local v = db.buffs[nm]
                row.pick:SetText(v == "none" and "|cff999999– kein Buff –|r" or v or "|cff999999wie Gruppe|r")
                local v2 = db.buffs2[nm]
                row.pick2:SetText(v2 == "none" and "|cff999999– kein Buff –|r" or v2 or "|cff999999wie Gruppe|r")
                row.pick:Show(); row.pick2:Show()
            else
                row.name:SetText(r == 2 and "|cff777777(niemand in der Gruppe)|r" or "")
                row.pick:Hide(); row.pick2:Hide()
            end
        end
        if not InCombatLockdown() then blessLast = nil; blessUpdate() end
    end
    f:SetScript("OnShow", f.refresh)
    f:SetScript("OnHide", function() menu:Hide(); stopCatch() end)
end

local function buildBless()
    local b = CreateFrame("Button", "MondhainSegenKnopf", UIParent, "SecureActionButtonTemplate")
    bless = b
    b:SetSize(48, 48)
    b:SetFrameStrata("MEDIUM")
    if API and API.SkinButton then
        API.SkinButton(b, 48)
    else
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
    end
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("useOnKeyDown", GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false)
    b:SetAttribute("type", "macro")
    b:SetAttribute("macrotext", "")
    b:SetAttribute("type2", "mbxnone")
    if API and API.NoSelfCast then API.NoSelfCast(b) end
    b:HookScript("OnClick", function(_, mouse, down)
        if mouse == "RightButton" and not down then toggleBlessPanel() end
    end)
    -- 29.11.: wie die Leiste über einen leeren Halter verschieben
    local h = CreateFrame("Frame", "MondhainSegenHalter", UIParent)
    h:SetSize(48, 48)
    h:SetFrameStrata("MEDIUM")
    h.IsProtected = function() return true end
    local p = db.blessBtn.point
    h:SetPoint(p[1], UIParent, p[3], p[4], p[5])
    b:SetPoint("CENTER", h, "CENTER", 0, 0)
    hooksecurefunc(h, "SetScale", function(_, sc) if not InCombatLockdown() then b:SetScale(sc or 1) end end)
    if API and API.MakeMovable then
        API.MakeMovable(h, db.blessBtn, "Buff-Knopf")
        h.mhRightClick = toggleBlessPanel
    else
        b:SetMovable(true)
        b:RegisterForDrag("LeftButton")
        b:SetScript("OnDragStart", function() if IsShiftKeyDown() and not InCombatLockdown() then b:StartMoving() end end)
        b:SetScript("OnDragStop", function()
            b:StopMovingOrSizing()
            local a, _, rp, x, yy = b:GetPoint()
            db.blessBtn.point = { a, "UIParent", rp, x, yy }
        end)
    end
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Buff-Knopf", 1, 0.82, 0.25)
        local t = self.target
        if t then GameTooltip:AddLine(("Nächster: %s – %s"):format(t.name or "?", t.spell), 1, 1, 1)
        else GameTooltip:AddLine("Alle haben ihre Buffs.", 0.6, 1, 0.6) end
        GameTooltip:AddLine("Linksklick: Buff wirken", 0.7, 0.7, 0.7)
        GameTooltip:AddLine("Rechtsklick: wer bekommt was", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    local ok, err = pcall(buildBlessPanel)
    if not ok then say("|cffff5555Fehler (Buff-Fenster):|r " .. tostring(err)) end
    blessLast = nil
    blessUpdate()
    pcall(applyBlessKey)
end

-- Ben 04.12.: Schalter im Mondhain-Menü (Stärkungen › Buff-Knopf)
MondhainMultiboxBuff = {
    IsShown = function() return db and db.blessBtn and db.blessBtn.show ~= false or false end,
    SetShown = function(v)
        if not db or InCombatLockdown() then say("Im Kampf nicht möglich.") return false end
        db.blessBtn.show = v and true or false
        if not _G.MondhainSegenKnopf then pcall(buildBless) end
        blessLast = nil
        blessUpdate()
        return true
    end,
    Center = function()
        if not db or InCombatLockdown() then say("Im Kampf nicht möglich.") return false end
        db.blessBtn.show = true
        db.blessBtn.point = { "CENTER", "UIParent", "CENTER", 0, -60 }
        db.blessBtn.scale = nil
        if not _G.MondhainSegenKnopf then pcall(buildBless) end
        local h = _G.MondhainSegenHalter
        if h then h:ClearAllPoints(); h:SetPoint("CENTER", UIParent, "CENTER", 0, -60); h:SetScale(1) end
        blessLast = nil
        blessUpdate()
        say("Buff-Knopf steht in der Bildmitte.")
        return true
    end,
}

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
local initLater
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("AUTOFOLLOW_BEGIN")
ev:RegisterEvent("PLAYER_TARGET_CHANGED")
ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
ev:RegisterEvent("AUTOFOLLOW_END")
ev:RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED")
ev:RegisterEvent("GROUP_ROSTER_UPDATE")
ev:RegisterEvent("UNIT_AURA")
ev:SetScript("OnEvent", function(_, event, unit, _, spellID)
    if event == "PLAYER_LOGIN" then
        MondhainMultiboxDB = MondhainMultiboxDB or {}
        db = MondhainMultiboxDB
        for k, v in pairs(DEFAULTS) do
            if db[k] == nil then
                if type(v) == "table" then
                    db[k] = {}
                    for k2, v2 in pairs(v) do db[k][k2] = v2 end
                else
                    db[k] = v
                end
            end
        end
        if db.keys[4] == nil then db.keys[4] = "4" end
        db.buffs = db.buffs or {}
        db.buffs2 = db.buffs2 or {}
        -- Ben 04.12.: einmal für alle wieder einschalten (war bei Steve weg)
        if not db.blessBtn.fix0412 then
            db.blessBtn.show, db.blessBtn.userSet, db.blessBtn.fix0412 = true, nil, true
        end
        API = MondhainAPI
        -- Ben 27.11. 06:14: im Kampf eingeloggt → Knöpfe ließen sich nicht
        -- einrichten (leer, nicht verschiebbar). Dann erst nach dem Kampf bauen.
        local function init()
            local function try(name, fn)
                local ok, err = xpcall(fn, function(e)
                    return tostring(e) .. ((debugstack and (" @ " .. (debugstack(2, 2, 0) or ""):gsub("\n", " "))) or "")
                end)
                if not ok then say("|cffff5555Fehler (" .. name .. "):|r " .. tostring(err)) end
            end
            try("Leiste", buildBar)
            try("Fenster", buildPanel)
            try("Belegung", apply)
            try("Segen-Knopf", buildBless)
            blessUpdateRef = blessUpdate
            if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(1, updateBuff) end
        end
        if InCombatLockdown() then
            initLater = init
            say("im Kampf eingeloggt – die Leiste kommt nach dem Kampf.")
        else
            init()
        end
    elseif event == "UNIT_AURA" then
        if unit == "player" or (unit and unit:find("^party%d")) then updateBuff() end
    elseif event == "GROUP_ROSTER_UPDATE" then
        if db and bar then apply() end
        if blessPanel and blessPanel:IsShown() then blessPanel.refresh() end
        if blessUpdateRef then blessLast = nil; blessUpdateRef() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- fires noch vor der Kampfsperre: Kampf-Belegung setzen
        inFight = true
        -- nur die Makrotexte von 1 und 2 umschreiben – Tastenbelegung NICHT anfassen
        -- (Ben 01.12.: mit vollem apply() war Taste 2 im Kampf überschrieben)
        if db and bar and db.on and not InCombatLockdown() then
            pcall(function()
                if btn[1] then btn[1]:SetAttribute("macrotext", macro1()) end
                if btn[2] then btn[2]:SetAttribute("macrotext", macro2()) end
            end)
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        inFight = false
        if db and bar then pending = true end
        if bindPending then applyBlessKey() end
        if initLater then local f = initLater; initLater = nil; f() return end
        if not db or not bar then return end
        onReset("combat")
        if pending then apply() end
    elseif event == "PLAYER_TARGET_CHANGED" then
        onReset("target")
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local n
        if spellID and C_Spell and C_Spell.GetSpellName then
            local ok, v = pcall(C_Spell.GetSpellName, spellID); if ok then n = v end
        elseif spellID and GetSpellInfo then
            local ok, v = pcall(GetSpellInfo, spellID); if ok then n = v end
        end
        if type(n) == "string" then
            onCast(n)
            if lastBuff and lastBuff.spell == n then
                recent[(lastBuff.name or "") .. "|" .. lastBuff.spell] = GetTime()
                last4 = nil
                updateBuff()
            end
        end
    elseif event == "AUTOFOLLOW_BEGIN" or event == "AUTOFOLLOW_END" or event == "PLAYER_MOUNT_DISPLAY_CHANGED" then
        if event == "AUTOFOLLOW_BEGIN" then following = true elseif event == "AUTOFOLLOW_END" then following = false end
        -- Ben 30.11.: Taste 2 im Folgen = absitzen vom Folgen + aufsitzen; danach von selbst
        -- wieder folgen (vorher drei Tastendrücke)
        if event == "PLAYER_MOUNT_DISPLAY_CHANGED" and IsMounted() and refollowWanted and not following then
            refollowWanted = false
            C_Timer.After(0.3, function()
                if following then return end
                pcall(FollowUnit, leader())
                -- gesperrte Aufrufe werfen keinen Fehler → nachsehen, ob es geklappt hat
                C_Timer.After(1, function()
                    if not following and not db.refollowWarned then
                        db.refollowWarned = true
                        say("Von selbst wieder folgen klappt hier nicht – nach dem Aufsitzen Taste 2 noch einmal drücken.")
                    end
                end)
            end)
        elseif event == "AUTOFOLLOW_BEGIN" then
            refollowWanted = false
        end
        if db and bar then apply() end
    end
end)

SLASH_MONDHAINMULTIBOX1 = "/mbx"
SLASH_MONDHAINMULTIBOX2 = "/multibox"
SlashCmdList.MONDHAINMULTIBOX = function(msg)
    if not db then return end
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "fern" or msg == "fernsteuerung" then
        if MondhainMultiboxRemote then MondhainMultiboxRemote.Toggle() end
        return
    elseif msg == "partner" or msg:match("^partner%s") then
        if MondhainMultiboxRemote and MondhainMultiboxRemote.Partners then
            MondhainMultiboxRemote.Partners(msg:match("^partner%s+(.+)$"))
        end
    elseif msg == "teilen" then
        local on = MondhainMultiboxAutoShare and MondhainMultiboxAutoShare(true)
        say("Neue Quests automatisch teilen: " .. (on and "|cff55ff55an|r" or "|cffff5555aus|r")
            .. (rawget(_G, "HowToQuestDB") and " (gleicher Schalter wie im How-to-Quest-Menü)" or ""))
    elseif msg == "status" then
        if MondhainMultiboxRemote then MondhainMultiboxRemote.Status() end
        return
    end
    if msg == "reset" then
        resetPositions()
        return
    elseif msg == "move" or msg == "verschieben" then
        if holder then dragStart(holder, db.bar, true) end
        return
    elseif msg == "buff" or msg == "knopf" then
        -- Ben 29.11.: Buff-Knopf zurückholen, wenn er weg ist
        if InCombatLockdown() then say("Im Kampf nicht möglich.") return end
        db.blessBtn.show, db.blessBtn.userSet = true, true
        db.blessBtn.point = { "CENTER", "UIParent", "CENTER", 0, -60 }
        local h = _G.MondhainSegenHalter
        if h then h:ClearAllPoints(); h:SetPoint("CENTER", UIParent, "CENTER", 0, -60) end
        if not _G.MondhainSegenKnopf then pcall(buildBless) end
        blessLast = nil
        if blessUpdateRef then blessUpdateRef() end
        if _G.MondhainSegenKnopf then _G.MondhainSegenKnopf:Show() end
        toggleBlessPanel()
        say("Buff-Knopf ist wieder da (Bildmitte). Rechtsklick darauf = Einstellungen.")
        return
    elseif msg == "reihe" then
        db.queue = db.queue == false
        say("Zauberfolge-Anzeige " .. (db.queue and "|cff7fff7fan|r" or "|cffff7f7faus|r"))
        return
    elseif msg == "an" or msg == "on" then
        setMode(true)
    elseif msg == "aus" or msg == "off" then
        setMode(false)
    else
        MondhainMultiboxPanel:SetShown(not MondhainMultiboxPanel:IsShown())
    end
end
