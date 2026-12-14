-- Mondhain – Kürschner-Tagebuch (Ben 01.12.: „just nice to know“)
--
-- Zählt je Charakter, wie viele Tiere gehäutet wurden und was dabei
-- herauskam (Leder, Bälge, Schuppen …). Steht im Berufefenster (K) unter dem
-- Kürschnerei-Balken; Maus drüber zeigt die ganze Liste und die häufigsten Tiere.
--
-- Erkennung: Beute öffnet sich kurz nach einem Kürschnern-Zauber → jedes Teil
-- der Beute zählt fürs Tagebuch.

local _, ns = ...
local mod = ns.NewModule("SkinLog")
ns.SkinLog = mod

local SKINNING_LINE = 393
local WORDS = { "Kürschn", "Häuten", "Skinning" }

local store, me
local lastSkin, lastTarget = 0, nil
local counted = {}

local function isSecret(v) return ns.isSecret and ns.isSecret(v) end
local function safe(v) if v ~= nil and not isSecret(v) then return v end end

local function today() return date("%Y-%m-%d") end

local function entry()
    if not me then
        local n, r = UnitFullName("player")
        me = (safe(n) or "?") .. "-" .. (safe(r) or (GetRealmName and GetRealmName()) or "")
    end
    store[me] = store[me] or { total = 0, items = {}, mobs = {}, day = today(), dayN = 0 }
    local e = store[me]
    if e.day ~= today() then e.day, e.dayN = today(), 0 end
    return e
end

local function isSkinSpell(name)
    if type(name) ~= "string" then return false end
    for _, w in ipairs(WORDS) do if name:find(w, 1, true) then return true end end
    return false
end

local function fmt(n)
    n = tostring(n or 0)
    return (n:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", ""))
end

---------------------------------------------------------------------------
-- Zählen
---------------------------------------------------------------------------
local function onLoot()
    if GetTime() - lastSkin > 6 then return end
    lastSkin = 0
    local e = entry()
    -- gleiche Leiche nicht doppelt (Beute schließt/öffnet sich bei vollen Taschen)
    local guid
    if GetLootSourceInfo then
        local ok, g = pcall(GetLootSourceInfo, 1)
        guid = ok and safe(g) or nil
    end
    guid = guid or lastTarget
    if guid then
        if counted[guid] then return end
        counted[guid] = true
    end
    local any = false
    for slot = 1, (GetNumLootItems and GetNumLootItems() or 0) do
        local ok, _, name, qty = pcall(GetLootSlotInfo, slot)
        name, qty = ok and safe(name), ok and safe(qty)
        if type(name) == "string" and name ~= "" then
            any = true
            e.items[name] = (e.items[name] or 0) + (tonumber(qty) or 1)
        end
    end
    if not any then return end
    e.total = e.total + 1
    e.dayN = e.dayN + 1
    if mod.targetName then e.mobs[mod.targetName] = (e.mobs[mod.targetName] or 0) + 1 end
    if mod.Refresh then mod:Refresh() end
end

---------------------------------------------------------------------------
-- Anzeige im Berufefenster
---------------------------------------------------------------------------
local line, hover

local function sorted(t, max)
    local arr = {}
    for k, v in pairs(t or {}) do arr[#arr + 1] = { k, v } end
    table.sort(arr, function(a, b) return a[2] > b[2] end)
    if max then for i = #arr, max + 1, -1 do arr[i] = nil end end
    return arr
end

-- Ben 10.12.: Forever hat ein eigenes Berufefenster „ProfessionsFrame“ (kein
-- ProfessionsBookFrame/PrimaryProfessionN) → dort den Balken mit „Kürschnerei“ suchen
local function textOf(obj)
    for _, r in ipairs({ obj:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "FontString" then
            local t = r:GetText()
            -- Balkentext sieht aus wie „Kürschnerei 300/300“
            if type(t) == "string" and not isSecret(t) and isSkinSpell(t) and t:find("%d+%s*/%s*%d+") then return true end
        end
    end
end
-- Ben 10.12.: in Forever ist der Balken kein StatusBar – gesucht wird das Textfeld
-- „Kürschnerei 300/300“, der Balken ist dessen Elternrahmen
local function findSkinBar(f, depth)
    if not f or depth > 8 then return end
    for _, c in ipairs({ f:GetChildren() }) do
        if textOf(c) then return c:GetParent() or c end
        local hit = findSkinBar(c, depth + 1)
        if hit then return hit end
    end
end
local function foreverBar()
    local pf = _G.ProfessionsFrame
    if not (pf and pf:IsShown()) then return end
    local ok, bar = pcall(findSkinBar, pf, 0)
    if ok and bar then
        local holder = bar:GetParent() or pf
        holder.mhBar = bar
        return holder, 0
    end
end

local function skinningButton()
    local fb, fi = foreverBar()
    if fb then return fb, fi end
    if not GetProfessions then return end
    local p1, p2 = GetProfessions()
    for i, idx in ipairs({ p1 or false, p2 or false }) do
        if idx then
            local ok, name, _, _, _, _, _, skillLine = pcall(GetProfessionInfo, idx)
            -- Ben 01.12.: Zeile fehlte – Forever meldet ggf. eine andere Fertigkeits-ID,
            -- darum auch nach dem Namen gehen
            if ok and (skillLine == SKINNING_LINE or (type(name) == "string" and isSkinSpell(name))) then
                return _G["PrimaryProfession" .. i], i
            end
        end
    end
end

local function showTip(self)
    local e = entry()
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Kürschner-Tagebuch", 1, 0.82, 0)
    GameTooltip:AddDoubleLine("Tiere gehäutet", fmt(e.total), 1, 1, 1, 1, 1, 1)
    GameTooltip:AddDoubleLine("davon heute", fmt(e.dayN), 0.8, 0.8, 0.8, 1, 1, 1)
    local items = sorted(e.items, 12)
    if #items > 0 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Ausbeute", 1, 0.82, 0)
        for _, it in ipairs(items) do GameTooltip:AddDoubleLine(it[1], fmt(it[2]), 1, 1, 1, 1, 1, 1) end
    end
    local mobs = sorted(e.mobs, 6)
    if #mobs > 0 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Am häufigsten", 1, 0.82, 0)
        for _, m in ipairs(mobs) do GameTooltip:AddDoubleLine(m[1], fmt(m[2]), 0.8, 0.8, 0.8, 1, 1, 1) end
    end
    GameTooltip:Show()
end

function mod:Refresh()
    local b = skinningButton()
    local bar = b and (b.mhBar or b.statusBar or b.StatusBar or b.rank)
    if not b then
        if line then line:Hide(); hover:Hide() end
        return
    end
    if not line then
        line = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        hover = CreateFrame("Frame", nil, b)
        hover:SetScript("OnEnter", showTip)
        hover:SetScript("OnLeave", GameTooltip_Hide)
    end
    if line:GetParent() ~= b then line:SetParent(b); hover:SetParent(b) end
    line:ClearAllPoints()
    if bar then line:SetPoint("TOP", bar, "BOTTOM", 0, b.mhBar and -6 or -10)
    else line:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -20, 14) end
    local e = entry()
    local top = sorted(e.items, 3)
    local parts = {}
    for _, it in ipairs(top) do parts[#parts + 1] = ("%s |cffffffff%s|r"):format(it[1], fmt(it[2])) end
    line:SetText(("|cffd8b26e%s Tiere gehäutet|r  ·  heute %s%s"):format(fmt(e.total), fmt(e.dayN),
        #parts > 0 and ("\n|cffaaaaaa" .. table.concat(parts, "  ·  ") .. "|r") or ""))
    line:SetJustifyH("CENTER")
    line:Show()
    hover:ClearAllPoints()
    hover:SetAllPoints(line)
    hover:Show()
end

local function hookBook()
    -- Ben 10.12.: Forevers eigenes Berufefenster
    local pf = _G.ProfessionsFrame
    if pf and not mod.hookedPF then
        mod.hookedPF = true
        pf:HookScript("OnShow", ns.Timed("SkinLog Hook OnShow Z.200", function()
            pcall(mod.Refresh, mod)
            C_Timer.After(0.2, function() pcall(mod.Refresh, mod) end)
        end))
        pf:HookScript("OnHide", function() if line then line:Hide(); hover:Hide() end end)
        mod.hooked = true
        if pf:IsShown() then C_Timer.After(0.2, function() pcall(mod.Refresh, mod) end) end
    end
    if mod.hookedBook or not _G.ProfessionsBookFrame then return end
    mod.hookedBook = true
    mod.hooked = true
    if _G.ProfessionsBookFrame_Update then
        hooksecurefunc("ProfessionsBookFrame_Update", function() pcall(mod.Refresh, mod) end)
    end
    _G.ProfessionsBookFrame:HookScript("OnShow", function() pcall(mod.Refresh, mod) end)
end

-- /mh kürschner: was das Tagebuch sieht
function mod:Diag()
    local b, i = skinningButton()
    local e = entry()
    ns.Print(("Kürschner-Tagebuch: Beruf gefunden: %s · Fenster: %s · Zeile: %s · gehäutet: %d"):format(
        b and ("ja (Platz " .. i .. ")") or "|cffff5555nein|r",
        (_G.ProfessionsBookFrame and "Blizzard") or (_G.ProfessionsFrame and "Forever") or "nicht geladen",
        (line and line:IsShown()) and "sichtbar" or "aus", e.total or 0))
    if GetProfessions then
        local p1, p2 = GetProfessions()
        for _, idx in ipairs({ p1 or false, p2 or false }) do
            if idx then
                local ok, name, _, _, _, _, _, sl = pcall(GetProfessionInfo, idx)
                print("   ", ok and name or "?", "Fertigkeit", ok and sl or "?")
            end
        end
    end
end

function mod:OnEnable()
    ns.db.skinLog = ns.db.skinLog or {}
    store = ns.db.skinLog
    local ev = CreateFrame("Frame")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:RegisterEvent("LOOT_OPENED")
    ev:RegisterEvent("ADDON_LOADED")
    ev:SetScript("OnEvent", ns.Timed("SkinLog OnEvent Z.243", function(_, event, a1, _, a3)
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            local name
            if a3 and C_Spell and C_Spell.GetSpellName then
                local ok, n = pcall(C_Spell.GetSpellName, a3)
                name = ok and safe(n)
            end
            if isSkinSpell(name) then
                lastSkin = GetTime()
                local okG, g = pcall(UnitGUID, "target")
                lastTarget = okG and safe(g) or nil
                local okN, n = pcall(UnitName, "target")
                mod.targetName = okN and safe(n) or nil
            end
        elseif event == "LOOT_OPENED" then
            pcall(onLoot)
        elseif event == "ADDON_LOADED" then
            -- Ben 10.12.: Forevers Berufefenster lädt erst beim ersten K – bei jedem
            -- geladenen Addon nachsehen, damit schon das erste Öffnen erwischt wird
            hookBook()
        end
    end))
    hookBook()
    -- falls das Berufefenster anders heißt/später lädt: bis es da ist, nachsehen
    local tk
    tk = C_Timer.NewTicker(2, ns.Timed("SkinLog Ticker Z.268", function()
        hookBook()
        if mod.hooked and tk then tk:Cancel() end
    end))
end
