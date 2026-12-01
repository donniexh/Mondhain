-- How to Quest – dein Tempo (Levelplan Abschnitt 3)
-- Misst, wie lange du pro Gegner brauchst: Kampfdauer geteilt durch die Zahl
-- der Erfahrungs-Gewinne im Kampf, plus kurze Pause fürs Plündern/Weiterlaufen.
-- Gleitender Mittelwert, gespeichert pro Charakter.

local _, ns = ...
local mod = ns.NewModule("Pace")
ns.Pace = mod

local DEFAULT_KILL = 30      -- Sekunden pro Gegner, bis gemessen wurde
local DOWNTIME = 8           -- Plündern, nächsten Gegner anlaufen
local OBJECT = 20            -- Sekunden pro Objekt (anklicken, hinlaufen)
local OTHER = 60             -- Ereignis/sonstiges Ziel
local DROP = 2               -- Gegenstand: im Schnitt 2 Gegner pro Stück (50 % Drop)

local function store()
    ns.db.pace = ns.db.pace or {}
    local key = (UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
    ns.db.pace[key] = ns.db.pace[key] or { kill = DEFAULT_KILL, n = 0 }
    return ns.db.pace[key]
end

function mod.KillTime() return store().kill end
function mod.Samples() return store().n end

-- Sekunden für die restlichen Einheiten eines Ziels
function mod.WorkFor(kind, remaining)
    remaining = math.max(0, remaining or 0)
    if remaining == 0 then return 0 end
    if kind == "kill" or kind == "monster" then return remaining * mod.KillTime() end
    if kind == "item" then return remaining * mod.KillTime() * DROP end
    if kind == "object" then return remaining * OBJECT end
    return OTHER
end

local t0, kills, lastXP
local function onCombat(event)
    if event == "PLAYER_REGEN_DISABLED" then
        t0, kills, lastXP = GetTime(), 0, UnitXP("player")
    elseif t0 then
        local dur = GetTime() - t0
        if kills > 0 and dur > 1 then
            local sample = math.min(120, math.max(6, dur / kills + DOWNTIME))
            local s = store()
            s.kill = s.n == 0 and sample or (s.kill * 0.8 + sample * 0.2)
            s.n = s.n + 1
        end
        t0 = nil
    end
end

local function onXP()
    if not t0 then return end
    local xp = UnitXP("player")
    if lastXP and xp ~= lastXP then kills = kills + 1 end   -- auch über Stufenaufstieg hinweg
    lastXP = xp
end

function mod:OnEnable()
    ns.RegisterEvent("PLAYER_REGEN_DISABLED", onCombat)
    ns.RegisterEvent("PLAYER_REGEN_ENABLED", onCombat)
    ns.RegisterEvent("PLAYER_XP_UPDATE", onXP)
end
