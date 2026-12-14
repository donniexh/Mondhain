-- Mondhain – Schlafsack-Uhr (Ben 28.11.)
--
-- Der Schlafsack gibt „Ausruhen“ (Zauber 1331671); solange der da ist, wächst
-- „Gut erholt“ (Zauber 429959) jede Minute um 1 %, höchstens 3 %. Dieses Fenster
-- zählt die Restzeit bis zum vollen Stapel herunter und meldet sich, wenn
-- er voll ist (Ansage stimme\schlafsack.ogg, sonst Warnton).

local _, ns = ...
local mod = ns.NewModule("RestTimer")
ns.RestTimer = mod

local STACK_ID = 429959
local REST_ID = 1331671
local MAX, PER = 3, 60
local WHITE = "Interface\\Buttons\\WHITE8x8"

local db, f
local stacks, changedAt, doneAt = nil, nil, nil

local function isSecret(v) return ns.isSecret and ns.isSecret(v) end

-- Ben 02.12.: „voll“ erst, wenn „Gut erholt“ während des Liegens auch
-- aufgefrischt wurde – grundsätzlich, egal wie viel Restlaufzeit noch war.
-- Gemerkt wird, wann das Ablaufdatum des Buffs zuletzt nach vorne gesprungen ist.
local function readExp()
    local fn = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
    if not fn then return nil end
    local ok, d = pcall(fn, STACK_ID)
    if not ok or not d then return nil end
    local exp = d.expirationTime
    if isSecret(exp) or type(exp) ~= "number" or exp <= 0 then return nil end
    return exp
end
local lastExp, refreshedAt, maxAt

-- Stapel von „Gut erholt“ (nil = nicht lesbar)
local function readStacks()
    local fn = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
    if fn then
        local ok, d = pcall(fn, STACK_ID)
        if ok then
            if not d then return 0 end
            local n = d.applications
            if isSecret(n) then return nil end
            if n and n > 1 then return math.min(MAX, n) end
            -- Forever zählt die Prozente als Wert statt als Stapel
            local pts = d.points
            if type(pts) == "table" and not isSecret(pts) then
                for _, v in ipairs(pts) do
                    if type(v) == "number" and not isSecret(v) and v >= 1 and v <= MAX then return math.floor(v) end
                end
            end
            if C_TooltipInfo and C_TooltipInfo.GetUnitBuffByAuraInstanceID and d.auraInstanceID then
                local ok2, tip = pcall(C_TooltipInfo.GetUnitBuffByAuraInstanceID, "player", d.auraInstanceID)
                if ok2 and tip and tip.lines then
                    for _, l in ipairs(tip.lines) do
                        local pct = type(l.leftText) == "string" and not isSecret(l.leftText) and l.leftText:match("(%d+)%s*%%")
                        if pct then return math.min(MAX, tonumber(pct)) end
                    end
                end
            end
            return 1
        end
    end
    return nil
end

local function restedName()
    return db.buffName or "Ausruhen"
end

-- liegt „Ausruhen“ (Schlafsack) an?
local function hasRested()
    local byId = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
    if byId then
        local ok, d = pcall(byId, REST_ID)
        if ok and d then return true end
    end
    local want = restedName()
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local ok, d = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", want, "HELPFUL")
        if ok and d and not isSecret(d) then return true end
        if ok and not d then return false end
    end
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, d = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            if not ok or not d then break end
            if not isSecret(d.name) and d.name == want then return true end
        end
    end
    return false
end

local function fmt(s)
    s = math.max(0, math.floor(s + 0.5))
    return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end

local function build()
    f = CreateFrame("Frame", "MondhainRestTimer", UIParent, "BackdropTemplate")
    f:SetSize(210, 100)   -- Ben 02.12.: mehr Luft (war 200×74, zu gedrängt)
    f:SetFrameStrata("MEDIUM")
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(0.04, 0.04, 0.04, 0.88)
    f:SetBackdropBorderColor(0, 0, 0, 1)
    if ns.WoodFrame then ns.WoodFrame(f, 12) end
    local p = db.point
    f:SetPoint(p[1], UIParent, p[3], p[4], p[5])
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("TOP", 0, -12)
    f.title:SetText("Schlafsack")
    f.time = f:CreateFontString(nil, "OVERLAY")
    f.time:SetFont(STANDARD_TEXT_FONT, 24, "OUTLINE")
    f.time:SetPoint("TOP", f.title, "BOTTOM", 0, -8)
    f.sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.sub:SetPoint("TOP", f.time, "BOTTOM", 0, -6)
    f.bar = CreateFrame("StatusBar", nil, f)
    f.bar:SetStatusBarTexture(WHITE)
    f.bar:SetStatusBarColor(1, 0.49, 0.04, 0.9)
    f.bar:SetPoint("BOTTOMLEFT", 12, 12)
    f.bar:SetPoint("BOTTOMRIGHT", -12, 12)
    f.bar:SetHeight(5)
    f.bar:SetMinMaxValues(0, MAX * PER)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", 2, 2)
    close:SetScript("OnClick", function() mod.hiddenUntilGone = true; f:Hide() end)
    if ns.MakeMovable then ns.MakeMovable(f, db, "Schlafsack-Uhr") end
    f:Hide()
end

local function done()
    doneAt = GetTime()
    if ns.Tracker and ns.Tracker.Speak then
        ns.Tracker:Speak({ id = "schlafsack", name = "Schlafsack voll" }, true)
    elseif PlaySound and SOUNDKIT then
        pcall(PlaySound, SOUNDKIT.READY_CHECK or SOUNDKIT.RAID_WARNING, "Master")
    end
end

local function tick()
    if not f or db.enabled == false then if f then f:Hide() end return end
    local editing = ns.db.locked == false
    local now = GetTime()
    local rested = hasRested()
    local n = readStacks()
    if not rested and not editing then
        stacks, changedAt, mod.hiddenUntilGone = nil, nil, nil
        lastExp, refreshedAt, maxAt = nil, nil, nil
        if doneAt and now - doneAt < 6 then return end
        doneAt = nil
        f:Hide()
        return
    end
    local exp = readExp()
    if exp and lastExp and exp > lastExp + 5 then refreshedAt = now end
    if exp then lastExp = exp end
    if n ~= nil and n ~= stacks then stacks, changedAt = n, now end
    if changedAt == nil then changedAt = now end
    local have = stacks or 0
    if have >= MAX then maxAt = maxAt or now else maxAt = nil end
    -- voll = 3 Stapel UND seit Erreichen der 3 (oder im selben Moment) aufgefrischt;
    -- ist die Laufzeit nicht lesbar, reichen die Stapel
    local full = have >= MAX and (exp == nil or (refreshedAt ~= nil and refreshedAt >= maxAt - 2))
    if full and not doneAt then done() end
    local left = math.max(0, (MAX - have) * PER - (now - changedAt))
    if stacks == nil and left <= 0 and not doneAt then done() end   -- Stapel unlesbar: Uhr reicht
    if mod.hiddenUntilGone and not editing then f:Hide() return end
    if full or (stacks == nil and doneAt and left <= 0) then
        f.time:SetText("|cff7fff7fVoll!|r")
        f.bar:SetValue(MAX * PER)
        if doneAt and now - doneAt > 6 and not editing then f:Hide() return end
    elseif have >= MAX then
        -- 3 Stapel, aber Laufzeit noch nicht aufgefrischt: weiter liegen bleiben
        f.time:SetText("|cffffd100Frischt auf …|r")
        f.bar:SetValue(MAX * PER - 1)
    else
        f.time:SetText(fmt(left))
        f.bar:SetValue(MAX * PER - left)
    end
    f.sub:SetText(("Gut erholt: %d / %d"):format(have, MAX))
    if not f:IsShown() then f:Show() end
end

function mod:OnEnable()
    ns.db.restTimer = ns.db.restTimer or {}
    db = ns.db.restTimer
    if db.enabled == false then return end
    db.point = db.point or { "TOP", "UIParent", "TOP", 0, -140 }
    build()
    local acc = 0
    f.ticker = CreateFrame("Frame")
    f.ticker:SetScript("OnUpdate", ns.Timed("RestTimer OnUpdate Z.194", function(_, el)
        acc = acc + el
        if acc < 0.5 then return end
        acc = 0
        local ok, err = pcall(tick)
        if not ok and not mod.err then mod.err = true; ns.Print("Schlafsack-Uhr: " .. tostring(err)) end
    end))
end
