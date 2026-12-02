-- Mondhain – Chat-Namen mit Stufe und Gilde (Ben 02.12.)
--
-- Maus über einen Namen im Chat → kleiner Tooltip: Name in Klassenfarbe,
-- Stufe und Gilde. Quellen: deine Gilde, Freunde, Gruppe und alles, was du im
-- Ziel, unter der Maus oder über Namensplaketten gesehen hast (wird gemerkt).

local _, ns = ...
local mod = ns.NewModule("ChatInfo")
ns.ChatInfo = mod

local isSecret = ns.isSecret or function() return false end
local seen          -- ns.db.chatSeen[Name] = { l = Stufe, g = Gilde|false, c = Klasse, t = Zeit }

local function short(n)
    if type(n) ~= "string" or isSecret(n) then return end
    return n:match("^([^%-]+)") or n
end

local function remember(unit)
    if not (unit and UnitExists(unit) and UnitIsPlayer(unit)) then return end
    local n = UnitName(unit)
    if not n or isSecret(n) then return end
    local l = UnitLevel(unit)
    if isSecret(l) then l = nil end
    local g = GetGuildInfo(unit)
    if isSecret(g) then g = nil end
    local _, c = UnitClass(unit)
    local e = seen[n] or {}
    if l and l > 0 then e.l = l end
    if g then e.g = g elseif l then e.g = e.g or false end
    e.c = c or e.c
    e.t = time()
    seen[n] = e
end

-- aktuelle Infos aus Gilde, Freunden, Gruppe
local function lookup(name)
    local info = {}
    -- Gruppe
    local units = IsInRaid() and "raid" or "party"
    for i = 1, (IsInRaid() and 40 or 4) do
        local u = units .. i
        if UnitExists(u) and short(UnitName(u)) == name then remember(u) end
    end
    if short(UnitName("player")) == name then remember("player") end
    -- Gilde
    if IsInGuild() then
        local myGuild = GetGuildInfo("player")
        for i = 1, GetNumGuildMembers() or 0 do
            local full, _, _, level, _, _, _, _, _, _, file = GetGuildRosterInfo(i)
            if short(full) == name then
                info.l, info.g, info.c = level, myGuild, file
                break
            end
        end
    end
    -- Freunde
    if not info.l and C_FriendList and C_FriendList.GetFriendInfo then
        local f = C_FriendList.GetFriendInfo(name)
        if f and f.level and f.level > 0 then info.l = f.level end
    end
    local e = seen[name]
    if e then
        info.l = info.l or e.l
        if info.g == nil then info.g = e.g end
        info.c = info.c or e.c
        info.t = e.t
    end
    return info
end

local function onEnter(frame, link)
    if ns.db.chatInfo == false then return end
    local kind, rest = tostring(link):match("^(%a+):(.*)$")
    if kind ~= "player" then return end
    local full, lineID = rest:match("^([^:]+):?(%d*)")
    local name = short(full)
    if not name then return end
    local info = lookup(name)
    -- Klasse auch für Fremde über den Absender der Chatzeile
    if not info.c and lineID ~= "" and C_ChatInfo and C_ChatInfo.GetChatLineSenderGUID then
        local ok, guid = pcall(C_ChatInfo.GetChatLineSenderGUID, tonumber(lineID))
        if ok and guid and not isSecret(guid) and GetPlayerInfoByGUID then
            local _, file = GetPlayerInfoByGUID(guid)
            info.c = file
        end
    end
    GameTooltip:SetOwner(frame, "ANCHOR_CURSOR")
    local col = info.c and RAID_CLASS_COLORS and RAID_CLASS_COLORS[info.c]
    GameTooltip:AddLine(name, col and col.r or 1, col and col.g or 1, col and col.b or 1)
    GameTooltip:AddLine(info.l and ("Stufe " .. info.l) or "Stufe unbekannt", 1, 1, 1)
    if info.g then
        GameTooltip:AddLine("<" .. info.g .. ">", 0.4, 1, 0.4)
    elseif info.g == false then
        GameTooltip:AddLine("keine Gilde", 0.6, 0.6, 0.6)
    elseif not info.l then
        GameTooltip:AddLine("noch nie gesehen – einmal anklicken oder drüberfahren", 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
end

function mod:OnEnable()
    ns.db.chatSeen = ns.db.chatSeen or {}
    seen = ns.db.chatSeen
    -- alte Einträge (> 60 Tage) aufräumen
    local cutoff = time() - 60 * 86400
    for n, e in pairs(seen) do if (e.t or 0) < cutoff then seen[n] = nil end end

    ns.RegisterEvent("PLAYER_TARGET_CHANGED", function() remember("target") end)
    ns.RegisterEvent("UPDATE_MOUSEOVER_UNIT", function() remember("mouseover") end)
    ns.RegisterEvent("NAME_PLATE_UNIT_ADDED", function(_, u) remember(u) end)
    ns.RegisterEvent("GROUP_ROSTER_UPDATE", function()
        local units = IsInRaid() and "raid" or "party"
        for i = 1, (IsInRaid() and 40 or 4) do remember(units .. i) end
    end)
    if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local cf = _G["ChatFrame" .. i]
        if cf then
            cf:HookScript("OnHyperlinkEnter", function(self, link) pcall(onEnter, self, link) end)
            cf:HookScript("OnHyperlinkLeave", GameTooltip_Hide)
        end
    end
end
