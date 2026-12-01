-- Mondhain – Gewand Schamane (Zusatz-Addon)
-- Eigene Bauweise (Totemlager: Holzbalken mit Hauern, Lederkordel, Blitzband, Totempfähle mit Flügelkrone, Fellbanner).
-- Schamanen bekommen es automatisch, solange sie keine Farbstimmung selbst gewählt
-- haben; alle anderen können es im Menü unter „Farbstimmung“ wählen.

local P = "Interface\\AddOns\\Mondhain_Schamane\\media\\"

if not (MondhainAPI and MondhainAPI.RegisterPalette) then
    print("|cffd4a017Mondhain – Gewand Schamane:|r braucht Mondhain 0.50.0 oder neuer.")
    return
end

MondhainAPI.RegisterPalette("schamane", {
    label = "Schamane (Gewand)",
    class = "SHAMAN",
    strand = P .. "balken",
    bark = P .. "stein",
    fill = P .. "balken_fuell",
    knot = P .. "meilenstein_zu",
    knotRound = true,
    bloom = P .. "meilenstein_auf",
    liane = P .. "lichtband",
    lianeStrip = P .. "lichtband",
    lianeRep = P .. "lichtband_ruf",
    leaves = { P .. "laub", P .. "laub", P .. "laub" },
    cast = { 0.110, 0.380, 0.520, bot = { 0.040, 0.150, 0.220 } },
    accent = { 0.40, 0.85, 1.00 },
    frame = P .. "rahmen",
    frameSize = 0.8,                       -- Ecken kleiner, damit sie nicht über Zahlen liegen
    -- Stufenaufstieg nach Talentbaum: 1 Elementar, 2 Verstärkung, 3 Wiederherstellung
    levelUp = { P .. "spec1", P .. "spec2", P .. "spec3", default = P .. "spec1" },
    combat = {
        rail = P .. "leiste", railV = { 0, 1 }, railH = 10,
        ends = P .. "wappen", endSize = 34, noFlip = true,
        colorIn = { 0.40, 0.85, 1.00 }, colorOut = { 1.00, 0.70, 0.30 },
    },
    arch = {
        pillar = P .. "pfahl", cap = P .. "kappe", noBase = true,
        banner = P .. "banner", rail = P .. "leiste", railTh = 0.12,
        capNeck = 0.52, capAspect = 2, bannerAspect = 0.5, bannerW = 1.3,
        merlonSides = "none",
        -- Ben 01.12.: Hammer über den Leisten „meh“ – Erfahrung und Ruf laufen wie beim
        -- Druiden als Bänder im Aufbau mit (Blitzband = Erfahrung, Ruf in eigener Farbe)
    },
    branch = { 1, 1, 1 }, trunk = { 1, 1, 1 }, orn = { 1, 1, 1 }, vine = { 1, 1, 1 },
})
