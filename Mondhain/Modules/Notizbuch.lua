-- Mondhain – Notizbuch (Ben 07.12., docs/Notizbuch.md)
-- Eigene Seiten im Spiel schreiben: links die Liste (Suche, anheften, ziehen
-- zum Umsortieren, Rechtsklick-Menü), rechts Titel + Text. Speichert beim Tippen
-- (kurz verzögert) und beim Schließen. Kontoweit, pro Seite „nur dieser Charakter“.
-- /notiz <Text> hängt eine Zeile mit Uhrzeit und Zone an „Schnellnotizen“,
-- /notiz allein öffnet das Buch. Tasten: Tastaturmenü → Mondhain.

local _, ns = ...
local mod = ns.NewModule("Notizbuch")
ns.Notizbuch = mod

local WHITE = "Interface\\Buttons\\WHITE8x8"
local ICON = "Interface\\Icons\\INV_Misc_Book_09"
local QUICK_TITLE = "Schnellnotizen"
local LIST_W, ROW_H, PAD = 170, 32, 12
local MIN_W, MIN_H = 440, 320

BINDING_HEADER_MONDHAIN = "Mondhain"
BINDING_NAME_MONDHAIN_NOTIZBUCH = "Notizbuch öffnen/schließen"
BINDING_NAME_MONDHAIN_SCHNELLNOTIZ = "Schnellnotiz schreiben"

local win, current, offset, query = nil, nil, 0, ""
local rows = {}

---------------------------------------------------------------------------
-- Daten (MondhainDB.notizbuch, kontoweit)
---------------------------------------------------------------------------
local function store()
    local db = ns.db or MondhainDB
    if not db then return nil end
    local s = db.notizbuch
    if not s then
        s = { pages = {}, nextId = 1 }
        db.notizbuch = s
    end
    s.pages = s.pages or {}
    s.nextId = s.nextId or (#s.pages + 1)
    return s
end

local function visible(p)
    return not p.char or p.char == ns.charKey
end

local function newPage(title, text)
    local s = store()
    local p = { id = s.nextId, title = title or "Neue Seite", text = text or "", changed = time() }
    s.nextId = s.nextId + 1
    table.insert(s.pages, 1, p)
    return p
end

local function quickPage()
    local s = store()
    for _, p in ipairs(s.pages) do
        if p.quick and visible(p) then return p end
    end
    local p = newPage(QUICK_TITLE, "")
    p.quick = true
    return p
end

local LOWER = { ["Ä"] = "ä", ["Ö"] = "ö", ["Ü"] = "ü" }
local function low(s)
    return (tostring(s or ""):lower():gsub("\195[\132\150\156]", LOWER))
end

-- Anzeige-Reihenfolge: angeheftete oben, sonst wie gespeichert; Suche filtert
local function shown()
    local s, out = store(), {}
    if not s then return out end
    local q = low(query)
    for pass = 1, 2 do
        for _, p in ipairs(s.pages) do
            if visible(p) and ((pass == 1) == (p.pinned == true)) then
                if q == "" or low(p.title):find(q, 1, true) or low(p.text):find(q, 1, true) then
                    out[#out + 1] = p
                end
            end
        end
    end
    return out
end

local function indexOf(p)
    for i, x in ipairs(store().pages) do if x == p then return i end end
end

---------------------------------------------------------------------------
-- Speichern
---------------------------------------------------------------------------
local saveToken = 0
local function saveNow()
    if not (win and current) then return end
    local t, x = win.title:GetText() or "", win.edit:GetText() or ""
    if t ~= current.title or x ~= current.text then
        current.title, current.text, current.changed = t, x, time()
        mod:RefreshList()
    end
end

local function saveSoon()
    saveToken = saveToken + 1
    local my = saveToken
    if C_Timer and C_Timer.After then
        C_Timer.After(0.8, function() if my == saveToken then saveNow() end end)
    else
        saveNow()
    end
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local function freeKeyboard()
    if not win then return end
    win.title:ClearFocus()
    win.edit:ClearFocus()
    win.search:ClearFocus()
end

local function inputBox(parent, multi)
    local e = CreateFrame("EditBox", nil, parent, multi and nil or "BackdropTemplate")
    e:SetAutoFocus(false)
    e:SetFontObject(multi and "ChatFontNormal" or "GameFontHighlight")
    if not multi then
        e:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        e:SetBackdropColor(0, 0, 0, 0.5)
        e:SetBackdropBorderColor(0.35, 0.28, 0.2, 1)
        e:SetTextInsets(6, 6, 0, 0)
        e:SetHeight(22)
    end
    -- Strg+A markiert alles (Strg+C/V/X kann die Box selbst)
    e:SetScript("OnKeyDown", function(self, key)
        if key == "A" and IsControlKeyDown() then self:HighlightText() end
    end)
    return e
end

function mod:SetCharOnly(on)
    if not current then return end
    current.char = on and ns.charKey or nil
    current.changed = time()
    self:ShowPage(current)
    self:RefreshList()
end

local function updateCharButton()
    if not (win and current) then return end
    local on = current.char ~= nil
    win.charBtn:SetText(on and "Nur dieser Charakter: |cff66ff66an|r" or "Nur dieser Charakter: |cff999999aus|r")
end

function mod:ShowPage(p)
    if not win then return end
    if current and current ~= p then saveNow() end
    current = p
    win.title:SetText(p and p.title or "")
    win.edit:SetText(p and p.text or "")
    win.edit:SetCursorPosition(0)
    win.scroll:SetVerticalScroll(0)
    local on = p ~= nil
    win.title:SetShown(on); win.scroll:SetShown(on); win.charBtn:SetShown(on)
    win.empty:SetShown(not on)
    updateCharButton()
    self:RefreshList()
end

local function layout()
    if not win then return end
    local w, h = win:GetSize()
    local listH = h - 44 - 26 - 40
    win.list:SetHeight(listH)
    local n = math.max(1, math.floor(listH / ROW_H))
    for i = 1, n do
        local r = rows[i]
        if not r then r = mod:MakeRow(i); rows[i] = r end
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", win.list, "TOPLEFT", 0, -(i - 1) * ROW_H)
        r:SetPoint("RIGHT", win.list, "RIGHT", 0, 0)
    end
    win.nRows = n
    local ew = w - PAD * 2 - LIST_W - 10 - 6
    win.edit:SetWidth(math.max(100, ew))
    mod:RefreshList()
end

-- Rechtsklick-Menü einer Seite
local function pageMenu(owner, p)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        mod:AskDelete(p)
        return
    end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle(p.title ~= "" and p.title or "(ohne Titel)")
        root:CreateButton(p.pinned and "Nicht mehr anheften" or "Oben anheften", function()
            p.pinned = not p.pinned or nil
            mod:RefreshList()
        end)
        root:CreateButton(p.char and "Für alle Charaktere" or "Nur dieser Charakter", function()
            if current ~= p then mod:ShowPage(p) end
            mod:SetCharOnly(not p.char)
        end)
        root:CreateDivider()
        root:CreateButton("|cffff6060Seite löschen …|r", function() mod:AskDelete(p) end)
    end)
end

StaticPopupDialogs["MONDHAIN_NOTIZ_LOESCHEN"] = {
    text = "Seite „%s“ wirklich löschen?\nDas lässt sich nicht rückgängig machen.",
    button1 = YES or "Ja", button2 = NO or "Nein",
    OnAccept = function(_, p) mod:Delete(p) end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

function mod:AskDelete(p)
    StaticPopup_Show("MONDHAIN_NOTIZ_LOESCHEN", p.title ~= "" and p.title or "(ohne Titel)", nil, p)
end

function mod:Delete(p)
    local i = indexOf(p)
    if i then table.remove(store().pages, i) end
    if current == p then
        current = nil
        local first = shown()[1]
        self:ShowPage(first)
    else
        self:RefreshList()
    end
end

-- Ziehen zum Umsortieren: Seite landet an der Stelle der Zielseite
local dragFrom
local function dropOn(target)
    local src = dragFrom
    dragFrom = nil
    if not (src and target and src ~= target) then return end
    local pages = store().pages
    local si = indexOf(src)
    table.remove(pages, si)
    local ti = indexOf(target)
    if si <= ti then ti = ti + 1 end       -- nach unten gezogen: dahinter
    table.insert(pages, ti, src)
    src.pinned = target.pinned
    mod:RefreshList()
end

function mod:MakeRow(i)
    local r = CreateFrame("Button", nil, win.list, "BackdropTemplate")
    r:SetHeight(ROW_H - 2)
    r:SetBackdrop({ bgFile = WHITE })
    r:SetBackdropColor(0, 0, 0, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:RegisterForDrag("LeftButton")
    r.pin = r:CreateTexture(nil, "ARTWORK")
    r.pin:SetTexture(WHITE)
    r.pin:SetPoint("TOPLEFT", 0, -3); r.pin:SetPoint("BOTTOMLEFT", 0, 3)
    r.pin:SetWidth(3)
    r.pin:SetVertexColor(1, 0.75, 0.2)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.name:SetPoint("TOPLEFT", 8, -3); r.name:SetPoint("RIGHT", -4, 0)
    r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
    r.info = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.info:SetPoint("BOTTOMLEFT", 8, 3); r.info:SetPoint("RIGHT", -4, 0)
    r.info:SetJustifyH("LEFT"); r.info:SetWordWrap(false)
    r:SetHighlightTexture(WHITE)
    r:GetHighlightTexture():SetVertexColor(1, 0.8, 0.4, 0.10)
    r:SetScript("OnClick", function(self, btn)
        if not self.page then return end
        if btn == "RightButton" then pageMenu(self, self.page) else mod:ShowPage(self.page) end
    end)
    r:SetScript("OnDragStart", function(self) dragFrom = self.page; SetCursor("ITEM_CURSOR") end)
    r:SetScript("OnDragStop", function()
        ResetCursor()
        for k = 1, (win.nRows or 0) do
            local o = rows[k]
            if o and o:IsShown() and o:IsMouseOver() then dropOn(o.page) return end
        end
        dragFrom = nil
    end)
    r:SetScript("OnMouseWheel", function(_, d) mod:Scroll(d) end)
    return r
end

function mod:Scroll(d)
    local list = shown()
    local maxOff = math.max(0, #list - (win.nRows or 1))
    offset = math.min(maxOff, math.max(0, offset - d))
    self:RefreshList()
end

function mod:RefreshList()
    if not (win and win:IsShown()) then return end
    local list = shown()
    local n = win.nRows or 0
    offset = math.min(offset, math.max(0, #list - n))
    for i = 1, n do
        local r, p = rows[i], list[i + offset]
        r.page = p
        if p then
            r.name:SetText(p.title ~= "" and p.title or "|cff888888(ohne Titel)|r")
            local info = date("%d.%m.%y %H:%M", p.changed or 0)
            if p.char then info = info .. "  · nur hier" end
            r.info:SetText(info)
            r.pin:SetShown(p.pinned == true)
            if p == current then r:SetBackdropColor(1, 0.75, 0.3, 0.14) else r:SetBackdropColor(0, 0, 0, 0) end
            r:Show()
        else
            r:Hide()
        end
    end
    win.count:SetText(#list == 0 and (query ~= "" and "nichts gefunden" or "noch leer") or "")
end

local function build()
    win = CreateFrame("Frame", "MondhainNotizbuch", UIParent, "BackdropTemplate")
    local s = store()
    local W = s.win or {}
    win:SetSize(W.w or 520, W.h or 440)
    win:SetPoint(unpack(W.point or { "CENTER", "UIParent", "CENTER", 0, 60 }))
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetResizable(true)
    if win.SetResizeBounds then win:SetResizeBounds(MIN_W, MIN_H, 1200, 900)
    elseif win.SetMinResize then win:SetMinResize(MIN_W, MIN_H) end
    win:RegisterForDrag("LeftButton")
    local function savePos()
        local p, _, rp, x, y = win:GetPoint()
        local st = store()
        st.win = st.win or {}
        st.win.point = { p, "UIParent", rp, x, y }
        st.win.w, st.win.h = win:GetSize()
    end
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); savePos() end)
    if ns.SkinPanel then ns.SkinPanel(win, 14) end
    tinsert(UISpecialFrames, "MondhainNotizbuch")

    local head = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    head:SetPoint("TOPLEFT", PAD + 2, -12)
    head:SetText("Notizbuch")
    if ns.SkinTitle then ns.SkinTitle(win, head) end

    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    -- links: Suche, Liste, + Neue Seite
    local search = inputBox(win)
    search:SetPoint("TOPLEFT", PAD, -44)
    search:SetWidth(LIST_W)
    search.hint = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    search.hint:SetPoint("LEFT", 6, 0)
    search.hint:SetText("Suchen …")
    search:SetScript("OnTextChanged", function(self)
        query = self:GetText() or ""
        self.hint:SetShown(query == "")
        offset = 0
        mod:RefreshList()
    end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    win.search = search

    local list = CreateFrame("Frame", nil, win)
    list:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 0, -6)
    list:SetWidth(LIST_W)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, d) mod:Scroll(d) end)
    win.list = list
    win.count = list:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    win.count:SetPoint("TOP", 0, -10)

    local add = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    add:SetSize(LIST_W, 24)
    add:SetPoint("BOTTOMLEFT", PAD, PAD)
    add:SetText("+ Neue Seite")
    if ns.SkinTextButton then ns.SkinTextButton(add) end
    add:SetScript("OnClick", function()
        saveNow()
        local p = newPage()
        query = ""; win.search:SetText("")
        offset = 0
        mod:ShowPage(p)
        win.title:SetFocus()
        win.title:HighlightText()
    end)

    local sep = win:CreateTexture(nil, "ARTWORK")
    sep:SetTexture(WHITE)
    sep:SetVertexColor(0.35, 0.28, 0.2, 0.8)
    sep:SetWidth(1)
    sep:SetPoint("TOPLEFT", search, "TOPRIGHT", 5, 0)
    sep:SetPoint("BOTTOM", win, "BOTTOM", 0, PAD)

    -- rechts: Titel, Text, Schalter
    local title = inputBox(win)
    title:SetPoint("TOPLEFT", search, "TOPRIGHT", 11, 0)
    title:SetPoint("RIGHT", win, "RIGHT", -PAD, 0)
    title:SetFontObject("GameFontNormal")
    title:SetMaxLetters(80)
    title:SetScript("OnTextChanged", function(_, user) if user then saveSoon() end end)
    title:SetScript("OnEnterPressed", function() win.edit:SetFocus() end)
    title:SetScript("OnTabPressed", function() win.edit:SetFocus() end)
    title:SetScript("OnEscapePressed", function() saveNow(); win:Hide() end)
    win.title = title

    local charBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    charBtn:SetHeight(24)
    charBtn:SetPoint("BOTTOMLEFT", sep, "BOTTOMRIGHT", 6, 0)
    charBtn:SetPoint("RIGHT", win, "RIGHT", -PAD, 0)
    if ns.SkinTextButton then ns.SkinTextButton(charBtn) end
    charBtn:SetScript("OnClick", function() mod:SetCharOnly(not (current and current.char)) end)
    charBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Nur dieser Charakter")
        GameTooltip:AddLine("An: die Seite sehen nur " .. (UnitName("player") or "du") .. ".\nAus: alle Charaktere des Kontos.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    charBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    win.charBtn = charBtn

    local bg = CreateFrame("Frame", nil, win, "BackdropTemplate")
    bg:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    bg:SetPoint("BOTTOMRIGHT", charBtn, "TOPRIGHT", 0, 6)
    bg:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    bg:SetBackdropColor(0, 0, 0, 0.35)
    bg:SetBackdropBorderColor(0.35, 0.28, 0.2, 1)

    local sf = CreateFrame("ScrollFrame", nil, bg)
    sf:SetPoint("TOPLEFT", 6, -6)
    sf:SetPoint("BOTTOMRIGHT", -6, 6)
    local edit = inputBox(sf, true)
    edit:SetMultiLine(true)
    edit:SetMaxLetters(0)
    edit:SetWidth(200)
    edit:SetHeight(200)
    sf:SetScrollChild(edit)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, d)
        local v = self:GetVerticalScroll() - d * 30
        self:SetVerticalScroll(math.max(0, math.min(v, self:GetVerticalScrollRange())))
    end)
    -- Klick ins Leere unter dem Text setzt die Schreibmarke
    sf:EnableMouse(true)
    sf:SetScript("OnMouseDown", function() edit:SetFocus(); edit:SetCursorPosition(#(edit:GetText() or "")) end)
    edit:SetScript("OnCursorChanged", function(self, _, y, _, h)
        y = -y
        local cur, vh = sf:GetVerticalScroll(), sf:GetHeight()
        if y < cur then sf:SetVerticalScroll(y)
        elseif y + h > cur + vh then sf:SetVerticalScroll(y + h - vh) end
    end)
    edit:SetScript("OnTextChanged", function(_, user) if user then saveSoon() end end)
    edit:SetScript("OnEscapePressed", function() saveNow(); win:Hide() end)
    edit:SetScript("OnEditFocusLost", saveNow)
    sf:SetScript("OnSizeChanged", function(self, w) edit:SetWidth(math.max(100, w)) end)
    win.scroll, win.edit = sf, edit

    win.empty = win:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    win.empty:SetPoint("CENTER", bg, "CENTER")
    win.empty:SetText("Links eine Seite wählen oder „+ Neue Seite“.")

    -- Größe ziehen (unten rechts)
    local grip = CreateFrame("Button", nil, win)
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() win:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function() win:StopMovingOrSizing(); savePos(); layout() end)
    win:SetScript("OnSizeChanged", layout)

    -- Tastatur nie festhalten: beim Schließen und bei Klick außerhalb freigeben
    win:SetScript("OnHide", function() saveNow(); freeKeyboard(); dragFrom = nil end)
    win:SetScript("OnShow", function() layout() end)
    win:RegisterEvent("GLOBAL_MOUSE_DOWN")
    win:SetScript("OnEvent", ns.Timed("Notizbuch OnEvent Z.480", function(self)
        if self:IsShown() and not self:IsMouseOver() then freeKeyboard() end
    end))
    win:Hide()
end

---------------------------------------------------------------------------
-- Öffnen, Schnellnotiz
---------------------------------------------------------------------------
function mod:Open(page)
    if not store() then return end
    if not win then build() end
    win:Show()
    layout()
    local p = page or (current and visible(current) and current) or shown()[1]
    self:ShowPage(p)
end

function mod:Toggle()
    if win and win:IsShown() then win:Hide() else self:Open() end
end

function mod:QuickNote(text)
    text = text and text:gsub("^%s+", ""):gsub("%s+$", "") or ""
    if text == "" or not store() then return end
    local zone = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or "?"
    local sub = GetSubZoneText and GetSubZoneText()
    if sub and sub ~= "" and sub ~= zone then zone = zone .. ", " .. sub end
    local line = ("[%s · %s] %s"):format(date("%d.%m. %H:%M"), zone, text)
    local p = quickPage()
    if current == p then saveNow() end
    p.text = (p.text ~= "" and (p.text .. "\n") or "") .. line
    p.changed = time()
    if win and win:IsShown() and current == p then
        win.edit:SetText(p.text)
    end
    self:RefreshList()
    ns.Print("Notiz gespeichert: " .. line)
end

StaticPopupDialogs["MONDHAIN_SCHNELLNOTIZ"] = {
    text = "Schnellnotiz (mit Uhrzeit und Zone):",
    button1 = "Speichern", button2 = CANCEL or "Abbrechen",
    hasEditBox = true, editBoxWidth = 320, maxLetters = 250,
    OnAccept = function(self)
        local e = self.editBox or (self.GetEditBox and self:GetEditBox())
        if e then mod:QuickNote(e:GetText()) end
    end,
    EditBoxOnEnterPressed = function(self)
        local p = self:GetParent()
        mod:QuickNote(self:GetText())
        p:Hide()
    end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

function mod:AskQuick()
    StaticPopup_Show("MONDHAIN_SCHNELLNOTIZ")
end

-- für Bindings.xml
function MondhainNotizbuch_Toggle() mod:Toggle() end
function MondhainNotizbuch_Quick() mod:AskQuick() end

SLASH_MONDHAINNOTIZ1 = "/notiz"
SLASH_MONDHAINNOTIZ2 = "/notizen"
SlashCmdList.MONDHAINNOTIZ = function(msg)
    msg = msg or ""
    if msg:match("^%s*$") then mod:Toggle() else mod:QuickNote(msg) end
end

function mod:OnEnable()
    store()
    -- Addon-Menü (Beutel an der Karte)
    local AC = _G.AddonCompartmentFrame
    if AC and AC.RegisterAddon and not mod.compartment then
        mod.compartment = true
        pcall(AC.RegisterAddon, AC, {
            text = "Mondhain-Notizbuch", icon = ICON, notCheckable = true,
            func = function() mod:Toggle() end,
        })
    end
end
