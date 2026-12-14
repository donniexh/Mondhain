-- Mondhain – Post-Adressbuch (Ben 02.12.)
--
-- Beim Versenden von Post steht rechts am Postfenster eine Liste:
--   Zuletzt · Twinks · Freunde · Gilde   (+ Suchfeld)
-- Klick auf einen Namen trägt ihn als Empfänger ein und springt zum Betreff.
-- Twinks merkt sich Mondhain beim Einloggen (alle Charaktere des Accounts).
-- Rechtsklick auf einen Twink oder einen der zuletzt Angeschriebenen → aus der Liste nehmen.

local _, ns = ...
local mod = ns.NewModule("MailContacts")
ns.MailContacts = mod

local W, ROWS, ROW_H = 250, 15, 24
local PAD = 14
local TABS = {
    { key = "zuletzt", label = "Zuletzt" },
    { key = "twinks", label = "Twinks" },
    { key = "freunde", label = "Freunde" },
    { key = "gilde", label = "Gilde" },
}
local tab = "twinks"
local win, rows, list, scroll, search = nil, {}, {}, 0, ""

local myRealm, myName, myFirst, myFaction
local function realmKey() return (GetNormalizedRealmName and GetNormalizedRealmName()) or GetRealmName() or "?" end

-- Vor- und Nachname: In Forever liefert UnitName den Nachnamen als zweiten Wert
-- (sonst wäre das der Realm). Post braucht den vollen Namen, sonst landet sie beim Falschen.
local SEP = Constants and Constants.CharacterNameSeparatorConsts
    and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR or " "
local function fullPlayerName()
    local first, second = (UnitNameUnmodified or UnitName)("player")
    if type(second) ~= "string" or second == "" then second = nil end
    if second then
        local realm = GetRealmName and GetRealmName()
        if second == realm or second == myRealm or (realm and second == realm:gsub("[%s%-]", "")) then second = nil end
    end
    if second and first:sub(-#(SEP .. second)) ~= SEP .. second then return first .. SEP .. second, first end
    return first, first
end

-- Klassenname (lokalisiert) → Klassen-Kürzel für die Farbe
local CLASS_BY_NAME = {}
for file, n in pairs(LOCALIZED_CLASS_NAMES_MALE or {}) do CLASS_BY_NAME[n] = file end
for file, n in pairs(LOCALIZED_CLASS_NAMES_FEMALE or {}) do CLASS_BY_NAME[n] = file end
local function classColor(file)
    local c = file and RAID_CLASS_COLORS and RAID_CLASS_COLORS[file]
    if c then return c.r, c.g, c.b end
    return 0.85, 0.8, 0.7
end

-- "Name-Realm" → nur "Name", wenn es der eigene Realm ist
local function mailName(full)
    if not full then return end
    local n, r = full:match("^([^%-]+)%-(.+)$")
    if n and r and (r == myRealm or r:gsub("%s", "") == myRealm) then return n end
    return full
end

---------------------------------------------------------------------------
-- Twinks merken
---------------------------------------------------------------------------
local function store()
    ns.db.mailAlts = ns.db.mailAlts or {}
    return ns.db.mailAlts
end
local function rememberMe()
    local _, file = UnitClass("player")
    local t = store()
    t[myRealm] = t[myRealm] or {}
    -- alter Eintrag nur mit Vornamen weg, wenn es jetzt einen Nachnamen gibt
    if myFirst ~= myName then t[myRealm][myFirst] = nil end
    t[myRealm][myName] = { class = file, level = UnitLevel("player"), faction = myFaction, full = true }
end

local function remember(name)
    if not name or name == "" then return end
    ns.db.mailRecent = ns.db.mailRecent or {}
    local r = ns.db.mailRecent
    for i = #r, 1, -1 do if r[i]:lower() == name:lower() then table.remove(r, i) end end
    table.insert(r, 1, name)
    while #r > 12 do table.remove(r) end
end

---------------------------------------------------------------------------
-- Listen bauen
---------------------------------------------------------------------------
local function altClass(name)
    local t = store()[myRealm]
    return t and t[name] and t[name].class
end

local collect = {}
function collect.twinks()
    local out = {}
    for realm, chars in pairs(store()) do
        for name, c in pairs(chars) do
            if not (realm == myRealm and name == myName) and (not c.faction or c.faction == myFaction) then
                out[#out + 1] = {
                    name = realm == myRealm and name or (name .. "-" .. realm),
                    class = c.class,
                    -- vor 0.69.5 gemerkt: nur Vorname – stimmt erst nach dem nächsten Einloggen
                    info = not c.full and "neu einloggen" or (c.level and ("Stufe " .. c.level)) or nil,
                    old = not c.full,
                    alt = true, realm = realm, short = name,
                    sort = (realm == myRealm and "0" or "1") .. name,
                }
            end
        end
    end
    return out
end

function collect.freunde()
    local out, seen = {}, {}
    if C_FriendList and C_FriendList.GetNumFriends then
        for i = 1, C_FriendList.GetNumFriends() or 0 do
            local f = C_FriendList.GetFriendInfoByIndex(i)
            if f and f.name and not seen[f.name] then
                seen[f.name] = true
                out[#out + 1] = {
                    name = mailName(f.name), class = CLASS_BY_NAME[f.className or ""],
                    info = f.level and f.level > 0 and ("Stufe " .. f.level) or nil,
                    online = f.connected, sort = (f.connected and "0" or "1") .. f.name,
                }
            end
        end
    end
    -- Battle.net-Freunde, die gerade WoW auf deinem Realm/deiner Fraktion spielen
    if C_BattleNet and C_BattleNet.GetFriendNumGameAccounts and BNGetNumFriends then
        for i = 1, (BNGetNumFriends()) or 0 do
            for k = 1, C_BattleNet.GetFriendNumGameAccounts(i) or 0 do
                local g = C_BattleNet.GetFriendGameAccountInfo(i, k)
                if g and g.clientProgram == (BNET_CLIENT_WOW or "WoW") and g.characterName and g.characterName ~= ""
                    and (not g.wowProjectID or g.wowProjectID == WOW_PROJECT_ID)
                    and (not g.factionName or g.factionName == myFaction) then
                    local realm = g.realmName and g.realmName:gsub("%s", "") or myRealm
                    local full = realm == myRealm and g.characterName or (g.characterName .. "-" .. realm)
                    if not seen[full] then
                        seen[full] = true
                        out[#out + 1] = {
                            name = full, class = CLASS_BY_NAME[g.className or ""],
                            info = "Battle.net", online = true, sort = "0" .. full,
                        }
                    end
                end
            end
        end
    end
    return out
end

function collect.gilde()
    local out = {}
    if not IsInGuild() then return out end
    for i = 1, GetNumGuildMembers() or 0 do
        local full, rank, _, level, _, _, _, _, online, _, file = GetGuildRosterInfo(i)
        if full then
            local n = mailName(full)
            if n ~= myName then
                out[#out + 1] = {
                    name = n, class = file, info = rank, online = online,
                    sort = (online and "0" or "1") .. n,
                }
            end
        end
    end
    return out
end

function collect.zuletzt()
    local out = {}
    for i, n in ipairs(ns.db.mailRecent or {}) do
        out[#out + 1] = { name = n, class = altClass(n), recent = true, sort = string.format("%03d", i) }
    end
    return out
end

local function rebuild()
    local all = collect[tab]()
    list = {}
    local q = search:lower()
    for _, e in ipairs(all) do
        if q == "" or e.name:lower():find(q, 1, true) then list[#list + 1] = e end
    end
    table.sort(list, function(a, b) return a.sort < b.sort end)
end

---------------------------------------------------------------------------
-- Anzeige
---------------------------------------------------------------------------
function mod.Refresh()
    if not (win and win:IsShown()) then return end
    rebuild()
    for _, b in ipairs(win.tabs) do
        local on = b.key == tab
        b:SetBackdropBorderColor(on and 1 or 0.35, on and 0.75 or 0.28, on and 0.3 or 0.2, 1)
        b.label:SetTextColor(on and 1 or 0.7, on and 0.85 or 0.65, on and 0.4 or 0.55)
    end
    local maxScroll = math.max(0, #list - ROWS)
    scroll = math.max(0, math.min(scroll, maxScroll))
    win.bar.lock = true
    win.bar:SetMinMaxValues(0, maxScroll); win.bar:SetValue(scroll)
    win.bar.lock = false
    win.bar:SetShown(maxScroll > 0)
    for r = 1, ROWS do
        local row, e = rows[r], list[r + scroll]
        row.e = e
        if e then
            local cr, cg, cb = classColor(e.class)
            local dim = e.online == false
            row.name:SetText(e.name)
            row.name:SetTextColor(cr, cg, cb, dim and 0.45 or 1)
            row.info:SetText(e.info or "")
            row.info:SetAlpha(dim and 0.45 or 1)
            row.dot:SetShown(e.online == true)
            row:Show()
        else
            row:Hide()
        end
    end
    local empty = {
        zuletzt = "Noch niemandem geschrieben.",
        twinks = "Noch keine Twinks bekannt – einmal mit jedem einloggen.",
        freunde = "Keine Freunde gefunden.",
        gilde = IsInGuild() and "Niemand gefunden." or "Du bist in keiner Gilde.",
    }
    win.empty:SetText(#list == 0 and (search ~= "" and "Kein Treffer." or empty[tab]) or "")
end

local function pick(e)
    if not (e and SendMailNameEditBox) then return end
    SendMailNameEditBox:SetText(e.name)
    SendMailNameEditBox:SetCursorPosition(0)
    if SendMailSubjectEditBox then SendMailSubjectEditBox:SetFocus() end
end

local function forget(e)
    if e.alt then
        local t = store()[e.realm]
        if t then t[e.short] = nil end
    elseif e.recent then
        local r = ns.db.mailRecent or {}
        for i = #r, 1, -1 do if r[i] == e.name then table.remove(r, i) end end
    end
    mod.Refresh()
end

local function build()
    win = CreateFrame("Frame", "MondhainPostAdressbuch", MailFrame, "BackdropTemplate")
    local TOP = 96
    win:SetSize(W, TOP + ROWS * ROW_H + 30)
    win:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 8, 0)
    win:SetFrameStrata(MailFrame:GetFrameStrata())
    win:EnableMouse(true)
    if ns.SkinPanel then ns.SkinPanel(win, 14) end

    win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    win.title:SetPoint("TOPLEFT", PAD, -14)
    win.title:SetText("Empfänger")
    if ns.SkinTitle then ns.SkinTitle(win, win.title) end

    -- Reiter
    win.tabs = {}
    local tw = math.floor((W - 2 * PAD - (#TABS - 1) * 3) / #TABS)
    for k, t in ipairs(TABS) do
        local b = CreateFrame("Button", nil, win, "BackdropTemplate")
        b:SetSize(tw, 20)
        b:SetPoint("TOPLEFT", PAD + (k - 1) * (tw + 3), -42)
        b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        b:SetBackdropColor(0.08, 0.06, 0.04, 0.95)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        b.label:SetPoint("CENTER")
        b.label:SetText(t.label)
        b:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
        b:GetHighlightTexture():SetVertexColor(1, 0.8, 0.4, 0.12)
        b.key = t.key
        b:SetScript("OnClick", function()
            tab = t.key; scroll = 0
            ns.db.mailContactsTab = tab
            if tab == "gilde" and C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
            if tab == "freunde" and C_FriendList and C_FriendList.ShowFriends then C_FriendList.ShowFriends() end
            mod.Refresh()
        end)
        win.tabs[k] = b
    end

    -- Suchfeld
    local s = CreateFrame("EditBox", nil, win, "BackdropTemplate")
    s:SetSize(W - 2 * PAD, 20)
    s:SetPoint("TOPLEFT", PAD, -68)
    s:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    s:SetBackdropColor(0, 0, 0, 0.5)
    s:SetBackdropBorderColor(0.35, 0.28, 0.2, 1)
    s:SetFontObject("GameFontHighlightSmall")
    s:SetTextInsets(6, 6, 0, 0)
    s:SetAutoFocus(false)
    s.hint = s:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    s.hint:SetPoint("LEFT", 6, 0)
    s.hint:SetText("Suchen …")
    s:SetScript("OnTextChanged", function(self)
        search = self:GetText() or ""
        self.hint:SetShown(search == "")
        scroll = 0; mod.Refresh()
    end)
    s:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    s:SetScript("OnEnterPressed", function(self) self:ClearFocus(); pick(list[1]) end)
    win.search = s

    -- Zeilen
    local rowW = W - 2 * PAD - 12
    for r = 1, ROWS do
        local row = CreateFrame("Button", nil, win)
        row:SetSize(rowW, ROW_H - 2)
        row:SetPoint("TOPLEFT", PAD, -TOP - (r - 1) * ROW_H)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
        row:GetHighlightTexture():SetVertexColor(1, 0.8, 0.4, 0.14)
        row.dot = row:CreateTexture(nil, "ARTWORK")
        row.dot:SetSize(6, 6)
        row.dot:SetPoint("LEFT", 2, 0)
        row.dot:SetColorTexture(0.35, 0.9, 0.4, 1)
        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.name:SetPoint("LEFT", 12, 0)
        row.name:SetWidth(rowW - 100); row.name:SetJustifyH("LEFT"); row.name:SetWordWrap(false)
        row.info = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        row.info:SetPoint("RIGHT", -2, 0)
        row.info:SetWidth(90); row.info:SetJustifyH("RIGHT"); row.info:SetWordWrap(false)
        row:SetScript("OnClick", function(self, button)
            if not self.e then return end
            if button == "RightButton" then
                if self.e.alt or self.e.recent then forget(self.e) end
            else
                pick(self.e)
            end
        end)
        row:SetScript("OnEnter", function(self)
            if not self.e then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(self.e.name)
            if self.e.old then
                GameTooltip:AddLine("Nur der Vorname ist bekannt – einmal mit diesem Twink einloggen,", 1, 0.6, 0.3)
                GameTooltip:AddLine("dann steht hier Vor- und Nachname.", 1, 0.6, 0.3)
            end
            GameTooltip:AddLine("Klick: als Empfänger eintragen", 0.5, 1, 0.5)
            if self.e.alt or self.e.recent then GameTooltip:AddLine("Rechtsklick: aus der Liste nehmen", 0.7, 0.7, 0.7) end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", GameTooltip_Hide)
        rows[r] = row
    end

    win.empty = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    win.empty:SetPoint("TOPLEFT", PAD, -TOP - 6)
    win.empty:SetWidth(W - 2 * PAD); win.empty:SetJustifyH("LEFT")

    -- Schieberegler
    local bar = CreateFrame("Slider", nil, win, "BackdropTemplate")
    bar:SetOrientation("VERTICAL")
    bar:SetWidth(8)
    bar:SetPoint("TOPRIGHT", -PAD + 2, -TOP)
    bar:SetHeight(ROWS * ROW_H - 2)
    bar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
    bar:SetBackdropColor(0, 0, 0, 0.45)
    bar.thumb = bar:CreateTexture(nil, "OVERLAY")
    bar.thumb:SetColorTexture(1, 0.7, 0.3, 0.85)
    bar.thumb:SetWidth(8)
    bar:SetThumbTexture(bar.thumb)
    bar:SetValueStep(1)
    bar:SetObeyStepOnDrag(true)
    bar:SetScript("OnValueChanged", ns.Timed("MailContacts OnValueChanged Z.371", function(self, v)
        if self.lock then return end
        scroll = math.floor(v + 0.5); mod.Refresh()
    end))
    win.bar = bar
    win:EnableMouseWheel(true)
    win:SetScript("OnMouseWheel", function(_, d) scroll = scroll - d; mod.Refresh() end)

    win.foot = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    win.foot:SetPoint("BOTTOMLEFT", PAD, 12)
    win.foot:SetText("Twinks: einmal mit jedem Charakter einloggen")
    win:SetScript("OnShow", function() mod.Refresh() end)
end

local function showForSend()
    if not MailFrame then return end
    if not win then build() end
    local on = SendMailFrame and SendMailFrame:IsShown()
    win:SetShown(ns.db.mailContacts ~= false and on and true or false)
    if win:IsShown() then
        if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
        mod.Refresh()
    end
end

function mod:OnEnable()
    myRealm = realmKey()
    myName, myFirst = fullPlayerName()
    myFaction = UnitFactionGroup("player")
    tab = ns.db.mailContactsTab or "twinks"
    rememberMe()
    ns.RegisterEvent("PLAYER_LEVEL_UP", function() C_Timer.After(1, rememberMe) end)
    ns.RegisterEvent("GUILD_ROSTER_UPDATE", function() if tab == "gilde" then mod.Refresh() end end)
    ns.RegisterEvent("FRIENDLIST_UPDATE", function() if tab == "freunde" then mod.Refresh() end end)
    ns.RegisterEvent("MAIL_CLOSED", function() if win then win:Hide() end end)
    hooksecurefunc("SendMail", function(name) remember(mailName(name)) end)
    if SendMailFrame then
        SendMailFrame:HookScript("OnShow", showForSend)
        SendMailFrame:HookScript("OnHide", function() if win then win:Hide() end end)
    end
end

function mod.Diag()
    local n = 0
    for _, chars in pairs(store()) do for _ in pairs(chars) do n = n + 1 end end
    print("|cffd8b26eMondhain|r Post-Adressbuch: " .. n .. " Charaktere gemerkt, " .. #(ns.db.mailRecent or {}) .. " zuletzt angeschrieben.")
end
