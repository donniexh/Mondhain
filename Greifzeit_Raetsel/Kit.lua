-- Greifzeit – Rätsel: gemeinsame Bausteine für die Fenster (Arcade-Look)

local WHITE8 = "Interface\\Buttons\\WHITE8x8"
local FONT = "Fonts\\FRIZQT__.TTF"

local Kit = {
    WHITE8 = WHITE8,
    CIRCLE = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask",
    FONT = FONT,
    PINK = { 1, 0.18, 0.75 }, CYAN = { 0.15, 0.95, 1 }, YELL = { 1, 0.92, 0.15 },
    GREEN = { 0.3, 1, 0.45 }, ORANGE = { 1, 0.6, 0.2 },
}
GreifzeitRaetselKit = Kit

function Kit.db()
    GreifzeitRaetselDB = GreifzeitRaetselDB or {}
    return GreifzeitRaetselDB
end

function Kit.text(parent, size, c, outline)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, outline or "THICKOUTLINE")
    fs:SetTextColor(c[1], c[2], c[3])
    fs:SetShadowColor(c[1] * 0.5, c[2] * 0.5, c[3] * 0.5, 0.9)
    fs:SetShadowOffset(2, -2)
    return fs
end

function Kit.edge(f, inset, c, th)
    local out = {}
    local function bar(p1, p2, horiz, ox, oy)
        local x = f:CreateTexture(nil, "BORDER")
        x:SetColorTexture(c[1], c[2], c[3], 1)
        x:SetPoint(p1, f, p1, ox, oy)
        x:SetPoint(p2, f, p2, horiz and -inset or ox, horiz and oy or inset)
        if horiz then x:SetHeight(th) else x:SetWidth(th) end
        out[#out + 1] = x
    end
    bar("TOPLEFT", "TOPRIGHT", true, inset, -inset)
    bar("BOTTOMLEFT", "BOTTOMRIGHT", true, inset, inset)
    bar("TOPLEFT", "BOTTOMLEFT", false, inset, -inset)
    bar("TOPRIGHT", "BOTTOMRIGHT", false, -inset, -inset)
    return out
end

-- Fenster mit Neonrahmen, Titel, Unterzeilen, Schließen-Knopf
-- opts: name, w, h, title, c1, c2, bg1, bg2, pointKey
function Kit.window(opts)
    local db = Kit.db()
    local win = CreateFrame("Frame", opts.name, UIParent, "BackdropTemplate")
    win:SetSize(opts.w, opts.h)
    local p = db[opts.pointKey]
    if p then win:SetPoint(p[1], UIParent, p[3], p[4], p[5]) else win:SetPoint("RIGHT", UIParent, "RIGHT", -240, 40) end
    win:SetFrameStrata("HIGH")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local a, _, c, x, y = self:GetPoint(1)
        Kit.db()[opts.pointKey] = { a, "UIParent", c, x, y }
    end)
    win:SetBackdrop({ bgFile = WHITE8 })
    win:SetBackdropColor(0.02, 0.02, 0.05, 0.97)
    local grad = win:CreateTexture(nil, "BACKGROUND", nil, 1)
    grad:SetAllPoints()
    grad:SetTexture(WHITE8)
    local b1, b2 = opts.bg1 or { 0.02, 0.02, 0.06 }, opts.bg2 or { 0.1, 0.05, 0.2 }
    if grad.SetGradient and CreateColor then
        pcall(grad.SetGradient, grad, "VERTICAL", CreateColor(b1[1], b1[2], b1[3], 1), CreateColor(b2[1], b2[2], b2[3], 1))
    end
    for y = 0, opts.h, 3 do
        local ln = win:CreateTexture(nil, "BACKGROUND", nil, 3)
        ln:SetColorTexture(0, 0, 0, 0.2)
        ln:SetHeight(1)
        ln:SetPoint("TOPLEFT", 0, -y); ln:SetPoint("TOPRIGHT", 0, -y)
    end
    local c1, c2 = opts.c1 or Kit.CYAN, opts.c2 or Kit.PINK
    local outer = Kit.edge(win, 0, c1, 3)
    Kit.edge(win, 6, c2, 2)
    local glow = CreateFrame("Frame", nil, win); glow:SetAllPoints()
    for _, t in ipairs(outer) do t:SetParent(glow) end
    local ag = glow:CreateAnimationGroup(); ag:SetLooping("BOUNCE")
    local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(1); a1:SetToAlpha(0.45); a1:SetDuration(1.1)
    ag:Play()
    local t1 = Kit.text(win, 22, c1); t1:SetPoint("TOP", 0, -18); t1:SetText(opts.title)
    local t2 = Kit.text(win, 22, c2); t2:SetPoint("CENTER", t1, "CENTER", -2, 2); t2:SetText(opts.title)
    t2:SetAlpha(0.45); t2:SetDrawLayer("ARTWORK")
    win.hi = Kit.text(win, 11, Kit.YELL, "OUTLINE"); win.hi:SetPoint("TOP", t1, "BOTTOM", 0, -6)
    win.sub = Kit.text(win, 10, Kit.CYAN, "OUTLINE"); win.sub:SetPoint("TOP", win.hi, "BOTTOM", 0, -3)
    win.sub:SetWidth(opts.w - 24)
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)
    win.msg = Kit.text(win, 14, Kit.YELL)
    win.msg:SetPoint("BOTTOM", 0, 50)
    win.msg:SetWidth(opts.w - 24)
    local blink = win.msg:CreateAnimationGroup(); blink:SetLooping("BOUNCE")
    local bb = blink:CreateAnimation("Alpha"); bb:SetFromAlpha(1); bb:SetToAlpha(0.2); bb:SetDuration(0.5)
    win.blink = blink
    return win
end

function Kit.button(win, text, x, w, col, fn)
    local bt = CreateFrame("Button", nil, win, "BackdropTemplate")
    bt:SetSize(w, 26)
    bt:SetPoint("BOTTOMLEFT", x, 16)
    bt:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 2 })
    bt:SetBackdropColor(col[1] * 0.15, col[2] * 0.15, col[3] * 0.15, 0.95)
    bt:SetBackdropBorderColor(col[1], col[2], col[3], 1)
    local t = Kit.text(bt, 11, col, "OUTLINE"); t:SetPoint("CENTER"); t:SetText(text)
    bt:SetHighlightTexture(WHITE8)
    bt:GetHighlightTexture():SetVertexColor(col[1], col[2], col[3], 0.25)
    bt:SetScript("OnClick", fn)
    bt.label = t
    return bt
end

function Kit.sound(name, fallback)
    local id = SOUNDKIT and SOUNDKIT[name]
    if id then pcall(PlaySound, id, "SFX") elseif fallback then pcall(PlaySound, fallback, "SFX") end
end

function Kit.today() return date("%Y-%m-%d") end
function Kit.rng(seed)
    local s = seed % 2147483647
    if s <= 0 then s = s + 2147483646 end
    return function(n) s = (s * 16807) % 2147483647; return (s % n) + 1 end
end
function Kit.daySeed(d, salt)
    local y, m, dd = d:match("(%d+)-(%d+)-(%d+)")
    return tonumber(y) * 10000 + tonumber(m) * 100 + tonumber(dd) + (salt or 0)
end
