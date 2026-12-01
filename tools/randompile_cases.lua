-- ---------------------------------------------------------------- cases
local all = true
local function check(name, cond, detail)
    print((cond and "PASS " or "FAIL ") .. name)
    if not cond then print("  " .. tostring(detail)) all = false end
end
local function names(list)
    local t = {}
    for _, e in ipairs(list) do table.insert(t, e.name) end
    return table.concat(t, ",")
end

-- 1. Random = the nearest is tagged first; the close ones pulled with it.
local m1, m2 = enemy("Isle Outlaw", v3(10, 0, 0)), enemy("Isle Outlaw", v3(30, 0, 0))
local ty = enemy("Tyrant of the Skies", v3(0, 250, 300))
WORLD = { m1, m2, ty }
local list, _, inPlace = buildRandomPile()
check("mobs nearest: piled, pulled (not in place), the Tyrant never in the ring",
    #list == 2 and not inPlace and not string.find(names(list), "Tyrant"), names(list))

-- 2. The Tyrant nearest: tagged, fought where he is (in place), alone.
ty.root.Position = v3(0, 40, 0)
list, _, inPlace = buildRandomPile()
check("the Tyrant nearest: tagged, in place, alone", #list == 1 and list[1] == ty and inPlace == true, names(list))

-- 3. Tagged = kept while he moves, even when a mob is nearer now.
P.inPlaceTarget = ty.model
ty.root.Position = v3(0, 200, 200)
list, _, inPlace = buildRandomPile()
check("tagged Tyrant kept while he flies off (no flip to a nearer mob)", #list == 1 and list[1] == ty and inPlace)

-- 4. Dead (not in the world any more): back to the mobs.
WORLD = { m1, m2 }
list, _, inPlace = buildRandomPile()
check("he is gone: back to the nearest mobs", #list == 2 and not inPlace, names(list))
P.inPlaceTarget = nil

-- 5. Out of the radius: not tagged.
local far = enemy("Tyrant of the Skies", v3(0, 0, 2000))
WORLD = { far }
list = buildRandomPile()
check("out of the radius: nobody", #list == 0)

-- 6. Him alone in range: tagged in place.
ty.root.Position = v3(100, 200, 0)
WORLD = { ty }
list, _, inPlace = buildRandomPile()
check("alone in range: tagged in place", #list == 1 and inPlace)

print(all and "ALL PASS" or "SOME FAILED")
