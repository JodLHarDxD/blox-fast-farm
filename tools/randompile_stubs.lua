-- Random mode's pile (buildRandomPile), faked world: enemies with a name, a
-- root position and a spawn spot.
local clock = 0
local os = { clock = function() return clock end }
local V3 = {}
local function v3(x, y, z) return setmetatable({ X = x, Y = y, Z = z }, V3) end
V3.__index = function(v, k)
    if k == "Magnitude" then return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) end
    return nil
end
V3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__div = function(a, n) return v3(a.X / n, a.Y / n, a.Z / n) end
local Vector3 = { new = v3, zero = v3(0, 0, 0) }
local BOSS_HOLD = { ["Tyrant of the Skies"] = true }
local CFG = { Magnet = true, GrabMax = 12, RandomRadius = 750 }
local P = { randomSkip = {}, inPlaceTarget = nil }
local pileCentre, pileCur = nil, nil
local ME = { Position = v3(0, 20, 0) }
local function parts() return nil, ME end
local WORLD = {}
local function liveEnemies() return WORLD end
local function isPutBack() return false end
local function splitHeld(list) return nil, list end
local function homeOf(e) return e.home end
local function pullLimit() return 300 end
local function middleOf(pts)
    local s = v3(0, 0, 0)
    for _, p in ipairs(pts) do s = s + p end
    return s / #pts, 0
end
local function enemy(name, pos)
    return { name = name, model = { Parent = true }, hum = { Health = 100 }, root = { Position = pos }, home = pos }
end
