-- How to Quest – Meldungsverlauf statt Chat (Ben 02.12.)
--
-- „Chatmeldungen alle ausstellen, auch von AutoQuest – das spammt alles zu.“
-- Alle Meldungen von How to Quest (und Zeilen von AutoQuest) landen nicht mehr
-- im Chat, sondern in einem kleinen Verlauf am Rundreise-Fenster. Die neueste
-- Meldung blitzt kurz unter dem Fenster auf.
-- /htq chat  → Meldungen wieder (zusätzlich) im Chat

local _, ns = ...

local MAX = 200
local log = {}            -- { t = Zeit, msg = Text }
local panel, smf, toast

local function db()
    return ns.db or {}
end

local function anchorFrame()
    local tf = _G.HowToQuestTracker
    if tf and tf:IsShown() then return tf end
end

local function stamp(t) return date("%H:%M", t) end

local function buildPanel()
    panel = CreateFrame("Frame", "HowToQuestLog", UIParent, "BackdropTemplate")
    panel:SetSize(340, 200)
    panel:SetFrameStrata("MEDIUM")
    panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    panel:SetBackdropColor(0.04, 0.035, 0.03, 0.92)
    panel:SetBackdropBorderColor(0.6, 0.5, 0.3, 1)
    if ns.StyleFrame then pcall(ns.StyleFrame, panel, 14) end
    panel:EnableMouse(true)
    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.title:SetPoint("TOPLEFT", 8, -7)
    panel.title:SetText("Verlauf")
    if ns.Accent then panel.title:SetTextColor(ns.Accent()) end
    local x = CreateFrame("Button", nil, panel)
    x:SetSize(16, 16)
    x:SetPoint("TOPRIGHT", -5, -5)
    x:SetNormalFontObject("GameFontNormal")
    x:SetText("×")
    x:SetScript("OnClick", function() panel:Hide() end)
    smf = CreateFrame("ScrollingMessageFrame", nil, panel)
    smf:SetPoint("TOPLEFT", 8, -26)
    smf:SetPoint("BOTTOMRIGHT", -8, 8)
    smf:SetFontObject(GameFontHighlightSmall)
    smf:SetJustifyH("LEFT")
    smf:SetFading(false)
    smf:SetMaxLines(MAX)
    smf:SetInsertMode("BOTTOM")
    smf:EnableMouseWheel(true)
    smf:SetScript("OnMouseWheel", function(self, d)
        if d > 0 then self:ScrollUp() else self:ScrollDown() end
    end)
    for _, e in ipairs(log) do smf:AddMessage("|cff8c7a5c" .. stamp(e.t) .. "|r  " .. e.msg) end
    panel:Hide()
end

local function place()
    panel:ClearAllPoints()
    local a = anchorFrame()
    if a then
        panel:SetPoint("TOPRIGHT", a, "TOPLEFT", -6, 0)
    else
        panel:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
    end
end

function ns.ToggleLog()
    if not panel then buildPanel() end
    if panel:IsShown() then panel:Hide() else place(); panel:Show() end
end

-- kurzes Aufblitzen der neuesten Meldung
local function showToast(msg)
    if db().toast == false then return end
    if not toast then
        toast = CreateFrame("Frame", nil, UIParent)
        toast:SetSize(340, 20)
        toast:SetFrameStrata("HIGH")
        toast.t = toast:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        toast.t:SetAllPoints()
        toast.t:SetJustifyH("LEFT")
        toast.t:SetWordWrap(true)
        toast.ag = toast:CreateAnimationGroup()
        local fade = toast.ag:CreateAnimation("Alpha")
        fade:SetFromAlpha(1); fade:SetToAlpha(0)
        fade:SetStartDelay(4); fade:SetDuration(1)
        toast.ag:SetScript("OnFinished", function() toast:Hide() end)
    end
    toast:ClearAllPoints()
    local a = anchorFrame()
    if a then
        toast:SetPoint("TOPLEFT", a, "BOTTOMLEFT", 4, -4)
        toast:SetWidth(a:GetWidth() - 8)
        toast.t:SetJustifyH("LEFT")
    else
        toast:SetPoint("TOP", UIParent, "TOP", 0, -160)
        toast:SetWidth(460)
        toast.t:SetJustifyH("CENTER")
    end
    toast.t:SetText("|cffffd100»|r " .. msg)
    toast:SetHeight((toast.t:GetStringHeight() or 14) + 4)
    toast:SetAlpha(1)
    toast:Show()
    toast.ag:Stop(); toast.ag:Play()
end

function ns.Log(msg)
    msg = tostring(msg or "")
    if msg == "" then return end
    local e = { t = time(), msg = msg }
    log[#log + 1] = e
    if #log > MAX then table.remove(log, 1) end
    if smf then smf:AddMessage("|cff8c7a5c" .. stamp(e.t) .. "|r  " .. msg) end
    showToast(msg)
end

-- How to Quest selbst: in den Verlauf statt in den Chat
local origPrint = ns.Print
function ns.Print(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
    local msg = table.concat(parts, " ")
    -- Antworten auf eigene /htq-Befehle bleiben im Chat (dort erwartet man sie)
    if ns.inCommand then origPrint(...) return end
    ns.Log(msg)
    if db().chatOut then origPrint(...) end
end

-- Zeilen anderer Quest-Helfer (AutoQuest) aus dem Chat fischen
local CATCH = { "autoquest", "auto quest", "auto%-quest" }
local function strip(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function catch(msg)
    if db().catchAuto == false or type(msg) ~= "string" then return false end
    if issecretvalue and issecretvalue(msg) then return false end
    local head = strip(msg):sub(1, 40):lower()
    for _, p in ipairs(CATCH) do
        if head:find(p) then return true end
    end
    return false
end
local hooked = {}
local function hookFrame(cf)
    if not cf or hooked[cf] then return end
    hooked[cf] = true
    local orig = cf.AddMessage
    cf.AddMessage = function(self, msg, ...)
        if catch(msg) then
            ns.Log(strip(msg):gsub("^[^:]-:%s*", "|cff9fd3ffAutoQuest:|r ", 1))
            return
        end
        return orig(self, msg, ...)
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    for i = 1, (NUM_CHAT_WINDOWS or 10) do hookFrame(_G["ChatFrame" .. i]) end
    for key, fn in pairs(SlashCmdList) do
        if type(key) == "string" and (key:find("^HOWTOQUEST") or key:find("^HTQ")) and key ~= "HOWTOQUESTLOG" then
            SlashCmdList[key] = function(...)
                ns.inCommand = true
                local ok, err = pcall(fn, ...)
                ns.inCommand = nil
                if not ok then geterrorhandler()(err) end
            end
        end
    end
end)

-- /htq chat · /htq verlauf-fenster wird über den Knopf am Rundreise-Fenster geöffnet
SLASH_HOWTOQUESTLOG1 = "/htqlog"
SlashCmdList.HOWTOQUESTLOG = function(m)
    m = (m or ""):lower()
    if m == "chat" then
        ns.db.chatOut = not ns.db.chatOut
        origPrint("Meldungen im Chat: " .. (ns.db.chatOut and "an" or "aus (nur Verlauf)"))
    elseif m == "spf" then
        ns.db.spfShow = not ns.db.spfShow
        origPrint("Reisefenster von Shortest Path: " .. (ns.db.spfShow and "sichtbar" or "ausgeblendet (Navi im Rundreise-Fenster)"))
    elseif m == "auto" then
        ns.db.catchAuto = ns.db.catchAuto == false and true or false
        origPrint("AutoQuest-Zeilen abfangen: " .. (ns.db.catchAuto == false and "aus" or "an"))
    else
        ns.ToggleLog()
    end
end
