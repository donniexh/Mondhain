-- Greifzeit – Rätsel: Tavernenzauber für Dummies (Ben 03.12.)
-- Comic-Anleitung in Bildern: Wirt Farley erklärt in Sprechblasen, rechts das Bild dazu.
-- Öffnet sich beim ersten Spiel von selbst; später über ANLEITUNG oder /tavernenzauber anleitung.

local core = GreifzeitRaetsel and GreifzeitRaetsel.duellCore
if not core then return end

local WHITE8 = "Interface\\Buttons\\WHITE8x8"
local FONT = "Fonts\\FRIZQT__.TTF"
local I = "Interface\\Icons\\"
local M = core.MEDIA
local INK = { 0.08, 0.06, 0.05 }
local PAPER = { 0.96, 0.91, 0.78 }

local tut                                         -- das Comic-Fenster
local page = 1

local function ink(parent, size, c, outline)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, outline or "")
    c = c or INK
    fs:SetTextColor(c[1], c[2], c[3])
    return fs
end

-- Comic-Kasten: Papier, dicker schwarzer Rand
local function panel(parent, col)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 3 })
    col = col or PAPER
    f:SetBackdropColor(col[1], col[2], col[3], 1)
    f:SetBackdropBorderColor(INK[1], INK[2], INK[3], 1)
    return f
end

-- „ZACK!“-Explosion: Stern + Schrift, springt auf
local function burst(parent, text, size, col)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(size, size)
    f:SetFrameLevel(parent:GetFrameLevel() + 20)
    f.star = f:CreateTexture(nil, "ARTWORK")
    f.star:SetAllPoints()
    f.star:SetTexture("Interface\\Cooldown\\star4")
    f.star:SetVertexColor(1, 0.85, 0.1)
    f.star:SetBlendMode("ADD")
    f.text = ink(f, math.floor(size * 0.22), col or { 1, 0.2, 0.15 }, "THICKOUTLINE")
    f.text:SetPoint("CENTER")
    f.text:SetText(text)
    f.ag = f:CreateAnimationGroup()
    local s = f.ag:CreateAnimation("Scale")
    if s.SetScaleFrom then s:SetScaleFrom(0.2, 0.2); s:SetScaleTo(1, 1) else s:SetScale(5, 5) end
    s:SetDuration(0.25)
    s:SetSmoothing("OUT")
    function f.pop() f:Show(); f.ag:Stop(); f.ag:Play(); core.snd("UI_QUEST_ROLLING_FORWARD_01") end
    f:Hide()
    return f
end

local function card(parent, size, id, owner, holo, eff, hidden)
    local f = core.cardFrame(parent, size, holo and true or false)
    f:EnableMouse(false)
    core.paint(f, id, owner, hidden, holo, eff)
    return f
end

local function label(parent, text, size, col)
    local t = ink(parent, size or 12, col or { 1, 0.85, 0.2 }, "THICKOUTLINE")
    t:SetText(text)
    return t
end

---------------------------------------------------------------------------
-- Die Seiten: Titel, Sprecher, Sprechblase, Bild (art) + optional Ablauf (play)
---------------------------------------------------------------------------
local FARLEY = { name = "Wirt Farley", icon = "INV_Misc_Head_Human_01" }
local NORMAN = { name = "Kultist Norman", icon = "INV_Misc_Head_Undead_01" }

local PAGES = {
    {
        title = "KAPITEL 1 · WILLKOMMEN, FRISCHLING!", who = FARLEY,
        text = "Na, du Landratte der Lüfte! Langer Greifenflug und nichts zu tun?\n\n"
            .. "Dann lern |cff8b1a1aTavernenzauber|r. Keine Sorge: Das hat sogar mein Gnom-Kellner "
            .. "kapiert. Beim dritten Versuch. Mit Bildern.",
        art = function(a)
            local ids = { 4, 5, 7, 17, 29 }
            for i, id in ipairs(ids) do
                local c = card(a, 70, id, "blue")
                c:SetPoint("CENTER", a, "CENTER", (i - 3) * 36, -10 + math.abs(i - 3) * 8)
                c:SetFrameLevel(a:GetFrameLevel() + i * 5)
            end
            local t = label(a, "Das ist deine Hand: 7 Karten.", 13)
            t:SetPoint("BOTTOM", 0, 22)
        end,
    },
    {
        title = "KAPITEL 2 · DIE KARTE", who = FARLEY,
        text = "Jede Karte hat |cff8b1a1avier Zahlen|r: oben, rechts, unten, links. Das sind ihre Fäuste.\n\n"
            .. "|cff8b1a1aA|r heißt 10 – nicht „Aua“. Auch wenn's so wehtut.\n\n"
            .. "Oben links steht die Familie, oben rechts das Element.",
        art = function(a)
            local c = card(a, 140, 7, nil)
            c:SetPoint("CENTER", 0, 4)
            local o = label(a, "OBEN", 13); o:SetPoint("BOTTOM", c, "TOP", 0, 6)
            local u = label(a, "UNTEN", 13); u:SetPoint("TOP", c, "BOTTOM", 0, -6)
            local l = label(a, "LINKS", 13); l:SetPoint("RIGHT", c, "LEFT", -6, 0)
            local r = label(a, "RECHTS", 13); r:SetPoint("LEFT", c, "RIGHT", 6, 0)
        end,
    },
    {
        title = "KAPITEL 3 · LEGEN UND KLAUEN", who = FARLEY,
        text = "Du legst deine Karte neben eine fremde.\n\n"
            .. "Ist |cff1a4d99deine|r Zahl an der gemeinsamen Kante |cff8b1a1ahöher|r? ZACK – die Karte wird blau "
            .. "und gehört dir!\n\nGleich oder kleiner? Nix passiert. Gebissen wird trotzdem nicht.",
        art = function(a)
            local L = card(a, 96, 4, "blue")
            L:SetPoint("CENTER", -50, 10)
            local R = card(a, 96, 3, "red")
            R:SetPoint("CENTER", 50, 10)
            local cmp = label(a, "5  >  4", 22, { 0.3, 1, 0.4 })
            cmp:SetPoint("TOP", a, "TOP", 0, -24)
            local b = burst(a, "ZACK!", 110)
            b:SetPoint("CENTER", R, "CENTER")
            a.play = function()
                core.paint(R, 3, "red")
                b:Hide()
                C_Timer.After(1.1, function()
                    if tut and tut:IsShown() and page == 3 then core.paint(R, 3, "blue"); b.pop() end
                end)
            end
        end,
    },
    {
        title = "KAPITEL 4 · WER GEWINNT?", who = FARLEY,
        text = "Abwechselnd legen, bis alle 9 Felder voll sind.\n\n"
            .. "Dann wird gezählt: deine |cff1a4d99blauen|r Karten auf dem Feld |cff8b1a1aplus|r die, die noch "
            .. "in deiner Hand liegen.\n\nMehr als der Wirt? Sieg! Gleich viel? Dann poliert der Wirt verlegen ein Glas.",
        art = function(a)
            local own = { "blue", "red", "blue", "blue", "blue", "red", "red", "blue", "red" }
            local ids = { 4, 22, 17, 8, 29, 12, 33, 19, 26 }
            for k = 1, 9 do
                local r, c = math.floor((k - 1) / 3), (k - 1) % 3
                local f = card(a, 50, ids[k], own[k])
                f:SetPoint("TOPLEFT", a, "TOP", -80 + c * 54, -22 - r * 54)
            end
            local s = ink(a, 26, { 1, 1, 1 }, "THICKOUTLINE")
            s:SetPoint("BOTTOM", 0, 26)
            s:SetText("|cff3399ff5|r  :  |cffff40404|r")
        end,
    },
    {
        title = "KAPITEL 5 · REGELN MIT MACKEN", who = FARLEY,
        text = "Wir Wirte spielen nach Grundregeln. |cff8b1a1aBosse|r bringen eigene mit – oder du schaltest "
            .. "|cff8b1a1aWilde Regeln|r an (Sammlung):\n\n"
            .. "GLEICH – zwei Kanten exakt gleich wie die Nachbarn? Beide drehen.\n"
            .. "KETTE – Umgedrehte drehen weiter. Domino!\n"
            .. "STURZ – auch gleiche Zahlen drehen.\n"
            .. "VERDECKT – der Wirt zeigt seine Karten nicht. Typisch.",
        art = function(a)
            local list = { { "Schild_Gleich", "Gleich" }, { "Schild_Kette", "Kette" }, { "Schild_Sturz", "Sturz" },
                { "Schild_Offen", "Verdeckt", true } }
            for i, s in ipairs(list) do
                local x, y = ((i - 1) % 2) * 120 - 60, -math.floor((i - 1) / 2) * 120 + 50
                local t = a:CreateTexture(nil, "ARTWORK")
                t:SetSize(80, 80)
                t:SetPoint("CENTER", x, y)
                t:SetTexture(M .. s[1])
                if s[3] then
                    t:SetVertexColor(0.45, 0.45, 0.45)
                    local lock = a:CreateTexture(nil, "OVERLAY")
                    lock:SetSize(34, 34); lock:SetPoint("CENTER", t, "CENTER", 0, -3)
                    lock:SetTexture(M .. "Sym_Schloss")
                end
                local l = label(a, s[2], 12); l:SetPoint("TOP", t, "BOTTOM", 0, -1)
            end
        end,
    },
    {
        title = "KAPITEL 6 · FEUER, FROST UND PÄRCHEN", who = FARLEY,
        text = "Manche Felder brennen, frieren oder blühen.\n\nPasst das Element deiner Karte: |cff1a7a1a+1|r überall. "
            .. "Passt es nicht: |cff8b1a1a−1|r und schlechte Laune.\n\n"
            .. "Karten mit |cff8b1a1aKette|r sind Paare: Liegen beide für dich auf dem Feld, gibt's Extra-Bonus.",
        art = function(a)
            local field = a:CreateTexture(nil, "ARTWORK")
            field:SetSize(100, 100); field:SetPoint("CENTER", -64, 40)
            field:SetTexture(M .. "Feld_Feuer")
            local c = card(a, 84, 17, "blue", nil, { 7, 5, 4, 6 })
            c:SetPoint("CENTER", field, "CENTER")
            local p = label(a, "+1", 22, { 0.3, 1, 0.4 }); p:SetPoint("LEFT", field, "RIGHT", 6, 0)
            local v1 = card(a, 64, 49, "blue"); v1:SetPoint("CENTER", -36, -70)
            local v2 = card(a, 64, 60, "blue"); v2:SetPoint("CENTER", 36, -70)
            local ch = a:CreateTexture(nil, "OVERLAY")
            ch:SetSize(34, 34); ch:SetPoint("CENTER", 0, -70)
            ch:SetTexture(M .. "Sym_Kette")
            v1:SetFrameLevel(a:GetFrameLevel() + 2); v2:SetFrameLevel(a:GetFrameLevel() + 2)
            local hold = CreateFrame("Frame", nil, a); hold:SetAllPoints(); hold:SetFrameLevel(a:GetFrameLevel() + 12)
            ch:SetParent(hold)
        end,
    },
    {
        title = "KAPITEL 7 · BEUTE GIBT'S NUR IN DER LUFT", who = FARLEY,
        text = "Am Boden ist alles nur |cff8b1a1aÜbung|r.\n\nIm Greifenflug wird's ernst: Gewinnst du, ziehst du "
            .. "1 von 3 verdeckten Karten – bei Sieg 1, 2, 3 und 10, 20 … 50 des Tages. Dazu 100 Splitter und XP.\n\n"
            .. "Doppelte werden |cff8b1a1aSplitter|r. 500 Splitter = deine Karte wird HOLO und lebendig!",
        art = function(a)
            for i = 1, 3 do
                local c = card(a, 66, 18, nil, nil, nil, i ~= 2)
                c:SetPoint("CENTER", (i - 2) * 76, 40)
                if i == 2 then core.paint(c, 18, "blue") end
            end
            local q = label(a, "1 aus 3!", 16); q:SetPoint("CENTER", 0, -10)
            for i = 1, 4 do
                local s = a:CreateTexture(nil, "ARTWORK")
                s:SetSize(30, 30); s:SetPoint("CENTER", (i - 2.5) * 34, -56)
                s:SetTexture(M .. "Sym_Splitter")
            end
            local d = label(a, "Doppelt? Splitter!", 12); d:SetPoint("CENTER", 0, -84)
        end,
    },
    {
        title = "KAPITEL 8 · DEINE SAMMLUNG", who = FARLEY,
        text = "Unter |cff8b1a1aSAMMLUNG|r siehst du alle Karten, nach Familien sortiert.\n\n"
            .. "Klick = die Karte kommt in dein Deck (15 Karten, pro Spiel werden 7 gezogen).\nUmschalt-Klick = Holo für 500 Splitter.\n\n"
            .. "|cffb35900Legendäre|r gibt es nur mit Glück – beim Wirt, beim Boss oder im Booster vom HÄNDLER.",
        art = function(a)
            local ids = { 2, 4, 5, 7, 9, 11, 14, 17, 19, 61, 62, 63 }
            for i, id in ipairs(ids) do
                local r, c = math.floor((i - 1) / 4), (i - 1) % 4
                local have = (i % 3 ~= 0) and id < 61
                local f = card(a, 52, id, nil, nil, nil, not have and id < 61)
                f:SetPoint("TOPLEFT", a, "TOP", -114 + c * 58, -26 - r * 60)
                if id >= 61 then f.lock:Show(); f.art:SetDesaturated(true) end
            end
        end,
    },
    {
        title = "KAPITEL 9 · DAS FLÜSTERN …", who = NORMAN, dark = true,
        text = "Psst. Sammle alle |cffcc264d9 Ahn'Qiraj|r-Karten. Dann kommt ER.\n\n"
            .. "Liegen 3 deiner Ahn'Qiraj auf dem Feld: C'Thun wählen, eine davon anklicken. "
            .. "Sie opfern sich – und |cffcc264dC'Thun|r erscheint mit A/A/A/A.\n\nEinmal pro Spiel. Bitte nicht füttern.",
        art = function(a)
            local c = card(a, 130, core.CTHUN, nil, true)
            c:SetPoint("CENTER", 0, 10)
            local t = label(a, "C'THUN", 18, { 1, 0.25, 0.3 }); t:SetPoint("TOP", c, "BOTTOM", 0, -6)
        end,
    },
    {
        title = "KAPITEL 10 · GEGEN FREUNDE", who = FARLEY,
        text = "Keine Lust auf mich? Frechheit.\n\nNimm einen Spieler ins Ziel und drück |cffb35900HERAUSFORDERN|r – "
            .. "oder tipp |cff8b1a1a/tavernenzauber duell Name|r.\n\nBeide brauchen das Addon. Gespielt wird mit euren "
            .. "echten Sammlungen. Beute gibt's keine – nur Ruhm und Gelächter.",
        art = function(a)
            local function face(x, icon, col)
                local t = a:CreateTexture(nil, "ARTWORK")
                t:SetSize(84, 84); t:SetPoint("CENTER", x, 20)
                t:SetTexture(I .. icon)
                if t.SetMask then t:SetMask("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask") end
                local r = a:CreateTexture(nil, "OVERLAY")
                r:SetSize(120, 120); r:SetPoint("CENTER", t, "CENTER", 0, -10)
                r:SetTexture(M .. "Portraitrahmen")
                r:SetVertexColor(col[1], col[2], col[3])
            end
            face(-72, "Achievement_Character_Human_Male", core.BLUE)
            face(72, "Achievement_Character_Orc_Male", core.RED)
            local b = burst(a, "VS", 90, { 1, 1, 1 })
            b:SetPoint("CENTER", 0, 20)
            a.play = function() b.pop() end
        end,
    },
    {
        title = "LETZTES KAPITEL · LOS GEHT'S!", who = FARLEY,
        text = "Das war's schon!\n\nKarte links anklicken, dann ein Feld. Fertig.\n\n"
            .. "Und denk dran: Der Wirt schummelt nie.\nFast nie.\nNa gut – manchmal.",
        art = function(a)
            local t = a:CreateTexture(nil, "ARTWORK")
            t:SetSize(260, 130); t:SetPoint("CENTER", 0, 20)
            t:SetTexture(M .. "Banner_Sieg")
            local b = burst(a, "LOS!", 120)
            b:SetPoint("CENTER", 0, -70)
            a.play = function() b.pop() end
        end,
    },
}

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local function showPage(n)
    page = math.max(1, math.min(#PAGES, n))
    local p = PAGES[page]
    tut.title:SetText(p.title)
    tut.titleBox:SetWidth(tut.title:GetStringWidth() + 24)
    tut.bubble.text:SetText(p.text)
    tut.who:SetText(p.who.name)
    tut.face:SetTexture(I .. p.who.icon)
    local bg = p.dark and { 0.12, 0.05, 0.08 } or { 0.98, 0.95, 0.86 }
    tut.artBox:SetBackdropColor(bg[1], bg[2], bg[3], 1)
    for i, a in ipairs(tut.arts) do a:Hide() end
    local a = tut.arts[page]
    if not a then
        a = CreateFrame("Frame", nil, tut.artBox)
        a:SetPoint("TOPLEFT", 4, -4); a:SetPoint("BOTTOMRIGHT", -4, 4)
        a:SetFrameLevel(tut.artBox:GetFrameLevel() + 2)
        a:SetScale(1.3)                         -- Bilder sind für den kleinen Kasten gebaut
        p.art(a)
        tut.arts[page] = a
    end
    a:Show()
    if a.play then a.play() end
    tut.count:SetText(page .. " / " .. #PAGES)
    tut.back:SetShown(page > 1)
    tut.next.label:SetText(page == #PAGES and "LOS GEHT'S!" or "WEITER »")
    -- Punkte unten
    for i, d in ipairs(tut.dots) do
        if i == page then d:SetColorTexture(0.9, 0.2, 0.15, 1) else d:SetColorTexture(INK[1], INK[2], INK[3], 0.5) end
    end
    core.snd("IG_ABILITY_PAGE_TURN")
end

local function navButton(parent, text, col)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(150, 34)
    b:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 3 })
    b:SetBackdropColor(col[1], col[2], col[3], 1)
    b:SetBackdropBorderColor(INK[1], INK[2], INK[3], 1)
    b.label = ink(b, 16, INK)
    b.label:SetPoint("CENTER")
    b.label:SetText(text)
    b:SetHighlightTexture(WHITE8)
    b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.25)
    return b
end

local function build(win)
    local f = CreateFrame("Frame", nil, win, "BackdropTemplate")
    f:SetPoint("TOPLEFT", 3, -3); f:SetPoint("BOTTOMRIGHT", -3, 3)
    f:SetFrameLevel(win:GetFrameLevel() + 140)
    f:SetBackdrop({ bgFile = WHITE8 })
    f:SetBackdropColor(0.85, 0.78, 0.6, 1)
    f:EnableMouse(true)
    -- Rasterpunkte wie im Comic-Druck
    local dots = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    dots:SetAllPoints()
    dots:SetTexture(M .. "Holo_Folie", "REPEAT", "REPEAT")
    dots:SetTexCoord(0, 3, 0, 2)
    dots:SetVertexColor(0.6, 0.45, 0.3, 0.12)

    -- Titelkasten (gelb, schräg wirkt er durch den Schatten)
    local tb = panel(f, { 1, 0.86, 0.2 })
    tb:SetHeight(34)
    tb:SetPoint("TOPLEFT", 14, -12)
    tb:SetFrameLevel(f:GetFrameLevel() + 8)
    local shadow = f:CreateTexture(nil, "ARTWORK")
    shadow:SetColorTexture(INK[1], INK[2], INK[3], 1)
    shadow:SetPoint("TOPLEFT", tb, "TOPLEFT", 4, -4); shadow:SetPoint("BOTTOMRIGHT", tb, "BOTTOMRIGHT", 4, -4)
    f.title = ink(tb, 18, INK)
    f.title:SetPoint("LEFT", 12, 0)
    f.titleBox = tb

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() f:Hide() end)

    -- links: Sprecher mit Sprechblase
    local left = panel(f)
    left:SetPoint("TOPLEFT", 14, -56); left:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", 390, 64)
    left:SetFrameLevel(f:GetFrameLevel() + 2)
    local face = left:CreateTexture(nil, "ARTWORK")
    face:SetSize(72, 72)
    face:SetPoint("BOTTOMLEFT", 22, 26)
    if face.SetMask then face:SetMask("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask") end
    f.face = face
    local ring = left:CreateTexture(nil, "OVERLAY")
    ring:SetSize(104, 104); ring:SetPoint("CENTER", face, "CENTER", 0, -8)
    ring:SetTexture(M .. "Portraitrahmen")
    f.who = ink(left, 16, INK)
    f.who:SetPoint("LEFT", face, "RIGHT", 18, -4)

    local bub = CreateFrame("Frame", nil, left, "BackdropTemplate")
    bub:SetPoint("TOPLEFT", 12, -12); bub:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -12, 128)
    bub:SetBackdrop({ bgFile = WHITE8, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    bub:SetBackdropColor(1, 1, 1, 1)
    bub:SetBackdropBorderColor(0, 0, 0, 1)
    bub:SetFrameLevel(left:GetFrameLevel() + 4)
    -- Zipfel der Sprechblase (zeigt auf den Sprecher)
    local tail = CreateFrame("Frame", nil, left)
    tail:SetFrameLevel(left:GetFrameLevel() + 3)
    tail:SetSize(20, 20)
    tail:SetPoint("CENTER", bub, "BOTTOMLEFT", 52, 2)
    local t1 = tail:CreateTexture(nil, "ARTWORK"); t1:SetAllPoints(); t1:SetColorTexture(0, 0, 0, 1)
    local t2 = tail:CreateTexture(nil, "ARTWORK", nil, 1); t2:SetPoint("TOPLEFT", 3, -3); t2:SetPoint("BOTTOMRIGHT", -3, 3)
    t2:SetColorTexture(1, 1, 1, 1)
    if t1.SetRotation then t1:SetRotation(math.rad(45)); t2:SetRotation(math.rad(45)) end
    bub.text = ink(bub, 16, INK)
    bub.text:SetPoint("TOPLEFT", 14, -14); bub.text:SetPoint("BOTTOMRIGHT", -14, 10)
    bub.text:SetJustifyH("LEFT"); bub.text:SetJustifyV("TOP")
    bub.text:SetSpacing(2)
    f.bubble = bub

    -- rechts: das Bild
    local art = panel(f)
    art:SetPoint("TOPLEFT", f, "TOPLEFT", 404, -56); art:SetPoint("BOTTOMRIGHT", -14, 64)
    art:SetFrameLevel(f:GetFrameLevel() + 2)
    art:SetClipsChildren(true)
    f.artBox = art
    f.arts = {}

    -- unten: blättern
    f.back = navButton(f, "« ZURÜCK", { 0.85, 0.8, 0.7 })
    f.back:SetPoint("BOTTOMLEFT", 14, 14)
    f.back:SetScript("OnClick", function() showPage(page - 1) end)
    f.next = navButton(f, "WEITER »", { 1, 0.86, 0.2 })
    f.next:SetPoint("BOTTOMRIGHT", -14, 14)
    f.next:SetScript("OnClick", function()
        if page == #PAGES then f:Hide() else showPage(page + 1) end
    end)
    f.count = ink(f, 14, INK)
    f.count:SetPoint("BOTTOM", 0, 36)
    f.dots = {}
    for i = 1, #PAGES do
        local d = f:CreateTexture(nil, "ARTWORK")
        d:SetSize(10, 10)
        d:SetPoint("BOTTOM", f, "BOTTOM", (i - (#PAGES + 1) / 2) * 16, 20)
        f.dots[i] = d
    end
    f:SetScript("OnHide", function()
        local db = core.db()
        db.tzTutorialSeen = true
    end)
    f:Hide()
    return f
end

function GreifzeitRaetsel.duellTutorial()
    local win = core.win()
    if not win then core.open(); win = core.win() end
    if not win then return end
    win:Show()
    if not tut then tut = build(win) end
    tut:Show()
    showPage(1)
end

-- für die Tests
GreifzeitRaetsel.duellTutorialTest = { show = function(n) showPage(n) end, pages = #PAGES }
