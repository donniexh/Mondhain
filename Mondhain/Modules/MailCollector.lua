-- Mondhain – Post-Sammler (Ben 02.12.)
--
-- Am Posteingang: alle Anhänge aller Briefe nach Gegenstand zusammengezählt,
-- mit den Taschenplätzen, die sie brauchen. Statt Brief für Brief:
--   • Zeile anklicken   → diesen Gegenstand aus allen Briefen holen
--   • Stapel auffüllen  → nur, was komplett auf angefangene Stapel passt
--                         (kostet keinen freien Platz)
--   • Alles holen, bis die Tasche voll ist → sortenweise, Stapelbares zuerst
--   • Gold holen
-- Briefe mit Nachnahme werden nie angefasst. Leere Briefe ohne Text werden gelöscht.

local _, ns = ...
local mod = ns.NewModule("MailCollector")
ns.MailCollector = mod

local ROWS, ROW_H = 11, 30
local W = 360
-- Reiter (Ben 02.12.): gewählte Sorte nach oben, Rest darunter
-- Handwerkswaren (classID 7): 1 Teile, 5 Stoff, 6 Leder, 7 Metall & Stein, 9 Kräuter
local TABS = {
    { key = "alle", label = "Alle" },
    { key = "leder", label = "Leder", sub = { [6] = true }, words = { "leder", "balg", "haut", "schuppe" } },
    { key = "kraut", label = "Kräuter", sub = { [9] = true }, words = { "kraut", "blüte", "blatt", "wurzel" } },
    { key = "erz", label = "Erz", sub = { [7] = true }, words = { "erz", "barren", "stein" } },
    { key = "stoff", label = "Stoff", sub = { [5] = true }, words = { "stoff", "seide", "leinen", "wolle", "magiestoff" } },
    { key = "teile", label = "Bauteile", sub = { [1] = true, [2] = true, [10] = true }, words = { "teil", "röhre", "zahnrad", "pulver", "bolzen" } },
}
local tab = "alle"
local function category(id, name)
    local classID, subID
    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, _, _, c, sc = C_Item.GetItemInfoInstant(id)
        classID, subID = c, sc
    end
    for _, t in ipairs(TABS) do
        if t.sub then
            if classID == 7 and subID and t.sub[subID] then return t.key end
        end
    end
    local n = type(name) == "string" and name:lower() or ""
    for _, t in ipairs(TABS) do
        for _, w in ipairs(t.words or {}) do if n:find(w, 1, true) then return t.key end end
    end
end
local win, rows = nil, {}
local list, scroll = {}, 0
local job          -- { mode = "item"|"fill"|"all"|"gold", id = itemID }
local waitUntil = 0
local lastTake

local function isSecret(v) return ns.isSecret and ns.isSecret(v) end
local function maxStack(id)
    local m = C_Item and C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(id)
    if not m then m = select(8, ns.GetItemInfo(id)) end
    return tonumber(m) or 1
end

---------------------------------------------------------------------------
-- Taschen: freie Plätze und Platz auf angefangenen Stapeln
---------------------------------------------------------------------------
local function bags()
    local free, room = 0, {}
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local nFree, family = C_Container.GetContainerNumFreeSlots(bag)
        if (family or 0) == 0 then free = free + (nFree or 0) end
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID then
                local m = maxStack(info.itemID)
                if m > 1 and (info.stackCount or 1) < m then
                    room[info.itemID] = (room[info.itemID] or 0) + (m - info.stackCount)
                end
            end
        end
    end
    return free, room
end

---------------------------------------------------------------------------
-- Post zusammenzählen
---------------------------------------------------------------------------
local function scan()
    local items, n, gold = {}, GetInboxNumItems and GetInboxNumItems() or 0, 0
    for i = 1, n do
        local _, _, _, _, money, cod, _, itemCount = GetInboxHeaderInfo(i)
        if (cod or 0) == 0 then
            gold = gold + (money or 0)
            for a = 1, (ATTACHMENTS_MAX_RECEIVE or 16) do
                local name, id, tex, count, quality = GetInboxItem(i, a)
                if name and id then
                    local e = items[id]
                    if not e then
                        e = { id = id, name = name, tex = tex, quality = quality or 1, count = 0, mails = {}, parts = 0 }
                        items[id] = e
                    end
                    e.count = e.count + (count or 1)
                    e.parts = e.parts + 1
                    e.mails[i] = true
                end
            end
        end
    end
    local free, room = bags()
    local out = {}
    for _, e in pairs(items) do
        e.max = maxStack(e.id)
        e.inBag = room[e.id] and room[e.id] > 0
        local rest = math.max(0, e.count - (room[e.id] or 0))
        e.slots = (e.max > 1) and math.ceil(rest / e.max) or e.count
        local nm = 0
        for _ in pairs(e.mails) do nm = nm + 1 end
        e.nmail = nm
        out[#out + 1] = e
    end
    -- passt ohne Platz zuerst, dann wenig Plätze, Nicht-Stapelbares hinten
    for _, e in ipairs(out) do e.cat = category(e.id, e.name) end
    table.sort(out, function(a, b)
        if tab ~= "alle" then
            local ta, tb = (a.cat == tab) and 0 or 1, (b.cat == tab) and 0 or 1
            if ta ~= tb then return ta < tb end
        end
        local na, nb = (a.max <= 1) and 1 or 0, (b.max <= 1) and 1 or 0
        if na ~= nb then return na < nb end
        if a.slots ~= b.slots then return a.slots < b.slots end
        return a.name < b.name
    end)
    return out, n, gold, free
end

---------------------------------------------------------------------------
-- Einsammeln – immer ein Anhang pro Schritt, dann aufs Postfach warten
---------------------------------------------------------------------------
local function say(m) if win then win.status:SetText(m) end end

local function fits(id, count, free, room)
    if (room[id] or 0) >= count then return true, false end      -- passt auf Stapel
    return free > 0, true                                         -- braucht neuen Platz
end

local function nextStep()
    if not job then return end
    local free, room = bags()
    local n = GetInboxNumItems() or 0
    if job.mode == "gold" then
        for i = 1, n do
            local _, _, _, _, money, cod = GetInboxHeaderInfo(i)
            if (money or 0) > 0 and (cod or 0) == 0 then
                TakeInboxMoney(i)
                return true
            end
        end
        return false
    end
    -- Kandidaten in Reihenfolge
    local best
    for i = 1, n do
        local _, _, _, _, _, cod = GetInboxHeaderInfo(i)
        if (cod or 0) == 0 then
            for a = 1, (ATTACHMENTS_MAX_RECEIVE or 16) do
                local name, id, _, count = GetInboxItem(i, a)
                if name and id then
                    local ok, newSlot = fits(id, count or 1, free, room)
                    local want = (job.mode == "item" and id == job.id and ok)
                        or (job.mode == "fill" and ok and not newSlot)
                        or (job.mode == "all" and ok)
                    if want then
                        -- „alles“: erst was auf Stapel passt, dann Stapelbares, dann der Rest
                        local rank = newSlot and ((maxStack(id) > 1) and 1 or 2) or 0
                        -- gewählter Reiter: diese Sorte zuerst holen
                        if tab ~= "alle" and category(id, name) ~= tab then rank = rank + 3 end
                        if not best or rank < best.rank then best = { i = i, a = a, rank = rank, id = id } end
                        if rank == 0 then break end
                    end
                end
            end
        end
        if best and best.rank == 0 then break end
    end
    if best then
        lastTake = best.id
        TakeInboxItem(best.i, best.a)
        return true
    end
    return false
end

local function cleanup()
    -- leere Briefe ohne Text löschen (rückwärts, damit sich nichts verschiebt)
    for i = (GetInboxNumItems() or 0), 1, -1 do
        local _, _, _, _, money, cod, _, itemCount = GetInboxHeaderInfo(i)
        if (itemCount or 0) == 0 and (money or 0) == 0 and (cod or 0) == 0 then
            local text = GetInboxText and GetInboxText(i)
            if not text or text == "" then
                if DeleteInboxItem then DeleteInboxItem(i) end
                return true                -- einer pro Schritt
            end
        end
    end
    return false
end

local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", ns.Timed("MailCollector OnUpdate Z.204", function(self)
    if GetTime() < waitUntil then return end
    if not job then self:Hide() return end
    waitUntil = GetTime() + 0.45
    local ok = nextStep()
    if not ok then
        if job.cleanup ~= false and cleanup() then return end
        local done = job
        job = nil
        self:Hide()
        local free = bags()
        if done.mode == "gold" then say("|cffffd100Gold eingesammelt.|r")
        elseif free == 0 then say("|cffff9933Tasche voll – Rest bleibt in der Post.|r")
        else say("|cff33ff33Fertig.|r") end
        mod.Refresh()
        return
    end
    say("|cffaaaaaasammle …|r")
end))

local function start(mode, id)
    if not (MailFrame and MailFrame:IsShown()) then return end
    job = { mode = mode, id = id }
    waitUntil = 0
    driver:Show()
end
mod.Start = start

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local function money(c)
    if GetCoinTextureString then return GetCoinTextureString(c) end
    return math.floor(c / 10000) .. "g"
end

local function slotText(n) return n == 1 and "Platz" or "Plätze" end

function mod.Refresh()
    if not (win and win:IsShown()) then return end
    local n, gold, free
    list, n, gold, free = scan()
    win.top:SetText(("%d Briefe · %s"):format(n, money(gold)))
    win.free:SetText(("Taschen: %s%d frei|r"):format(free > 0 and "|cff7fff7f" or "|cffff5555", free))
    local maxScroll = math.max(0, #list - ROWS)
    scroll = math.max(0, math.min(scroll, maxScroll))
    for r = 1, ROWS do
        local row, e = rows[r], list[r + scroll]
        if e then
            row.e = e
            row.icon:SetTexture(e.tex)
            local qc = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[e.quality]
            row.name:SetText(e.name)
            row.name:SetTextColor(qc and qc.r or 1, qc and qc.g or 1, qc and qc.b or 1)
            local sub = ("in %d %s"):format(e.nmail, e.nmail == 1 and "Brief" or "Briefen")
            if e.max <= 1 then sub = sub .. " · stapelt nicht"
            elseif e.inBag then sub = sub .. " · liegt schon in der Tasche" end
            row.sub:SetText(sub)
            row.count:SetText(e.count)
            if e.slots == 0 then row.slots:SetText("|cff7fff7f0 Plätze|r")
            elseif e.slots > free then row.slots:SetText(("|cffff5555%d %s|r"):format(e.slots, slotText(e.slots)))
            else row.slots:SetText(("|cffd8c8a0%d %s|r"):format(e.slots, slotText(e.slots))) end
            -- Zeilen der gewählten Sorte leicht hinterlegt
            row.mark:SetShown(tab ~= "alle" and e.cat == tab)
            row:Show()
        else
            row.e = nil
            row:Hide()
        end
    end
    -- Schieberegler
    win.bar:SetMinMaxValues(0, maxScroll)
    win.bar.lock = true
    win.bar:SetValue(scroll)
    win.bar.lock = nil
    win.bar:SetShown(maxScroll > 0)
    win.bar.thumb:SetHeight(math.max(24, win.bar:GetHeight() * ROWS / math.max(ROWS, #list)))
    for _, t in ipairs(win.tabs) do
        local on = t.key == tab
        t:SetBackdropBorderColor(on and 1 or 0.45, on and 0.75 or 0.35, on and 0.3 or 0.2, 1)
        t.label:SetTextColor(on and 1 or 0.8, on and 0.85 or 0.75, on and 0.4 or 0.6)
    end
    if #list == 0 then say(n > 0 and "keine Anhänge mehr – nur Briefe/Gold" or "Postfach leer") end
end

local function build()
    local PAD = 16
    local TOP_ROWS = 92
    win = CreateFrame("Frame", "MondhainPostSammler", MailFrame, "BackdropTemplate")
    win:SetSize(W, TOP_ROWS + ROWS * ROW_H + 92)
    win:SetFrameStrata(MailFrame:GetFrameStrata())
    win:EnableMouse(true)
    if ns.SkinPanel then ns.SkinPanel(win, 14) end

    -- Verschieben (Ben 03.12.): am Rand oder Titel ziehen, Lage bleibt gespeichert;
    -- Rechtsklick auf den Rand → zurück an den Standardplatz
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local l, t = self:GetLeft(), self:GetTop()
        if l and t then ns.db.mailCollectorPos = { l, t } end
        mod.Place()
    end)
    win:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then ns.db.mailCollectorPos = nil; mod.Place() end
    end)

    -- Schließen (Ben 03.12.): weg bis zum nächsten Öffnen des Briefkastens,
    -- der Knopf „Post-Sammler“ am Briefkasten holt ihn zurück
    local x = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    x:SetPoint("TOPRIGHT", -4, -4)
    x:SetScript("OnClick", function() mod.closed = true; win:Hide(); mod.ShowReopen() end)
    x:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine("Post-Sammler schließen")
        GameTooltip:AddLine("Zurück über den Knopf „Post-Sammler“ am Briefkasten.", 1, 1, 1, true)
        GameTooltip:AddLine("Verschieben: Fenster am Rand ziehen. Rechtsklick auf den Rand: Standardplatz.", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    x:SetScript("OnLeave", GameTooltip_Hide)
    win.close = x

    win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    win.title:SetPoint("TOPLEFT", PAD, -14)
    win.title:SetText("Post-Sammler")
    if ns.SkinTitle then ns.SkinTitle(win, win.title) end
    win.top = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    win.top:SetPoint("TOPLEFT", PAD, -42)
    win.free = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    win.free:SetPoint("TOPRIGHT", -PAD, -42)
    win.top:SetWidth(W - 2 * PAD - 110); win.top:SetJustifyH("LEFT"); win.top:SetWordWrap(false)

    -- Reiter
    win.tabs = {}
    local tw = math.floor((W - 2 * PAD - (#TABS - 1) * 4) / #TABS)
    for k, t in ipairs(TABS) do
        local b = CreateFrame("Button", nil, win, "BackdropTemplate")
        b:SetSize(tw, 20)
        b:SetPoint("TOPLEFT", PAD + (k - 1) * (tw + 4), -60)
        b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        b:SetBackdropColor(0.08, 0.06, 0.04, 0.95)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        b.label:SetPoint("CENTER")
        b.label:SetText(t.label)
        b:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
        b:GetHighlightTexture():SetVertexColor(1, 0.8, 0.4, 0.12)
        b.key = t.key
        b:SetScript("OnClick", function() tab = t.key; scroll = 0; mod.Refresh() end)
        win.tabs[k] = b
    end

    -- Liste
    local rowW = W - 2 * PAD - 14
    for r = 1, ROWS do
        local row = CreateFrame("Button", nil, win)
        row:SetSize(rowW, ROW_H - 2)
        row:SetPoint("TOPLEFT", PAD, -TOP_ROWS - (r - 1) * ROW_H)
        row:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
        row:GetHighlightTexture():SetVertexColor(1, 0.8, 0.4, 0.12)
        row.mark = row:CreateTexture(nil, "BACKGROUND")
        row.mark:SetAllPoints()
        row.mark:SetColorTexture(1, 0.75, 0.3, 0.08)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(24, 24)
        row.icon:SetPoint("LEFT", 2, 0)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 6, 1)
        row.name:SetWidth(rowW - 130); row.name:SetJustifyH("LEFT"); row.name:SetWordWrap(false)
        row.sub = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        row.sub:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -1)
        row.sub:SetWidth(rowW - 130); row.sub:SetJustifyH("LEFT"); row.sub:SetWordWrap(false)
        row.count = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.count:SetPoint("RIGHT", -62, 0)
        row.slots = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.slots:SetPoint("RIGHT", -2, 0)
        row:SetScript("OnClick", function(self)
            if self.e then start("item", self.e.id) end
        end)
        row:SetScript("OnEnter", function(self)
            if not self.e then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.e.id) else GameTooltip:AddLine(self.e.name) end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Klick: aus allen Briefen holen", 0.5, 1, 0.5)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", GameTooltip_Hide)
        rows[r] = row
    end

    -- Schieberegler rechts
    local bar = CreateFrame("Slider", nil, win, "BackdropTemplate")
    bar:SetOrientation("VERTICAL")
    bar:SetWidth(8)
    bar:SetPoint("TOPRIGHT", -PAD + 2, -TOP_ROWS)
    bar:SetHeight(ROWS * ROW_H - 2)
    bar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
    bar:SetBackdropColor(0, 0, 0, 0.45)
    bar.thumb = bar:CreateTexture(nil, "OVERLAY")
    bar.thumb:SetColorTexture(1, 0.7, 0.3, 0.85)
    bar.thumb:SetWidth(8)
    bar:SetThumbTexture(bar.thumb)
    bar:SetValueStep(1)
    bar:SetObeyStepOnDrag(true)
    bar:SetScript("OnValueChanged", ns.Timed("MailCollector OnValueChanged Z.411", function(self, v)
        if self.lock then return end
        scroll = math.floor(v + 0.5)
        mod.Refresh()
    end))
    win.bar = bar
    win:EnableMouseWheel(true)
    win:SetScript("OnMouseWheel", function(_, d) scroll = scroll - d; mod.Refresh() end)

    -- Knöpfe (zweizeilig, passen in die Breite)
    local function btn(text, sub, x, w, fn, tip)
        local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
        b:SetSize(w, 40)
        b:SetPoint("BOTTOMLEFT", x, 30)
        b:SetText(text)
        local fs = b:GetFontString()
        if sub then
            fs:ClearAllPoints(); fs:SetPoint("TOP", 0, -6)
            b.subText = b:CreateFontString(nil, "OVERLAY")
            b.subText:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 9, "")
            b.subText:SetTextColor(0.75, 0.7, 0.6)
            b.subText:SetPoint("BOTTOM", 0, 6)
            b.subText:SetWidth(w - 8)
            b.subText:SetWordWrap(false)
            b.subText:SetText(sub)
        end
        if ns.SkinTextButton then ns.SkinTextButton(b) end
        b:SetScript("OnClick", fn)
        if tip then
            b:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(text)
                GameTooltip:AddLine(tip, 1, 1, 1, true); GameTooltip:Show()
            end)
            b:SetScript("OnLeave", GameTooltip_Hide)
        end
        return b
    end
    local bw = math.floor((W - 2 * PAD - 12) * 0.36)
    local gw = W - 2 * PAD - 12 - 2 * bw
    btn("Stapel auffüllen", "kein freier Platz nötig", PAD, bw, function() start("fill") end,
        "Holt nur Anhänge, die komplett auf Stapel passen, die schon in deinen Taschen liegen. Kein freier Platz wird belegt.")
    btn("Alles holen", "bis die Tasche voll ist", PAD + bw + 6, bw, function() start("all") end,
        "Holt Sorte für Sorte – zuerst, was auf vorhandene Stapel passt, dann Stapelbares, zuletzt was nicht stapelt. Hört auf, wenn die Taschen voll sind.")
    btn("Gold holen", nil, PAD + 2 * bw + 12, gw, function() start("gold") end)

    win.status = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    win.status:SetPoint("BOTTOMLEFT", PAD, 12)
    win.status:SetWidth(W - 2 * PAD); win.status:SetJustifyH("LEFT")
    win:SetScript("OnShow", function() say(""); mod.Refresh() end)
end

-- Lage: selbst verschoben → dort; sonst rechts neben dem Briefkasten, und solange
-- ein Brief offen ist, rechts neben dem Brief (dann bleiben „Zurücksenden“ & Co. frei)
function mod.Place()
    if not win then return end
    win:ClearAllPoints()
    local p = ns.db.mailCollectorPos
    if type(p) == "table" and p[1] and p[2] then
        win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2])
    elseif OpenMailFrame and OpenMailFrame:IsShown() then
        win:SetPoint("TOPLEFT", OpenMailFrame, "TOPRIGHT", 8, 0)
    else
        win:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 8, 0)
    end
end

local reopen
function mod.ShowReopen()
    if not reopen then
        reopen = CreateFrame("Button", nil, MailFrame, "UIPanelButtonTemplate")
        reopen:SetSize(110, 22)
        reopen:SetText("Post-Sammler")
        if ns.SkinTextButton then ns.SkinTextButton(reopen) end
        reopen:SetScript("OnClick", function()
            mod.closed = false
            reopen:Hide()
            if win then mod.Place(); win:Show() end
        end)
    end
    reopen:ClearAllPoints()
    reopen:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 8, 0)
    if OpenMailFrame and OpenMailFrame:IsShown() then reopen:SetPoint("TOPLEFT", OpenMailFrame, "TOPRIGHT", 8, 0) end
    reopen:SetShown(InboxFrame and InboxFrame:IsShown() and ns.db.mailCollector ~= false and true or false)
end

local function showForInbox()
    if not MailFrame then return end
    if not win then build() end
    local inbox = InboxFrame and InboxFrame:IsShown()
    if mod.closed then
        win:Hide()
        mod.ShowReopen()
        return
    end
    if reopen then reopen:Hide() end
    mod.Place()
    win:SetShown(ns.db.mailCollector ~= false and inbox and true or false)
    if win:IsShown() then mod.Refresh() end
end
mod.ShowForInbox = showForInbox

function mod:OnEnable()
    ns.RegisterEvent("MAIL_SHOW", function() C_Timer.After(0.2, showForInbox) end)
    ns.RegisterEvent("MAIL_INBOX_UPDATE", function()
        waitUntil = math.min(waitUntil, GetTime() + 0.15)     -- Antwort da → bald weiter
        if win and win:IsShown() then mod.Refresh() end
    end)
    ns.RegisterEvent("BAG_UPDATE_DELAYED", function() if win and win:IsShown() and not job then mod.Refresh() end end)
    ns.RegisterEvent("MAIL_CLOSED", function()
        job = nil; driver:Hide(); mod.closed = false
        if win then win:Hide() end
        if reopen then reopen:Hide() end
    end)
    ns.RegisterEvent("UI_ERROR_MESSAGE", function(_, _, msg)
        if job and (msg == ERR_INV_FULL or msg == ERR_ITEM_MAX_COUNT) then
            job = nil; driver:Hide()
            say("|cffff9933Tasche voll – Rest bleibt in der Post.|r")
        end
    end)
    if InboxFrame then
        InboxFrame:HookScript("OnShow", showForInbox)
        InboxFrame:HookScript("OnHide", ns.Timed("MailCollector Hook OnHide Z.532", function()
            if win then win:Hide() end
            if reopen then reopen:Hide() end
        end))
    end
    -- Brief geöffnet/geschlossen → Platz machen
    if OpenMailFrame then
        local function move()
            if win and win:IsShown() then mod.Place() end
            if reopen and reopen:IsShown() then mod.ShowReopen() end
        end
        OpenMailFrame:HookScript("OnShow", move)
        OpenMailFrame:HookScript("OnHide", move)
    end
end
