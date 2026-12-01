-- Mondhain – Gewand Hexenmeister (Zusatz-Addon)
-- Eigene Bauweise (Dunkles Sanktum: Obsidianbalken mit Teufelsrunen, Knochenkette, Teufelsfeuer, Obelisken mit Dämonenschädel, violette Banner).
-- Hexenmeistern bekommen es automatisch, solange sie keine Farbstimmung selbst gewählt
-- haben; alle anderen können es im Menü unter „Farbstimmung“ wählen.

local P = "Interface\\AddOns\\Mondhain_Hexenmeister\\media\\"

if not (MondhainAPI and MondhainAPI.RegisterPalette) then
    print("|cffd4a017Mondhain – Gewand Hexenmeister:|r braucht Mondhain 0.50.0 oder neuer.")
    return
end

MondhainAPI.RegisterPalette("hexenmeister", {
    label = "Hexenmeister (Gewand)",
    class = "WARLOCK",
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
    cast = { 0.250, 0.520, 0.120, bot = { 0.080, 0.200, 0.040 } },
    accent = { 0.55, 1.00, 0.35 },
    frame = P .. "rahmen",
    frameSize = 0.8,                       -- Ecken kleiner, damit sie nicht über Zahlen liegen
    -- Stufenaufstieg nach Talentbaum: 1 Gebrechen, 2 Dämonologie, 3 Zerstörung
    levelUp = { P .. "spec1", P .. "spec2", P .. "spec3", default = P .. "spec1" },
    -- Artefaktwaffen je Spezialisierung (Ben 01.12.): groß beim Stufenaufstieg und
    -- klein an der Spitze des EP-Bands, wo sie mit der Erfahrung mitwandert
    levelUpWeapons = {
        { tex = P .. "artefakt_gebrechen", aspect = 2 },
        { tex = P .. "artefakt_daemonologie", aspect = 4 },
        { tex = P .. "artefakt_zerstoerung", aspect = 4 },
        default = 1,
    },
    xpTip = {
        { tex = P .. "artefakt_gebrechen", aspect = 2 },
        { tex = P .. "artefakt_daemonologie", aspect = 4 },
        { tex = P .. "artefakt_zerstoerung", aspect = 4 },
        default = 1,
    },
    combat = {
        rail = P .. "leiste", railV = { 0, 1 }, railH = 10,
        ends = P .. "wappen", endSize = 34, noFlip = true,
        colorIn = { 0.55, 1.00, 0.35 }, colorOut = { 0.70, 0.40, 1.00 },
    },
    arch = {
        pillar = P .. "pfahl", cap = P .. "kappe", noBase = true,
        banner = P .. "banner", rail = P .. "leiste", railTh = 0.12,
        capNeck = 0.36, capAspect = 2, bannerAspect = 0.5, bannerW = 1.3,
        merlonSides = "none",
        -- Ben 01.12.: Erfahrung und Ruf wie beim Druiden rechts über dem Questlog als
        -- Bänder; die Artefaktwaffen liegen bei (media/artefakt_*) für eine spätere Idee
    },
    branch = { 1, 1, 1 }, trunk = { 1, 1, 1 }, orn = { 1, 1, 1 }, vine = { 1, 1, 1 },
})
