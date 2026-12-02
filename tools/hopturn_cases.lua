-- ---------------------------------------------------------------- cases
local all = true
local function check(name, cond, detail)
    print((cond and "PASS " or "FAIL ") .. name)
    if not cond then print("  " .. tostring(detail)) all = false end
end
local ME, OTHER, T = 1, 2, NOWT

-- ONE ACCOUNT HOPS AT A TIME
check("no turn file: go", P.hopTurnWait(nil, ME, T) == 0)
check("my own turn: go", P.hopTurnWait({ uid = ME, at = T - 5 }, ME, T) == 0)
check("another account hopping 5 s ago: wait 40 s", P.hopTurnWait({ uid = OTHER, at = T - 5 }, ME, T) == 40)
check("...it arrived (done): go", P.hopTurnWait({ uid = OTHER, at = T - 5, done = true }, ME, T) == 0)
check("...its turn is 45 s old (it never said done - dropped): go", P.hopTurnWait({ uid = OTHER, at = T - 45 }, ME, T) == 0)
check("a clock from the future: go", P.hopTurnWait({ uid = OTHER, at = T + 30 }, ME, T) == 0)

-- THE ROBLOX LIST
BODIES, CALLS = { page(100, nil) }, 0
local rows = robloxList(0)
check("one good page: 100 rows, one call", #rows == 100 and CALLS == 1 and E.robloxWhy == nil, #rows)

BODIES, CALLS, CLOCK = { false, "limited", page(50, nil) }, 0, 0
rows = robloxList(0)
check("429, then 'too many requests', then a list: kept trying, 50 rows", #rows == 50 and CALLS == 3, CALLS .. " " .. #rows)
check("...waited between tries (2 s, 4 s)", CLOCK >= 6, CLOCK)

BODIES, CALLS = { false, false, false }, 0
CLOCK = 100
rows = robloxList(0)
check("3 failures: the list read 2 min ago is used", #rows == 50 and string.find(E.robloxWhy or "", "s ago used", 1, true) ~= nil,
    tostring(E.robloxWhy))
check("...and the why names the failure", string.find(E.robloxWhy or "", "call failed", 1, true) ~= nil, E.robloxWhy)

BODIES, CALLS = { false, false, "limited" }, 0
CLOCK = 400
rows = robloxList(0)
check("3 failures, the old list over 3 min: nothing (no stale list)", #rows == 0, #rows)
check("...the why is Roblox's own words", string.find(E.robloxWhy or "", "Too many requests", 1, true) ~= nil, E.robloxWhy)

BODIES, CALLS = { page(100, "c1"), page(100, nil) }, 0
rows = robloxList(0)
check("two pages: both read", #rows == 200 and CALLS == 2, #rows)

print(all and "ALL PASS" or "SOME FAILED")
