-- Greifzeit – Rätsel: Grabräuber von Ahn'Qiraj (Ben 04.12.)
--
-- Isometrisches Labyrinth in Zügen. Jeder Schritt = ein Zug, danach bewegen sich
-- alle Gegner und Fallen einmal. Nichts passiert, solange man nicht zieht.
-- Truhe holen, dann zum Ausgang. Münzen sind freiwillig (Stern).
-- Steuerung nur mit der Maus: Klick = Schritt bzw. Weg laufen, Klick aufs eigene Feld = warten,
-- Rechtsklick = Zurück, Rechts ziehen = Ansicht verschieben, Mausrad = Zoom.

local K = GreifzeitRaetselKit
local MEDIA = "Interface\\AddOns\\Greifzeit_Raetsel\\Media\\Grabraeuber\\"
local PREFIX = "GZGrab"
local T = 64                    -- Kachelbreite bei Zoom 1 (Bilder 128×128, halbe Größe)
local HW, HH = T / 2, T / 4
local SPLINTER_STAR, SPLINTER_DAY = 50, 200

local DIRS = { n = { -1, 0 }, s = { 1, 0 }, w = { 0, -1 }, o = { 0, 1 } }
local OPP = { n = "s", s = "n", w = "o", o = "w" }
local MOVES = { "n", "s", "w", "o", "x" }
local STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:13|t"
local NOSTAR = "|cff555555o|r"

---------------------------------------------------------------------------
-- Level
-- #  Wand        .  Boden       S  Start        E  Ausgang     T  Truhe
-- $  Münze       B  Steinblock  P  Druckplatte  D  Tür (offen, solange alle Platten belegt)
-- ~  Treibsand   ^  Speerfalle  F  Fackel       O  Säule
-- en: { Typ, Zeile, Spalte, Richtung n/s/w/o }  Typen: skarab, anubis, mumie
-- trap = { Takt, davon an }  off = { ["Zeile,Spalte"] = Versatz }
-- wurm = { {Zeile, Spalte}, ... }  (markiert, taucht im nächsten Zug dort auf, dann das nächste Feld)
-- gaze = { "z4", "s6", ... }  Auge von C'Thun: Zeile (z) von Osten, Spalte (s) von Süden
---------------------------------------------------------------------------
local CHAPTERS = {
    { name = "Ruinen", levels = {
        { name = "Der Eingang", par = 0, tip = "Der Skarabäus läuft nur hin und her. Warte (Klick auf dich), bis die Bahn frei ist.",
          map = {
            "########",
            "#S...#$#",
            "#.##.#.#",
            "#......#",
            "##.#.###",
            "#$.#..T#",
            "#E.....#",
            "########" },
          en = { { "skarab", 4, 2, "o" } } },
        { name = "Schwerer Stein", par = 0, tip = "Schieb den Block auf die Druckplatte – solange er dort liegt, bleibt die Tür offen.",
          map = {
            "#########",
            "#S..#..T#",
            "#...D...#",
            "#.#######",
            "#..~.B.P#",
            "#.......#",
            "#$#.###.#",
            "#..E....#",
            "#########" } },
        { name = "Die Mumie erwacht", par = 0, tip = "Die Mumie folgt dir, sobald sie dich in gerader Linie sieht. Säulen verdecken die Sicht.",
          map = {
            "#########",
            "#S...O..#",
            "#.#.#...#",
            "#...$.O.#",
            "#O#.#.#.#",
            "#.....#.#",
            "#.#O#...#",
            "#E..^..T#",
            "#########" },
          en = { { "mumie", 6, 6, "w" } }, trap = { 3, 1 } },
    } },
    { name = "Tempel", levels = {
        { name = "Die Wächter", par = 0, tip = "Anubisath-Wächter laufen zwei Felder je Zug geradeaus und drehen an Wänden um.",
          map = {
            "#########",
            "#S......#",
            "#.#.#.#.#",
            "#.......#",
            "#.#.#.#.#",
            "#$......#",
            "#.#.#.#.#",
            "#E.....T#",
            "#########" },
          en = { { "anubis", 4, 2, "o" }, { "anubis", 6, 8, "w" } } },
        { name = "Fackelschein", par = 0, tip = "Skarabäen meiden die Felder rund um eine Fackel.",
          map = {
            "#########",
            "#S.....$#",
            "#.#####.#",
            "#...F...#",
            "#.#####.#",
            "#.......#",
            "###.#.###",
            "#E..T...#",
            "#########" },
          en = { { "skarab", 4, 2, "o" }, { "skarab", 6, 2, "o" } } },
        { name = "Speerkammer", par = 0, tip = "Speerfallen stechen im Takt: zwei Züge aus, einer an.",
          map = {
            "##########",
            "#S.^.^..$#",
            "#.######.#",
            "#.#T.D...#",
            "#.####.#.#",
            "#P..B..#.#",
            "#.####...#",
            "#E.^^^...#",
            "##########" },
          en = { { "skarab", 3, 9, "s" } }, trap = { 3, 1 }, off = { ["8,4"] = 1, ["8,6"] = 2, ["2,6"] = 1 } },
    } },
    { name = "C'Thuns Kammer", levels = {
        { name = "Sandwürmer", par = 0, tip = "Ein Sandwirbel zeigt, wo der Wurm im nächsten Zug auftaucht.",
          map = {
            "#########",
            "#S......#",
            "#.#.#.#.#",
            "#.......#",
            "#.#.#.#.#",
            "#...$...#",
            "#.#.#.#.#",
            "#E.....T#",
            "#########" },
          wurm = { { 4, 4 }, { 4, 6 }, { 6, 6 }, { 6, 4 }, { 8, 5 }, { 2, 5 } } },
        { name = "Treibende Dünen", par = 0, tip = "Auf Treibsand rutschst du ein Feld weiter – plane den Halt.",
          map = {
            "##########",
            "#S.~~~..$#",
            "#..#..#..#",
            "#.O....O.#",
            "#~~#..#~~#",
            "#........#",
            "#.##..##.#",
            "#E......T#",
            "##########" },
          en = { { "anubis", 6, 2, "o" } }, wurm = { { 3, 5 }, { 4, 6 }, { 6, 5 }, { 8, 4 } } },
        { name = "Das Auge von C'Thun", par = 0, boss = true,
          tip = "Das Auge blickt reihum über eine Zeile oder Spalte (lila = nächster Blick). Säulen geben Deckung.",
          map = {
            "##########",
            "#S.......#",
            "#.O..O..O#",
            "#........#",
            "#O..O..O.#",
            "#........#",
            "#.O..O...#",
            "#E......T#",
            "##########" },
          gaze = { "z4", "s3", "z6", "s6", "z2", "s8", "z8", "s5" } },
    } },
}
-- Zugvorgaben (dritter Stern): beste Lösung mit allen Münzen + 4 (per Löser geprüft)
local PAR = { ["1-1"] = 35, ["1-2"] = 38, ["1-3"] = 25, ["2-1"] = 24, ["2-2"] = 22, ["2-3"] = 50,
    ["3-1"] = 22, ["3-2"] = 20, ["3-3"] = 26 }

---------------------------------------------------------------------------
-- Spiellogik (rein, ohne Fenster – auch für den Löser)
---------------------------------------------------------------------------
local function idx(L, r, c) return (r - 1) * L.cols + c end
local function rc(L, i) return math.floor((i - 1) / L.cols) + 1, (i - 1) % L.cols + 1 end
local function inside(L, r, c) return r >= 1 and c >= 1 and r <= L.rows and c <= L.cols end
local function gcd(a, b) while b > 0 do a, b = b, a % b end return a end
local function lcm(a, b) return math.floor(a / gcd(a, b)) * b end

local function parse(def)
    local L = { def = def, rows = #def.map, cols = #def.map[1], cell = {}, coins = {}, blocks = {}, plates = {},
        doors = {}, traps = {}, torchNear = {}, torches = {}, pillars = {}, en = {}, off = {}, nCoins = 0 }
    for r, row in ipairs(def.map) do
        for c = 1, L.cols do
            local ch = row:sub(c, c)
            local i = idx(L, r, c)
            if ch == "S" then L.start = i; ch = "."
            elseif ch == "T" then L.chest = i; ch = "."
            elseif ch == "$" then L.coins[i] = true; L.nCoins = L.nCoins + 1; ch = "."
            elseif ch == "B" then L.blocks[i] = true; ch = "."
            elseif ch == "E" then L.exit = i
            elseif ch == "P" then L.plates[#L.plates + 1] = i
            elseif ch == "D" then L.doors[#L.doors + 1] = i
            elseif ch == "^" then L.traps[i] = true
            elseif ch == "F" then L.torches[#L.torches + 1] = i
            elseif ch == "O" then L.pillars[#L.pillars + 1] = i
            elseif ch == "" then ch = "#" end
            L.cell[i] = ch
        end
    end
    L.start = L.start or L.exit
    for _, t in ipairs(L.torches) do
        local r, c = rc(L, t)
        for _, d in pairs(DIRS) do
            if inside(L, r + d[1], c + d[2]) then L.torchNear[idx(L, r + d[1], c + d[2])] = true end
        end
    end
    for _, e in ipairs(def.en or {}) do L.en[#L.en + 1] = { k = e[1], p = idx(L, e[2], e[3]), d = e[4] or "o" } end
    L.trap = def.trap or { 3, 1 }
    for k, v in pairs(def.off or {}) do
        local r, c = k:match("(%d+),(%d+)")
        L.off[idx(L, tonumber(r), tonumber(c))] = v
    end
    if def.wurm then
        L.spots = {}
        for _, s in ipairs(def.wurm) do L.spots[#L.spots + 1] = idx(L, s[1], s[2]) end
    end
    if def.gaze then
        L.gaze = {}
        for _, g in ipairs(def.gaze) do L.gaze[#L.gaze + 1] = { g:sub(1, 1), tonumber(g:sub(2)) } end
    end
    local cyc = 1
    if next(L.traps) then cyc = lcm(cyc, L.trap[1]) end
    if L.spots then cyc = lcm(cyc, 2 * #L.spots) end
    if L.gaze then cyc = lcm(cyc, #L.gaze) end
    L.cycle = cyc
    return L
end

local function newState(L)
    local st = { p = L.start, turn = 0, moves = 0, en = {}, blocks = {}, coins = {}, chest = false }
    for i, e in ipairs(L.en) do st.en[i] = { k = e.k, p = e.p, d = e.d } end
    for k in pairs(L.blocks) do st.blocks[k] = true end
    for k in pairs(L.coins) do st.coins[k] = true end
    return st
end

local function copy(st)
    local n = {}
    for k, v in pairs(st) do n[k] = v end
    n.en, n.blocks, n.coins = {}, {}, {}
    for i, e in ipairs(st.en) do n.en[i] = { k = e.k, p = e.p, d = e.d } end
    for k in pairs(st.blocks) do n.blocks[k] = true end
    for k in pairs(st.coins) do n.coins[k] = true end
    n.pushed, n.gotCoin, n.slid = nil, nil, nil
    return n
end

-- Sandwurm: gerader Zug = Wirbel markiert, ungerader = aufgetaucht
local function wormAt(L, turn)
    if not L.spots then return nil, nil end
    local k = math.floor(turn / 2) % #L.spots + 1
    if turn % 2 == 0 then return L.spots[k], nil end
    return nil, L.spots[k]
end

local function trapOn(L, i, turn)
    local tr = L.trap
    return ((turn + (L.off[i] or 0)) % tr[1]) >= tr[1] - tr[2]
end

local function gazeAt(L, turn)
    if not L.gaze then return nil end
    return L.gaze[turn % #L.gaze + 1]
end

local function enemyAt(st, i, except)
    for _, e in ipairs(st.en) do if e.p == i and e ~= except then return e end end
end

local function doorsOpen(L, st)
    for _, pl in ipairs(L.plates) do
        if not (st.p == pl or st.blocks[pl] or enemyAt(st, pl)) then return false end
    end
    return true
end

-- fest: Wand, Säule, Fackel, Block, geschlossene Tür (eine besetzte Tür bleibt offen)
local function solid(L, st, i, open)
    local ch = L.cell[i]
    if ch == "#" or ch == "O" or ch == "F" then return true end
    if st.blocks[i] then return true end
    if ch == "D" and not open and st.p ~= i and not enemyAt(st, i) then return true end
    return false
end

-- Sichtlinie a → b (gerade, nichts Festes dazwischen); liefert die Richtung
local function sight(L, st, a, b, open)
    local ar, ac = rc(L, a)
    local br, bc = rc(L, b)
    local dk
    if ar == br and ac ~= bc then dk = bc > ac and "o" or "w"
    elseif ac == bc and ar ~= br then dk = br > ar and "s" or "n"
    else return nil end
    local d = DIRS[dk]
    local r, c = ar + d[1], ac + d[2]
    while not (r == br and c == bc) do
        if solid(L, st, idx(L, r, c), open) then return nil end
        r, c = r + d[1], c + d[2]
    end
    return dk
end

local function enemyNext(L, st, e, dk, open, emerged)
    local r, c = rc(L, e.p)
    local d = DIRS[dk]
    if not inside(L, r + d[1], c + d[2]) then return nil end
    local t = idx(L, r + d[1], c + d[2])
    if solid(L, st, t, open) or L.cell[t] == "~" or enemyAt(st, t, e) or t == emerged then return nil end
    if e.k == "skarab" and L.torchNear[t] then return nil end
    return t
end

local function moveEnemies(L, st)
    local open = doorsOpen(L, st)
    local _, emerged = wormAt(L, st.turn)
    for _, e in ipairs(st.en) do
        if e.k == "skarab" then
            local t = enemyNext(L, st, e, e.d, open, emerged)
            if not t then e.d = OPP[e.d]; t = enemyNext(L, st, e, e.d, open, emerged) end
            if t then e.p = t end
        elseif e.k == "anubis" then
            for _ = 1, 2 do
                local t = enemyNext(L, st, e, e.d, open, emerged)
                if not t then e.d = OPP[e.d]; break end
                e.p = t
                if t == st.p then break end
            end
        elseif e.k == "mumie" then
            local dk = sight(L, st, e.p, st.p, open)
            if dk then
                e.d = dk
                local t = enemyNext(L, st, e, dk, open, emerged)
                if t then e.p = t end
            end
        end
        if e.p == st.p and not st.dead then
            st.dead = e.k == "mumie" and "Die Mumie hat dich!" or e.k == "anubis" and "Der Wächter hat dich erwischt!"
                or "Ein Skarabäus hat dich gebissen!"
        end
        open = doorsOpen(L, st)
    end
end

-- Auge: Spieler in der Zeile/Spalte und keine Deckung zwischen ihm und dem Rand (Osten bzw. Süden)
local function gazeHits(L, st, g, p)
    local r, c = rc(L, p)
    if g[1] == "z" then
        if r ~= g[2] then return false end
        for cc = c + 1, L.cols - 1 do if solid(L, st, idx(L, r, cc), true) then return false end end
        return true
    end
    if c ~= g[2] then return false end
    for rr = r + 1, L.rows - 1 do if solid(L, st, idx(L, rr, c), true) then return false end end
    return true
end

-- Ein Zug. dk = n/s/w/o oder x (warten). Ungültig → nil.
local function step(L, st, dk)
    if st.dead or st.won then return nil end
    local n = copy(st)
    if dk ~= "x" then
        local open = doorsOpen(L, n)
        local d = DIRS[dk]
        local r, c = rc(L, n.p)
        if not inside(L, r + d[1], c + d[2]) then return nil end
        local t = idx(L, r + d[1], c + d[2])
        if n.blocks[t] then
            local br, bc = r + 2 * d[1], c + 2 * d[2]
            if not inside(L, br, bc) then return nil end
            local b = idx(L, br, bc)
            if solid(L, n, b, open) or enemyAt(n, b) or n.coins[b] or (b == L.chest and not n.chest)
                or b == L.exit then return nil end
            n.blocks[t] = nil
            n.blocks[b] = true
            n.pushed = { t, b }
        elseif solid(L, n, t, open) then
            return nil
        end
        n.p = t
        for _ = 1, 20 do                       -- Treibsand: weiterrutschen
            if L.cell[n.p] ~= "~" or enemyAt(n, n.p) then break end
            local r2, c2 = rc(L, n.p)
            if not inside(L, r2 + d[1], c2 + d[2]) then break end
            local s = idx(L, r2 + d[1], c2 + d[2])
            if solid(L, n, s, doorsOpen(L, n)) then break end
            n.p = s
            n.slid = true
        end
        n.last = dk
    end
    n.moves = n.moves + 1
    local _, em = wormAt(L, n.turn)
    if em == n.p then n.dead = "Der Sandwurm!" return n end
    if enemyAt(n, n.p) then n.dead = "Erwischt!" return n end
    if n.coins[n.p] then n.coins[n.p] = nil; n.gotCoin = true end
    if n.p == L.chest and not n.chest then n.chest = true; n.gotChest = true else n.gotChest = nil end
    if n.p == L.exit and n.chest then n.won = true return n end
    n.turn = n.turn + 1
    moveEnemies(L, n)
    if n.dead then return n end
    if L.traps[n.p] and trapOn(L, n.p, n.turn) then n.dead = "Die Speerfalle!" return n end
    _, em = wormAt(L, n.turn)
    if em == n.p then n.dead = "Der Sandwurm!" return n end
    local g = gazeAt(L, n.turn)
    if g and gazeHits(L, n, g, n.p) then n.dead = "Das Auge von C'Thun hat dich gesehen!" return n end
    return n
end

local function stateKey(L, st, coins)
    local t = { st.p, st.turn % L.cycle, st.chest and 1 or 0 }
    for _, e in ipairs(st.en) do t[#t + 1] = e.p .. e.d end
    local b = {}
    for k in pairs(st.blocks) do b[#b + 1] = k end
    table.sort(b)
    t[#t + 1] = table.concat(b, ",")
    if coins then
        local cs = {}
        for k in pairs(st.coins) do cs[#cs + 1] = k end
        table.sort(cs)
        t[#t + 1] = table.concat(cs, ",")
    end
    return table.concat(t, "|")
end

-- Breitensuche: kürzeste Zugfolge zum Ausgang (wantCoins: mit allen Münzen). Liefert Liste oder nil, Knoten.
local function solve(L, st0, wantCoins, limit)
    limit = limit or 300000
    local seen = { [stateKey(L, st0, wantCoins)] = true }
    local queue, head = { { st = st0 } }, 1
    while head <= #queue do
        local node = queue[head]
        head = head + 1
        for _, dk in ipairs(MOVES) do
            local n = step(L, node.st, dk)
            if n and not n.dead then
                if n.won then
                    if not wantCoins or next(n.coins) == nil then
                        local path = { dk }
                        local q = node
                        while q.dk do table.insert(path, 1, q.dk); q = q.up end
                        return path, #queue
                    end
                else
                    local k = stateKey(L, n, wantCoins)
                    if not seen[k] then
                        seen[k] = true
                        queue[#queue + 1] = { st = n, dk = dk, up = node }
                        if #queue > limit then return nil, #queue end
                    end
                end
            end
        end
    end
    return nil, #queue
end

-- Weg für Klicks auf entfernte Felder (nur freie Felder, keine Gegner, kein Treibsand)
local function findPath(L, st, target)
    if target == st.p then return {} end
    local open = doorsOpen(L, st)
    local prev = { [st.p] = false }
    local q, h = { st.p }, 1
    while h <= #q do
        local cur = q[h]
        h = h + 1
        local r, c = rc(L, cur)
        for _, dk in ipairs({ "n", "o", "s", "w" }) do
            local d = DIRS[dk]
            if inside(L, r + d[1], c + d[2]) then
                local t = idx(L, r + d[1], c + d[2])
                if prev[t] == nil and not solid(L, st, t, open) and not enemyAt(st, t)
                    and (L.cell[t] ~= "~" or t == target) then
                    prev[t] = { cur, dk }
                    if t == target then
                        local path, x = {}, t
                        while prev[x] do table.insert(path, 1, prev[x][2]); x = prev[x][1] end
                        return path
                    end
                    q[#q + 1] = t
                end
            end
        end
    end
end

---------------------------------------------------------------------------
-- Tägliches Grab: Labyrinth aus dem Tagessamen, für alle gleich
---------------------------------------------------------------------------
local function genDaily(seed)
    for salt = 0, 30 do
        local rnd = K.rng(seed * 31 + salt * 7919 + 17)
        local N = 11
        local g = {}
        for r = 1, N do g[r] = {} for c = 1, N do g[r][c] = "#" end end
        local stack = { { 2, 2 } }
        g[2][2] = "."
        while #stack > 0 do
            local cur = stack[#stack]
            local opts = {}
            for _, d in ipairs({ { -2, 0 }, { 2, 0 }, { 0, -2 }, { 0, 2 } }) do
                local r, c = cur[1] + d[1], cur[2] + d[2]
                if r >= 2 and c >= 2 and r <= N - 1 and c <= N - 1 and g[r][c] == "#" then opts[#opts + 1] = { r, c } end
            end
            if #opts == 0 then
                stack[#stack] = nil
            else
                local nx = opts[rnd(#opts)]
                g[(cur[1] + nx[1]) / 2][(cur[2] + nx[2]) / 2] = "."
                g[nx[1]][nx[2]] = "."
                stack[#stack + 1] = nx
            end
        end
        -- ein paar Schleifen
        for _ = 1, 7 do
            local r, c = rnd(N - 2) + 1, rnd(N - 2) + 1
            if g[r][c] == "#" and ((r % 2 == 0 and c % 2 == 1) or (r % 2 == 1 and c % 2 == 0)) then g[r][c] = "." end
        end
        -- Abstände vom Start
        local dist, q, h = { ["2,2"] = 0 }, { { 2, 2 } }, 1
        local far, farD = { 2, 2 }, 0
        while h <= #q do
            local cur = q[h]; h = h + 1
            local dd = dist[cur[1] .. "," .. cur[2]]
            if dd > farD then far, farD = cur, dd end
            for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
                local r, c = cur[1] + d[1], cur[2] + d[2]
                if g[r][c] ~= "#" and not dist[r .. "," .. c] then dist[r .. "," .. c] = dd + 1; q[#q + 1] = { r, c } end
            end
        end
        local function nb(r, c)
            local n = 0
            for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do if g[r + d[1]][c + d[2]] ~= "#" then n = n + 1 end end
            return n
        end
        g[2][2] = "E"
        g[far[1]][far[2]] = "T"
        local free = {}
        for r = 2, N - 1 do for c = 2, N - 1 do
            if g[r][c] == "." and (dist[r .. "," .. c] or 0) >= 3 then free[#free + 1] = { r, c } end
        end end
        local function take(pred)
            for _ = 1, 40 do
                if #free == 0 then return nil end
                local k = rnd(#free)
                local f = free[k]
                if pred(f[1], f[2]) then table.remove(free, k); return f end
            end
        end
        for _ = 1, 3 do
            local f = take(function(r, c) return nb(r, c) == 1 end)
            if f then g[f[1]][f[2]] = "$" end
        end
        for _ = 1, 3 do
            local f = take(function(r, c) return nb(r, c) == 2 end)
            if f then g[f[1]][f[2]] = "^" end
        end
        local en = {}
        for _ = 1, 2 do
            local f = take(function(r, c)
                return (g[r][c - 1] ~= "#" and g[r][c + 1] ~= "#") or (g[r - 1][c] ~= "#" and g[r + 1][c] ~= "#")
            end)
            if f then
                local horiz = g[f[1]][f[2] - 1] ~= "#" and g[f[1]][f[2] + 1] ~= "#"
                en[#en + 1] = { "skarab", f[1], f[2], horiz and "o" or "s" }
            end
        end
        if seed % 2 == 1 then
            local f = take(function(r, c) return (dist[r .. "," .. c] or 0) >= 8 end)
            if f then en[#en + 1] = { "mumie", f[1], f[2], "w" } end
        end
        local map = {}
        for r = 1, N do map[r] = table.concat(g[r]) end
        local def = { name = "Tägliches Grab", map = map, en = en, trap = { 3, 1 }, daily = true }
        local L = parse(def)
        local path = solve(L, newState(L), false, 60000)
        if path then
            def.par = #path + 4
            def.best = #path
            return def
        end
    end
    -- Notfall: ohne Gegner
    local def = { name = "Tägliches Grab", map = { "#######", "#E...$#", "#.###.#", "#....T#", "#######" }, par = 12, daily = true }
    return def
end

---------------------------------------------------------------------------
-- Spielstand
---------------------------------------------------------------------------
local db
local function G()
    db = K.db()
    db.grab = db.grab or {}
    local g = db.grab
    g.stars = g.stars or {}
    g.best = g.best or {}
    g.chap = g.chap or {}
    g.daily = g.daily or {}
    g.board = g.board or {}
    if g.routes == nil then g.routes = true end
    return g
end

local function levelKey(ch, lv) return ch .. "-" .. lv end
local function starsOf(key)
    local s = G().stars[key]
    return s and ((s.e and 1 or 0) + (s.c and 1 or 0) + (s.z and 1 or 0)) or 0
end
local function starText(s)
    s = s or {}
    return (s.e and STAR or NOSTAR) .. (s.c and STAR or NOSTAR) .. (s.z and STAR or NOSTAR)
end
local function unlocked(ch, lv)
    local g = G()
    if g.allOpen or lv == 1 then return true end
    local s = g.stars[levelKey(ch, lv - 1)]
    return s and s.e
end

local function shortName(n)
    if not n then return "?" end
    if Ambiguate then return Ambiguate(n, "short") end
    return (n:gsub("%-.*", ""))
end

local function send(msg)
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
    local chan = (IsInRaid and IsInRaid()) and "RAID" or (IsInGroup and IsInGroup()) and "PARTY" or nil
    if chan then pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, chan) end
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local win, view, board, floorF
local L, st, hist = nil, nil, {}
local cur = { ch = 1, lv = 1 }            -- daily = true für das Tägliche Grab
local ui = { zoom = 1, px = 0, py = 0, layers = {}, sprites = {}, statics = {}, floor = {}, hl = {}, lines = {},
    anim = {}, queue = {}, wait = 0, done = false, over = false }
local render, loadLevel, showDone

local function cellXY(i)
    local r, c = rc(L, i)
    return (c - r) * HW + L.rows * HW, (c + r - 2) * HH + 0.75 * T
end
local function diag(i) local r, c = rc(L, i) return r + c - 2 end

local function layer(d)
    local f = ui.layers[d]
    if not f then
        f = CreateFrame("Frame", nil, board)
        f:SetAllPoints()
        f.pool, f.n = {}, 0
        ui.layers[d] = f
    end
    f:SetFrameLevel(board:GetFrameLevel() + 2 + 2 * d)
    return f
end

local function poolTex(f, layerName, sub)
    f.n = f.n + 1
    local t = f.pool[f.n]
    if not t then
        t = f:CreateTexture(nil, layerName or "ARTWORK", nil, sub or 0)
        f.pool[f.n] = t
    end
    t:SetDrawLayer(layerName or "ARTWORK", sub or 0)
    t:Show()
    t:SetVertexColor(1, 1, 1, 1)
    t:SetAlpha(1)
    t:SetBlendMode("BLEND")
    return t
end

local function placeTile(t, i, file)
    local x, y = cellXY(i)
    t:SetTexture(MEDIA .. file)
    t:SetSize(T, T)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", board, "TOPLEFT", x - HW, -(y - 0.75 * T))
end

-- Figuren und Blöcke: eigene Rahmen, Ebene je Diagonale
local function sprite(n)
    local f = ui.sprites[n]
    if not f then
        f = CreateFrame("Frame", nil, board)
        f.shadow = f:CreateTexture(nil, "BACKGROUND")
        f.shadow:SetTexture(K.CIRCLE)
        f.tex = f:CreateTexture(nil, "ARTWORK")
        f.tex:SetAllPoints()
        f.txt = K.text(f, 15, K.YELL)
        f.txt:SetPoint("CENTER", 0, 0)
        ui.sprites[n] = f
    end
    return f
end

local function setupSprite(f, file, size, yoff, letter, col)
    f:SetSize(size, size)
    f.yoff = yoff
    if file then
        f.tex:SetTexture(MEDIA .. file)
        f.tex:SetVertexColor(1, 1, 1, 1)
        f.txt:SetText("")
    else
        f.tex:SetTexture(K.CIRCLE)
        f.tex:SetVertexColor(col[1], col[2], col[3], 1)
        f.txt:SetText(letter or "")
    end
    f.shadow:ClearAllPoints()
    f.shadow:SetSize(size * 0.62, size * 0.2)
    f.shadow:SetPoint("BOTTOM", f, "BOTTOM", 0, -size * 0.06)
    f.shadow:SetVertexColor(0, 0, 0, 0.5)
    f.shadow:SetShown(yoff ~= nil and file ~= "Iso_Steinblock")
    f:SetAlpha(1)
    f:Show()
end

local function setSpritePos(f, x, y, d)
    f.x, f.y = x, y
    f:ClearAllPoints()
    f:SetPoint("BOTTOM", board, "TOPLEFT", x, -(y + f.yoff))
    if d then f:SetFrameLevel(board:GetFrameLevel() + 3 + 2 * d) end
end

local function moveSprite(f, i, glide)
    local x, y = cellXY(i)
    local d = diag(i)
    if glide and f.x and (f.x ~= x or f.y ~= y) and f.cell then
        local d0 = diag(f.cell)
        ui.anim[f] = { x0 = f.x, y0 = f.y, x1 = x, y1 = y, t = 0, d = math.max(d, d0), dEnd = d }
        f:SetFrameLevel(board:GetFrameLevel() + 3 + 2 * math.max(d, d0))
    else
        ui.anim[f] = nil
        setSpritePos(f, x, y, d)
    end
    f.cell = i
end

local function hl(i, r, g, b, a)
    local t = poolTex(floorF, "OVERLAY", 2)
    placeTile(t, i, "Iso_Boden")
    t:SetBlendMode("ADD")
    t:SetVertexColor(r, g, b, a)
    ui.hl[#ui.hl + 1] = t
    return t
end

local function line(x0, y0, x1, y1, col)
    ui.nLine = ui.nLine + 1
    local ln = ui.lines[ui.nLine]
    if not ln then
        ln = floorF:CreateLine(nil, "OVERLAY", nil, 3)
        ln:SetThickness(2)
        ui.lines[ui.nLine] = ln
    end
    ln:SetColorTexture(col[1], col[2], col[3], 0.85)
    ln:SetStartPoint("TOPLEFT", board, x0, -y0)
    ln:SetEndPoint("TOPLEFT", board, x1, -y1)
    ln:Show()
end

-- Was steht wo? Statische Teile beim Laden des Levels
local function buildBoard()
    for _, f in pairs(ui.layers) do
        for k = 1, f.n do f.pool[k]:Hide() end
        f.n = 0
    end
    for k = 1, floorF.n do floorF.pool[k]:Hide() end
    floorF.n = 0
    for _, f in pairs(ui.sprites) do f:Hide(); f.cell, f.x = nil, nil end
    wipe(ui.anim)
    ui.walls, ui.trapTex, ui.doorTex = {}, {}, {}
    board:SetSize((L.rows + L.cols) * HW, (L.rows + L.cols - 2) * HH + T)
    for i = 1, L.rows * L.cols do
        local ch = L.cell[i]
        local r, c = rc(L, i)
        if ch ~= "#" then
            local t = poolTex(floorF, "ARTWORK", 0)
            local file = ((r * 3 + c * 5) % 7 == 0) and "Iso_Boden2" or "Iso_Boden"
            if ch == "~" then file = "Iso_Treibsand"
            elseif ch == "P" then file = "Iso_Druckplatte"
            elseif ch == "E" then file = "Iso_Ausgang"
            elseif ch == "^" then file = "Iso_Speerfalle_aus"; ui.trapTex[i] = t end
            placeTile(t, i, file)
        end
        if ch == "#" or ch == "O" or ch == "D" then
            local t = poolTex(layer(diag(i)), "ARTWORK", 0)
            placeTile(t, i, ch == "O" and "Iso_Saeule" or "Iso_Wand")
            if ch == "D" then t:SetVertexColor(0.85, 0.55, 0.35, 1); ui.doorTex[i] = t end
            ui.walls[i] = t
        end
    end
    ui.floorN = floorF.n
    -- Figuren: 1 Spieler, 2.. Gegner, dann Münzen, Truhe, Fackeln, Blöcke, Wurm
    local n = 1
    local function add(file, size, yoff, letter, col)
        local f = sprite(n)
        n = n + 1
        setupSprite(f, file, size, yoff, letter, col)
        return f
    end
    ui.player = add("Fig_Schatzjaeger", T * 1.05, HH * 0.35)
    ui.enemy = {}
    for k, e in ipairs(st.en) do
        if e.k == "skarab" then ui.enemy[k] = add("Fig_Murloc", T * 0.85, HH * 0.35)
        elseif e.k == "anubis" then ui.enemy[k] = add("Fig_Naga", T * 1.1, HH * 0.3)
        else ui.enemy[k] = add(nil, T * 0.55, HH * 0.9, "M", { 0.75, 0.7, 0.55 }) end
    end
    ui.coin = {}
    for i in pairs(L.coins) do ui.coin[i] = add("Fig_Muenze", T * 0.45, HH * 0.6); moveSprite(ui.coin[i], i) end
    ui.chest = L.chest and add("Fig_Truhe", T * 0.7, HH * 0.4)
    if ui.chest then moveSprite(ui.chest, L.chest) end
    for _, i in ipairs(L.torches) do
        local f = add(nil, T * 0.5, HH * 0.9, "F", { 1, 0.55, 0.1 })
        moveSprite(f, i)
    end
    ui.block = {}
    for i in pairs(st.blocks) do
        local f = add("Iso_Steinblock", T, HH)
        moveSprite(f, i)
        ui.block[#ui.block + 1] = f
    end
    ui.worm = L.spots and add("Fig_Tentakel", T * 1.0, HH * 0.3)
    ui.eye = nil
    if L.gaze then
        ui.eye = add("Fig_Hydra", T * 2.2, 0)
        ui.eye:ClearAllPoints()
        ui.eye:SetPoint("BOTTOMRIGHT", board, "TOPRIGHT", 10, -T * 1.6)
        ui.eye:SetFrameLevel(board:GetFrameLevel() + 1)
    end
    for k = n, #ui.sprites do ui.sprites[k]:Hide() end
    moveSprite(ui.player, st.p)
    for k, e in ipairs(st.en) do moveSprite(ui.enemy[k], e.p) end
end

local function applyView()
    board:SetScale(ui.zoom)
    board:ClearAllPoints()
    board:SetPoint("CENTER", view, "CENTER", ui.px / ui.zoom, ui.py / ui.zoom)
end

local function fitView()
    local bw, bh = (L.rows + L.cols) * HW, (L.rows + L.cols - 2) * HH + T
    ui.zoom = math.max(0.5, math.min(1.6, 820 / bw, 500 / bh))
    ui.px, ui.py = 0, 0
    applyView()
end

-- Gegnerwege der nächsten Züge (Spieler bleibt stehen)
local function predict()
    local out = {}
    local s = copy(st)
    for k, e in ipairs(s.en) do out[k] = { e.p } end
    for _ = 1, 3 do
        s.turn = s.turn + 1
        s.dead = nil
        moveEnemies(L, s)
        for k, e in ipairs(s.en) do out[k][#out[k] + 1] = e.p end
    end
    return out
end

local ROUTE_COL = { skarab = { 0.3, 1, 0.45 }, anubis = { 1, 0.55, 0.2 }, mumie = { 1, 0.9, 0.6 } }

render = function()
    if not win or not L then return end
    local g = G()
    for _, t in ipairs(ui.hl) do t:Hide() end
    wipe(ui.hl)
    for k = ui.floorN + 1, floorF.n do floorF.pool[k]:Hide() end
    floorF.n = ui.floorN           -- Bodenkacheln bleiben, Markierungen kommen aus dem Pool dahinter
    for k = 1, #ui.lines do ui.lines[k]:Hide() end
    ui.nLine = 0
    local open = doorsOpen(L, st)
    -- Fallen, Türen
    for i, t in pairs(ui.trapTex) do t:SetTexture(MEDIA .. (trapOn(L, i, st.turn) and "Iso_Speerfalle_an" or "Iso_Speerfalle_aus")) end
    for i, t in pairs(ui.doorTex) do t:SetShown(not open) end
    -- Figuren
    moveSprite(ui.player, st.p, true)
    for k, e in ipairs(st.en) do moveSprite(ui.enemy[k], e.p, true) end
    for i, f in pairs(ui.coin) do f:SetShown(st.coins[i] and true or false) end
    if ui.chest then ui.chest:SetShown(not st.chest) end
    local bl = {}
    for i in pairs(st.blocks) do bl[#bl + 1] = i end
    table.sort(bl)
    -- Blöcke: geschobenen Block gleiten lassen
    local have = {}
    for _, f in ipairs(ui.block) do if f.cell then have[f.cell] = f end end
    if st.pushed and have[st.pushed[1]] and not st.blocks[st.pushed[1]] then
        moveSprite(have[st.pushed[1]], st.pushed[2], true)
    else
        local same = true
        for _, i in ipairs(bl) do if not have[i] then same = false end end
        if not same then for k, f in ipairs(ui.block) do moveSprite(f, bl[k], true) end end
    end
    -- Wurm
    local mark, em = wormAt(L, st.turn)
    if ui.worm then
        ui.worm:SetShown(em ~= nil)
        if em then moveSprite(ui.worm, em) end
        local nxt = mark or select(1, wormAt(L, st.turn + 1))
        if mark then
            local t = hl(mark, 1, 0.6, 0.15, 0.9)
            t:SetTexture(MEDIA .. "Iso_Treibsand")
        end
        if em and nxt then hl(nxt, 0.5, 0.3, 0.05, 0.35) end
    end
    -- Auge: nächster Blick lila
    local gz = gazeAt(L, st.turn + 1)
    if gz and not st.won then
        for k = 2, (gz[1] == "z" and L.cols or L.rows) - 1 do
            local i = gz[1] == "z" and idx(L, gz[2], k) or idx(L, k, gz[2])
            if L.cell[i] ~= "#" then hl(i, 0.7, 0.1, 1, gazeHits(L, st, gz, i) and 0.75 or 0.25) end
        end
    end
    -- Laufwege
    if g.routes and not st.won then
        local pr = predict()
        for k, list in ipairs(pr) do
            local col = ROUTE_COL[st.en[k].k] or ROUTE_COL.skarab
            for j = 1, #list - 1 do
                if list[j] ~= list[j + 1] then
                    local x0, y0 = cellXY(list[j])
                    local x1, y1 = cellXY(list[j + 1])
                    local sx, sy = x0 + (x1 - x0) * 0.2, y0 + (y1 - y0) * 0.2
                    local ex, ey = x0 + (x1 - x0) * 0.8, y0 + (y1 - y0) * 0.8
                    line(sx, sy, ex, ey, col)
                    -- Pfeilspitze
                    local dx, dy = ex - sx, ey - sy
                    local len = math.sqrt(dx * dx + dy * dy)
                    if len > 0 then
                        dx, dy = dx / len * 6, dy / len * 6
                        line(ex, ey, ex - dx - dy * 0.6, ey - dy + dx * 0.6, col)
                        line(ex, ey, ex - dx + dy * 0.6, ey - dy - dx * 0.6, col)
                    end
                end
            end
        end
    end
    -- Weg-Vorschau / Maus
    if ui.preview then for _, i in ipairs(ui.preview) do hl(i, 0.15, 0.7, 1, 0.35) end end
    if ui.hover and L.cell[ui.hover] and L.cell[ui.hover] ~= "#" then hl(ui.hover, 1, 1, 0.6, 0.3) end
    -- vordere Wände durchsichtig, wenn eine Figur dahinter steht
    local fig = { [st.p] = true }
    for _, e in ipairs(st.en) do fig[e.p] = true end
    if em then fig[em] = true end
    for i, t in pairs(ui.walls) do
        local r, c = rc(L, i)
        local behind = (r > 1 and fig[idx(L, r - 1, c)]) or (c > 1 and fig[idx(L, r, c - 1)])
            or (r > 1 and c > 1 and fig[idx(L, r - 1, c - 1)])
        t:SetAlpha(behind and 0.4 or 1)
    end
    for _, f in ipairs(ui.block) do
        local r, c = rc(L, f.cell)
        local behind = (r > 1 and fig[idx(L, r - 1, c)]) or (c > 1 and fig[idx(L, r, c - 1)])
            or (r > 1 and c > 1 and fig[idx(L, r - 1, c - 1)])
        f:SetAlpha(behind and 0.45 or 1)
    end
    -- Kopfzeilen
    local key = cur.daily and ("T" .. K.today()) or levelKey(cur.ch, cur.lv)
    local par = L.def.par or 0
    if cur.daily then
        win.hi:SetText(("TÄGLICHES GRAB  ·  %s"):format(K.today()))
    else
        win.hi:SetText(("KAPITEL %d · %s  –  %d-%d %s   %s"):format(cur.ch, CHAPTERS[cur.ch].name:upper(), cur.ch, cur.lv,
            L.def.name, starText(g.stars[key])))
    end
    local nc = 0
    for _ in pairs(st.coins) do nc = nc + 1 end
    local parts = {
        ("ZÜGE %d / %d"):format(st.moves, par),
        ("MÜNZEN %d/%d"):format(L.nCoins - nc, L.nCoins),
        st.chest and "|cffffd100TRUHE: JA|r" or "TRUHE: NOCH NICHT",
    }
    if g.best[key] then parts[#parts + 1] = ("BESTE %d"):format(g.best[key]) end
    if cur.daily then
        local b = g.board[K.today()] or {}
        local list = {}
        for name, mv in pairs(b) do list[#list + 1] = { name, mv } end
        table.sort(list, function(a, c) return a[2] < c[2] end)
        for k = 1, math.min(3, #list) do parts[#parts + 1] = ("%d. %s %d"):format(k, list[k][1], list[k][2]) end
    end
    win.sub:SetText(table.concat(parts, "   ·   "))
end

local function say(t, blink)
    win.msg:SetText(t)
    if blink then win.blink:Play() else win.blink:Stop(); win.msg:SetAlpha(1) end
end

-- Belohnung: Sterne (nur erstes Erreichen), Kapitel, Tägliches Grab
local function award()
    local g = G()
    local tv = GreifzeitRaetsel and GreifzeitRaetsel.tavern
    local nc = 0
    for _ in pairs(st.coins) do nc = nc + 1 end
    local par = L.def.par or 0
    local got = { e = true, c = nc == 0, z = st.moves <= par }
    local out = {}
    if cur.daily then
        local day = K.today()
        local key = "T" .. day
        local first = not g.daily[day]
        g.daily[day] = math.min(g.daily[day] or 9999, st.moves)
        g.best[key] = g.daily[day]
        g.board[day] = g.board[day] or {}
        g.board[day][shortName(UnitName and UnitName("player"))] = g.daily[day]
        send("D:" .. day .. ":" .. g.daily[day])
        if first and tv then
            tv.splinters(SPLINTER_DAY)
            out[#out + 1] = ("|cffffd100+%d Splitter|r (Tägliches Grab)"):format(SPLINTER_DAY)
        end
        return got, out
    end
    local key = levelKey(cur.ch, cur.lv)
    local s = g.stars[key] or {}
    local new = 0
    for _, k in ipairs({ "e", "c", "z" }) do
        if got[k] and not s[k] then s[k] = true; new = new + 1 end
    end
    g.stars[key] = s
    g.best[key] = math.min(g.best[key] or 9999, st.moves)
    if new > 0 and tv then
        tv.splinters(new * SPLINTER_STAR)
        out[#out + 1] = ("|cffffd100+%d Splitter|r (%d neue Sterne)"):format(new * SPLINTER_STAR, new)
    end
    -- Kapitel geschafft?
    local all = true
    for lv = 1, #CHAPTERS[cur.ch].levels do
        local ss = g.stars[levelKey(cur.ch, lv)]
        if not (ss and ss.e) then all = false end
    end
    if all and not g.chap[cur.ch] then
        g.chap[cur.ch] = true
        if tv then
            local name, spl = tv.qirajiHolo()
            if name then out[#out + 1] = ("|cffff8c1aKAPITEL GESCHAFFT: „%s“ als HOLO!|r"):format(name)
            else out[#out + 1] = ("|cffff8c1aKAPITEL GESCHAFFT: +%d Splitter|r"):format(spl or 0) end
        end
    end
    return got, out
end

local function afterMove(prev)
    render()
    if st.dead then
        ui.queue = {}
        K.sound("RAID_WARNING")
        say("|cffff4040" .. st.dead .. "|r  Rechtsklick oder ZURÜCK – oder NEU STARTEN.", true)
    elseif st.won then
        ui.queue = {}
        K.sound("IG_QUEST_LIST_COMPLETE")
        local got, out = award()
        render()
        showDone(got, out)
    elseif st.gotChest then
        K.sound("LOOT_WINDOW_COIN_SOUND")
        say("Die Truhe! Jetzt zum Ausgang.")
    elseif st.gotCoin then
        K.sound("LOOT_WINDOW_COIN_SOUND")
    elseif st.pushed then
        K.sound("IG_ABILITY_ICON_DROP")
    elseif prev and doorsOpen(L, prev) ~= doorsOpen(L, st) then
        say(doorsOpen(L, st) and "Die Tür geht auf." or "Die Tür schließt sich.")
    end
end

local function doStep(dk)
    if ui.done or not st then return false end
    local n = step(L, st, dk)
    if not n then return false end
    hist[#hist + 1] = st
    local prev = st
    st = n
    if not n.dead and not n.won then say("") end
    afterMove(prev)
    return true
end

local function undo()
    ui.queue = {}
    if ui.done then return end
    if #hist == 0 then return end
    st = hist[#hist]
    hist[#hist] = nil
    say("")
    render()
end

local function restart()
    ui.queue = {}
    loadLevel(cur.ch, cur.lv, cur.daily)
end

-- sichtbare Gegner (für das Anhalten beim Laufen)
local function visibleSet()
    local out, open = {}, doorsOpen(L, st)
    for k, e in ipairs(st.en) do if sight(L, st, st.p, e.p, open) then out[k] = true end end
    return out
end

local function clickCell(i)
    if not st or st.dead or st.won or ui.done then return end
    ui.queue = {}
    if i == st.p then doStep("x") return end
    local r, c = rc(L, i)
    local pr, pc = rc(L, st.p)
    if math.abs(r - pr) + math.abs(c - pc) == 1 then
        local dk = r < pr and "n" or r > pr and "s" or c < pc and "w" or "o"
        if not doStep(dk) then say("Da geht es nicht weiter.") end
        return
    end
    local path = findPath(L, st, i)
    if not path or #path == 0 then say("Kein freier Weg dorthin.") return end
    ui.queue = path
    ui.seen = visibleSet()
    ui.wait = 0
end

local function cursorCell()
    if not L then return nil end
    local left, top = board:GetLeft(), board:GetTop()
    if type(left) ~= "number" or type(top) ~= "number" then return nil end
    local es = board:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    local x, y = cx / es - left, top - cy / es
    local u = (x - L.rows * HW) / HW
    local v = (y - 0.75 * T) / HH + 2
    local c, r = math.floor((u + v) / 2 + 0.5), math.floor((v - u) / 2 + 0.5)
    if not inside(L, r, c) then return nil end
    return idx(L, r, c)
end

local function onUpdate(_, el)
    -- Gleiten
    for f, a in pairs(ui.anim) do
        a.t = a.t + el
        local k = math.min(1, a.t / 0.15)
        local x, y = a.x0 + (a.x1 - a.x0) * k, a.y0 + (a.y1 - a.y0) * k
        setSpritePos(f, x, y, k >= 1 and a.dEnd or nil)
        if k >= 1 then ui.anim[f] = nil end
    end
    -- Ansicht ziehen
    if ui.drag then
        local s = UIParent:GetEffectiveScale()
        local cx, cy = GetCursorPosition()
        local dx, dy = cx / s - ui.drag.x, cy / s - ui.drag.y
        if math.abs(dx) + math.abs(dy) > 4 then ui.drag.moved = true end
        if ui.drag.moved then
            ui.px, ui.py = ui.drag.px + dx, ui.drag.py + dy
            applyView()
        end
    end
    -- Weg laufen
    if #ui.queue > 0 then
        ui.wait = ui.wait - el
        if ui.wait <= 0 then
            ui.wait = 0.18
            local dk = table.remove(ui.queue, 1)
            if not doStep(dk) then ui.queue = {} end
            if #ui.queue > 0 and not ui.solving and st and not st.dead then
                local vis = visibleSet()
                for k in pairs(vis) do
                    if not ui.seen[k] then
                        ui.queue = {}
                        say("Gegner in Sicht – angehalten.")
                        break
                    end
                end
                ui.seen = vis
            end
            if #ui.queue == 0 then ui.solving = nil end
        end
    end
    -- Maus über dem Brett
    if view:IsMouseOver() and not ui.done then
        local h = cursorCell()
        if h ~= ui.hover then
            ui.hover = h
            ui.preview = nil
            if h and st and not st.dead and not st.won then
                local r, c = rc(L, h)
                local pr, pc = rc(L, st.p)
                if math.abs(r - pr) + math.abs(c - pc) > 1 then
                    local path = findPath(L, st, h)
                    if path then
                        ui.preview = {}
                        local x = st.p
                        for _, dk in ipairs(path) do
                            local rr, cc = rc(L, x)
                            x = idx(L, rr + DIRS[dk][1], cc + DIRS[dk][2])
                            ui.preview[#ui.preview + 1] = x
                        end
                    end
                end
            end
            render()
        end
    elseif ui.hover then
        ui.hover, ui.preview = nil, nil
        render()
    end
end

-- Level-Auswahl
local pickF
local function showPick(show)
    if not pickF then
        pickF = CreateFrame("Frame", nil, win, "BackdropTemplate")
        pickF:SetPoint("TOPLEFT", 14, -64)
        pickF:SetPoint("BOTTOMRIGHT", -14, 76)
        pickF:SetFrameLevel(win:GetFrameLevel() + 80)
        pickF:SetBackdrop({ bgFile = K.WHITE8 })
        pickF:SetBackdropColor(0.04, 0.03, 0.02, 0.96)
        pickF:EnableMouse(true)
        pickF.btn = {}
        local head = K.text(pickF, 18, K.YELL)
        head:SetPoint("TOP", 0, -14)
        head:SetText("LEVEL WÄHLEN")
        for ch, chap in ipairs(CHAPTERS) do
            local x = 40 + (ch - 1) * 260
            local t = K.text(pickF, 14, K.ORANGE)
            t:SetPoint("TOPLEFT", x, -54)
            t:SetText(("KAPITEL %d · %s"):format(ch, chap.name:upper()))
            pickF["ct" .. ch] = t
            for lv, def in ipairs(chap.levels) do
                local b = CreateFrame("Button", nil, pickF, "BackdropTemplate")
                b:SetSize(230, 44)
                b:SetPoint("TOPLEFT", x, -78 - (lv - 1) * 52)
                b:SetBackdrop({ bgFile = K.WHITE8, edgeFile = K.WHITE8, edgeSize = 2 })
                b.t = K.text(b, 11, K.CYAN, "OUTLINE")
                b.t:SetPoint("TOPLEFT", 8, -7)
                b.t:SetText(("%d-%d  %s"):format(ch, lv, def.name))
                b.s = K.text(b, 11, K.YELL, "OUTLINE")
                b.s:SetPoint("BOTTOMLEFT", 8, 6)
                b:SetHighlightTexture(K.WHITE8)
                b:GetHighlightTexture():SetVertexColor(1, 0.8, 0.3, 0.15)
                b:SetScript("OnClick", function()
                    if not unlocked(ch, lv) then say("Erst das Level davor schaffen.") return end
                    showPick(false)
                    loadLevel(ch, lv)
                end)
                pickF.btn[#pickF.btn + 1] = { b = b, ch = ch, lv = lv }
            end
        end
        local d = CreateFrame("Button", nil, pickF, "BackdropTemplate")
        d:SetSize(300, 40)
        d:SetPoint("BOTTOM", 0, 24)
        d:SetBackdrop({ bgFile = K.WHITE8, edgeFile = K.WHITE8, edgeSize = 2 })
        d:SetBackdropColor(0.25, 0.15, 0.02, 0.95)
        d:SetBackdropBorderColor(1, 0.8, 0.2, 1)
        d.t = K.text(d, 13, K.YELL, "OUTLINE")
        d.t:SetPoint("CENTER")
        d:SetScript("OnClick", function() showPick(false); loadLevel(nil, nil, true) end)
        pickF.daily = d
        pickF.note = K.text(pickF, 10, K.CYAN, "OUTLINE")
        pickF.note:SetPoint("BOTTOM", d, "TOP", 0, 10)
        pickF.note:SetText("Je Stern 50 Splitter für den Tavernenzauber (einmal) · Kapitel geschafft: eine Ahn'Qiraj-Karte als Holo")
    end
    if not show then pickF:Hide() return end
    local g = G()
    for _, e in ipairs(pickF.btn) do
        local key = levelKey(e.ch, e.lv)
        local open = unlocked(e.ch, e.lv)
        e.b:SetBackdropColor(0.1, 0.07, 0.03, open and 0.95 or 0.5)
        e.b:SetBackdropBorderColor(open and 0.95 or 0.35, open and 0.7 or 0.3, open and 0.3 or 0.25, 1)
        e.s:SetText(open and (starText(g.stars[key]) .. (g.best[key] and ("   beste %d Züge"):format(g.best[key]) or ""))
            or "|cff777777gesperrt|r")
        e.b.t:SetAlpha(open and 1 or 0.5)
    end
    for ch in ipairs(CHAPTERS) do
        pickF["ct" .. ch]:SetText(("KAPITEL %d · %s%s"):format(ch, CHAPTERS[ch].name:upper(), g.chap[ch] and ("  " .. STAR) or ""))
    end
    local day = K.today()
    pickF.daily.t:SetText(g.daily[day] and ("TÄGLICHES GRAB  ·  geschafft in %d Zügen"):format(g.daily[day])
        or "TÄGLICHES GRAB  ·  +200 Splitter")
    pickF:Show()
end

local doneF
showDone = function(got, out)
    if not doneF then
        doneF = CreateFrame("Frame", nil, win, "BackdropTemplate")
        doneF:SetSize(420, 190)
        doneF:SetPoint("CENTER", view, "CENTER", 0, 20)
        doneF:SetFrameLevel(win:GetFrameLevel() + 90)
        doneF:SetBackdrop({ bgFile = K.WHITE8, edgeFile = K.WHITE8, edgeSize = 2 })
        doneF:SetBackdropColor(0.08, 0.05, 0.02, 0.96)
        doneF:SetBackdropBorderColor(1, 0.8, 0.2, 1)
        doneF:EnableMouse(true)
        doneF.h = K.text(doneF, 20, K.YELL)
        doneF.h:SetPoint("TOP", 0, -14)
        doneF.s = K.text(doneF, 13, K.CYAN, "OUTLINE")
        doneF.s:SetPoint("TOP", doneF.h, "BOTTOM", 0, -10)
        doneF.r = K.text(doneF, 11, K.YELL, "OUTLINE")
        doneF.r:SetPoint("TOP", doneF.s, "BOTTOM", 0, -10)
        doneF.r:SetWidth(390)
        local function b(text, x, col, fn)
            local bt = CreateFrame("Button", nil, doneF, "BackdropTemplate")
            bt:SetSize(150, 28)
            bt:SetPoint("BOTTOM", x, 14)
            bt:SetBackdrop({ bgFile = K.WHITE8, edgeFile = K.WHITE8, edgeSize = 2 })
            bt:SetBackdropColor(col[1] * 0.15, col[2] * 0.15, col[3] * 0.15, 0.95)
            bt:SetBackdropBorderColor(col[1], col[2], col[3], 1)
            local t = K.text(bt, 12, col, "OUTLINE")
            t:SetPoint("CENTER")
            t:SetText(text)
            bt:SetScript("OnClick", fn)
            bt.label = t
            return bt
        end
        doneF.again = b("NOCHMAL", -82, K.CYAN, function() doneF:Hide(); ui.done = false; restart() end)
        doneF.next = b("WEITER", 82, K.GREEN, function()
            doneF:Hide()
            ui.done = false
            if cur.daily then showPick(true) return end
            local ch, lv = cur.ch, cur.lv + 1
            if lv > #CHAPTERS[ch].levels then ch, lv = ch + 1, 1 end
            if CHAPTERS[ch] then loadLevel(ch, lv) else showPick(true) end
        end)
    end
    ui.done = true
    doneF.h:SetText(cur.daily and "GRAB GEPLÜNDERT!" or "GESCHAFFT!")
    doneF.s:SetText(("%s    %d Züge (Vorgabe %d)"):format(starText(got), st.moves, L.def.par or 0))
    local tips = {}
    if not got.c then tips[#tips + 1] = "Es lagen noch Münzen herum." end
    if not got.z then tips[#tips + 1] = "Mit weniger Zügen gibt es den dritten Stern." end
    for _, o in ipairs(out) do tips[#tips + 1] = o end
    doneF.r:SetText(table.concat(tips, "\n"))
    doneF.next.label:SetText(cur.daily and "ÜBERSICHT" or "WEITER")
    doneF:Show()
    say("")
end

local function build()
    win = K.window({ name = "GreifzeitGrab", w = 860, h = 660, title = "GRABRÄUBER VON AHN'QIRAJ",
        c1 = K.ORANGE, c2 = K.YELL, bg1 = { 0.06, 0.04, 0.02 }, bg2 = { 0.16, 0.11, 0.04 }, pointKey = "grabPoint" })
    view = CreateFrame("Frame", nil, win)
    view:SetPoint("TOPLEFT", 14, -64)
    view:SetPoint("BOTTOMRIGHT", -14, 76)
    view:SetClipsChildren(true)
    view:EnableMouse(true)
    view:EnableMouseWheel(true)
    board = CreateFrame("Frame", nil, view)
    board:SetSize(10, 10)
    floorF = CreateFrame("Frame", nil, board)
    floorF:SetAllPoints()
    floorF:SetFrameLevel(board:GetFrameLevel() + 1)
    floorF.pool, floorF.n = {}, 0
    view:SetScript("OnMouseDown", function(_, button)
        if button == "RightButton" then
            local s = UIParent:GetEffectiveScale()
            local cx, cy = GetCursorPosition()
            ui.drag = { x = cx / s, y = cy / s, px = ui.px, py = ui.py, moved = false }
        end
    end)
    view:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then
            local moved = ui.drag and ui.drag.moved
            ui.drag = nil
            if not moved then undo() end
        elseif button == "LeftButton" then
            local i = cursorCell()
            if i then clickCell(i) end
        end
    end)
    view:SetScript("OnMouseWheel", function(_, delta)
        ui.zoom = math.max(0.5, math.min(2.2, ui.zoom * (delta > 0 and 1.12 or 1 / 1.12)))
        applyView()
    end)
    win:SetScript("OnUpdate", onUpdate)
    K.button(win, "ZURÜCK", 14, 110, K.CYAN, undo)
    K.button(win, "NEU STARTEN", 128, 124, K.PINK, function() if doneF then doneF:Hide() end ui.done = false; restart() end)
    ui.routeBtn = K.button(win, "LAUFWEGE: AN", 256, 128, K.GREEN, function()
        local g = G()
        g.routes = not g.routes
        ui.routeBtn.label:SetText(g.routes and "LAUFWEGE: AN" or "LAUFWEGE: AUS")
        render()
    end)
    K.button(win, "LEVEL", 388, 100, K.YELL, function() showPick(not (pickF and pickF:IsShown())) end)
    K.button(win, "TÄGLICHES GRAB", 492, 150, K.ORANGE, function()
        if pickF then pickF:Hide() end
        if doneF then doneF:Hide() end
        ui.done = false
        loadLevel(nil, nil, true)
    end)
    K.button(win, "HILFE", 646, 80, K.CYAN, function()
        say("Klick = Schritt oder Weg · Klick auf dich = warten · Rechtsklick = zurück · Rechts ziehen = verschieben · Mausrad = Zoom")
    end)
    local g = G()
    ui.routeBtn.label:SetText(g.routes and "LAUFWEGE: AN" or "LAUFWEGE: AUS")
end

local dailyCache = {}
loadLevel = function(ch, lv, daily)
    local g = G()
    local def
    if daily then
        local day = K.today()
        dailyCache[day] = dailyCache[day] or genDaily(K.daySeed(day, 4242))
        def = dailyCache[day]
        cur.daily = true
        send("Q:" .. day)
    else
        ch, lv = ch or 1, lv or 1
        def = CHAPTERS[ch].levels[lv]
        def.par = PAR[levelKey(ch, lv)] or def.par
        cur.ch, cur.lv, cur.daily = ch, lv, nil
        g.cur = levelKey(ch, lv)
    end
    L = parse(def)
    st = newState(L)
    hist = {}
    ui.queue, ui.done, ui.hover, ui.preview = {}, false, nil, nil
    if doneF then doneF:Hide() end
    buildBoard()
    fitView()
    render()
    say(def.tip or (daily and "Für alle gleich – wer braucht die wenigsten Züge?" or ""))
end

local function open()
    db = K.db()
    db.last = "grab"
    if not win then build() end
    win:Show()
    if not L then
        local g = G()
        local ch, lv = 1, 1
        if g.cur then
            local a, b = g.cur:match("(%d+)-(%d+)")
            a, b = tonumber(a), tonumber(b)
            if a and CHAPTERS[a] and CHAPTERS[a].levels[b] then ch, lv = a, b end
        end
        loadLevel(ch, lv)
    else
        render()
    end
end

---------------------------------------------------------------------------
-- Gruppen-Rangliste (Tägliches Grab)
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:SetScript("OnEvent", function(_, e, prefix, msg, _, sender)
    if e == "PLAYER_LOGIN" then
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
        return
    end
    if prefix ~= PREFIX or type(msg) ~= "string" then return end
    local g = G()
    local kind, day, n = msg:match("^(%a):([%d%-]+):?(%d*)$")
    if not kind then return end
    local who = shortName(sender)
    if kind == "D" and tonumber(n) then
        g.board[day] = g.board[day] or {}
        local v = tonumber(n)
        if not g.board[day][who] or v < g.board[day][who] then g.board[day][who] = v end
        if win and win:IsShown() and cur.daily then render() end
    elseif kind == "Q" and g.daily[day] and who ~= shortName(UnitName and UnitName("player")) then
        send("D:" .. day .. ":" .. g.daily[day])
    end
    -- alte Tage aufräumen
    local today = K.today()
    for d in pairs(g.board) do if d < today and d ~= day then g.board[d] = nil end end
end)

---------------------------------------------------------------------------
-- Befehle
---------------------------------------------------------------------------
local function chat(t) if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffffa040Grabräuber:|r " .. t) end end

SLASH_GREIFZEITGRAB1 = "/grab"
SlashCmdList.GREIFZEITGRAB = function(msg)
    msg = (msg or ""):lower()
    if msg == "loese" or msg == "löse" or msg == "loesen" then
        open()
        if not st or st.dead or st.won then chat("erst zurück oder neu starten.") return end
        local path, nodes = solve(L, st, false)
        local pathC = L.nCoins > 0 and solve(L, st, true) or path
        if not path then chat(("nicht lösbar von hier (%d Stellungen geprüft)."):format(nodes)) return end
        chat(("lösbar in %d Zügen%s (%d Stellungen). Spiele vor …"):format(#path,
            pathC and pathC ~= path and (", mit allen Münzen " .. #pathC) or "", nodes))
        ui.queue = pathC or path
        ui.solving = true
        ui.wait = 0.3
    elseif msg == "alle" then
        local g = G()
        g.allOpen = not g.allOpen
        chat("alle Level " .. (g.allOpen and "offen." or "wieder der Reihe nach."))
    elseif msg == "taeglich" or msg == "täglich" or msg == "tag" then
        open()
        loadLevel(nil, nil, true)
    else
        open()
    end
end

GreifzeitRaetsel = GreifzeitRaetsel or { open = {} }
GreifzeitRaetsel.open.grab = open
GreifzeitRaetsel.grabTest = {
    CHAPTERS = CHAPTERS, PAR = PAR, parse = parse, newState = newState, step = step, solve = solve,
    findPath = findPath, genDaily = genDaily, rc = rc, idx = idx, levelKey = levelKey, starsOf = starsOf,
    load = function(ch, lv, daily) open(); loadLevel(ch, lv, daily) end,
    state = function() return st end, level = function() return L end, setState = function(s) st = s end,
    doStep = function(dk) return doStep(dk) end, undo = function() undo() end, click = function(i) clickCell(i) end,
    tick = function(el) onUpdate(nil, el) end, ui = ui, G = G,
}
