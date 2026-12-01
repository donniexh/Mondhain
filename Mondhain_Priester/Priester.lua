-- Mondhain – Gewand Priester (Zusatz-Addon)
-- Eigene Bauweise (Kapelle: Buntglasband, Maßwerkleiste, Lichtband, Maßwerkpfosten mit Kristallspitze, Sonnenbanner).
-- Priester bekommen es automatisch, solange sie keine Farbstimmung selbst gewählt
-- haben; alle anderen können es im Menü unter „Farbstimmung“ wählen.

local P = "Interface\\AddOns\\Mondhain_Priester\\media\\"

if not (MondhainAPI and MondhainAPI.RegisterPalette) then
    print("|cffd4a017Mondhain – Gewand Priester:|r braucht Mondhain 0.50.0 oder neuer.")
    return
end

MondhainAPI.RegisterPalette("priester", {
    label = "Priester (Gewand)",
    class = "PRIEST",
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
    cast = { 0.700, 0.580, 0.250, bot = { 0.300, 0.230, 0.080 } },
    accent = { 1.00, 0.88, 0.55 },
    frame = P .. "rahmen",
    frameSize = 0.9,                       -- Ecken kleiner, damit sie nicht über Zahlen liegen
    -- Stufenaufstieg nach Talentbaum: 1 Disziplin, 2 Heilig, 3 Schatten
    levelUp = { P .. "spec1", P .. "spec2", P .. "spec3", default = P .. "spec2" },
    combat = {
        rail = P .. "leiste", railV = { 0, 1 }, railH = 10,
        ends = P .. "wappen", endSize = 34, noFlip = true,
        colorIn = { 1.00, 0.88, 0.55 }, colorOut = { 0.70, 0.45, 1.00 },
    },
    arch = {
        pillar = P .. "pfahl", cap = P .. "kappe", noBase = true,
        banner = P .. "banner", rail = P .. "leiste", railTh = 0.2,
        capNeck = 0.2, capAspect = 2, bannerAspect = 0.5, bannerW = 1.3,
        merlonSides = "none",
        -- Ben 01.12.: kein Extra-Stück über den Leisten – Erfahrung und Ruf laufen wie
        -- beim Druiden als leuchtende Bänder im Aufbau mit („aus einem Guss“)
    },
    branch = { 1, 1, 1 }, trunk = { 1, 1, 1 }, orn = { 1, 1, 1 }, vine = { 1, 1, 1 },
})
