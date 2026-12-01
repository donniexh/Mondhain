-- Mondhain – Gewand Schurke (Zusatz-Addon)
-- Eigene Bauweise (Diebesgasse: Holzbalken mit Wurfmessern, Seil, Giftschnur, Pfosten mit Laternenhaken, schwarzes Banner).
-- Schurken bekommen es automatisch, solange sie keine Farbstimmung selbst gewählt
-- haben; alle anderen können es im Menü unter „Farbstimmung“ wählen.

local P = "Interface\\AddOns\\Mondhain_Schurke\\media\\"

if not (MondhainAPI and MondhainAPI.RegisterPalette) then
    print("|cffd4a017Mondhain – Gewand Schurke:|r braucht Mondhain 0.50.0 oder neuer.")
    return
end

MondhainAPI.RegisterPalette("schurke", {
    label = "Schurke (Gewand)",
    class = "ROGUE",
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
    cast = { 0.200, 0.420, 0.120, bot = { 0.060, 0.160, 0.040 } },
    accent = { 0.50, 1.00, 0.35 },
    frame = P .. "rahmen",
    frameSize = 0.75,                       -- Ecken kleiner, damit sie nicht über Zahlen liegen
    -- Stufenaufstieg nach Talentbaum: 1 Meucheln, 2 Kampf, 3 Täuschung
    levelUp = { P .. "spec1", P .. "spec2", P .. "spec3", default = P .. "spec1" },
    -- Artefaktwaffen je Spezialisierung (Ben 01.12.): beim Stufenaufstieg das Paar,
    -- an der Spitze des EP-Bands eine einzelne Klinge, die mit der Erfahrung wandert
    levelUpWeapons = {
        { tex = P .. "artefakt_meucheln", aspect = 8 },
        { tex = P .. "artefakt_kampf", aspect = 8 },
        { tex = P .. "artefakt_taeuschung", aspect = 8 },
        default = 1,
    },
    xpTip = {
        { tex = P .. "artefakt_meucheln_einzeln", aspect = 4 },
        { tex = P .. "artefakt_kampf_einzeln", aspect = 4 },
        { tex = P .. "artefakt_taeuschung_einzeln", aspect = 4 },
        default = 1,
    },
    combat = {
        rail = P .. "leiste", railV = { 0, 1 }, railH = 10,
        ends = P .. "wappen", endSize = 34, noFlip = true,
        colorIn = { 0.50, 1.00, 0.35 }, colorOut = { 1.00, 0.80, 0.30 },
    },
    arch = {
        pillar = P .. "pfahl", cap = P .. "kappe", noBase = true,
        banner = P .. "banner", rail = P .. "leiste", railTh = 0.16,
        capNeck = 0.26, capAspect = 2, bannerAspect = 0.5, bannerW = 1.3,
        merlonSides = "none",
        -- Ben 01.12.: kein Extra-Stück über den Leisten – Erfahrung und Ruf laufen wie
        -- beim Druiden als leuchtende Bänder im Aufbau mit („aus einem Guss“)
    },
    branch = { 1, 1, 1 }, trunk = { 1, 1, 1 }, orn = { 1, 1, 1 }, vine = { 1, 1, 1 },
})
