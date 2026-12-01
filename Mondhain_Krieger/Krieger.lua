-- Mondhain – Gewand Krieger (Zusatz-Addon)
-- Eigene Bauweise (Kriegslager: Eisenträger mit Stacheln, Ketten, Palisadenpfähle mit Schädelkappe, zerfetzte Kriegsbanner).
-- Krieger bekommen es automatisch, solange sie keine Farbstimmung selbst gewählt
-- haben; alle anderen können es im Menü unter „Farbstimmung“ wählen.

local P = "Interface\\AddOns\\Mondhain_Krieger\\media\\"

if not (MondhainAPI and MondhainAPI.RegisterPalette) then
    print("|cffd4a017Mondhain – Gewand Krieger:|r braucht Mondhain 0.50.0 oder neuer.")
    return
end

MondhainAPI.RegisterPalette("krieger", {
    label = "Krieger (Gewand)",
    class = "WARRIOR",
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
    cast = { 0.520, 0.140, 0.090, bot = { 0.200, 0.050, 0.030 } },
    accent = { 1.00, 0.50, 0.28 },
    frame = P .. "rahmen",
    frameSize = 0.7,                       -- Ecken kleiner, damit sie nicht über Zahlen liegen
    -- Stufenaufstieg nach Talentbaum: 1 Waffen, 2 Furor, 3 Schutz
    levelUp = { P .. "spec1", P .. "spec2", P .. "spec3", default = P .. "spec3" },
    -- Artefaktwaffen je Spezialisierung (Ben 01.12.): groß beim Stufenaufstieg und
    -- klein an der Spitze des EP-Bands, wo sie mit der Erfahrung mitwandert
    levelUpWeapons = {
        { tex = P .. "artefakt_waffen", aspect = 4 },
        { tex = P .. "artefakt_furor", aspect = 4 },
        { tex = P .. "artefakt_schutz", aspect = 4 },
        default = 1,
    },
    xpTip = {
        { tex = P .. "artefakt_waffen", aspect = 4 },
        { tex = P .. "artefakt_furor", aspect = 4 },
        { tex = P .. "artefakt_schutz", aspect = 4 },
        default = 1,
    },
    combat = {
        rail = P .. "leiste", railV = { 0, 1 }, railH = 10,
        ends = P .. "wappen", endSize = 34, noFlip = true,
        colorIn = { 1.00, 0.45, 0.25 }, colorOut = { 0.55, 0.75, 1.00 },
    },
    arch = {
        pillar = P .. "pfahl", cap = P .. "kappe", noBase = true,
        banner = P .. "banner", rail = P .. "leiste", railTh = 0.26,
        capNeck = 0.34, capAspect = 2, bannerAspect = 0.5, bannerW = 1.3,
        merlonSides = "none",
        -- Ben 01.12.: Erfahrung und Ruf wie beim Druiden rechts über dem Questlog als
        -- Bänder; die Artefaktwaffen liegen bei (media/artefakt_*) für eine spätere Idee
    },
    branch = { 1, 1, 1 }, trunk = { 1, 1, 1 }, orn = { 1, 1, 1 }, vine = { 1, 1, 1 },
})
