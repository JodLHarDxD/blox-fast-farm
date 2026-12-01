
-- ---------------------------------------------------------------- cases
local all = true
local function check(name, cond, detail)
    print((cond and "PASS " or "FAIL ") .. name)
    if not cond then print("  " .. tostring(detail)) all = false end
end
local function near(a, b, tol) return a and b and (a - b).Magnitude <= (tol or 0.01) end

-- 1. FROZEN: a pulled enemy cannot walk out of the pile. Held only by a write
--    every frame, it walked off the moment it was let go for one frame (an
--    ownership blip, a pile rebuilt without it) -- the public hubs all set
--    WalkSpeed 0, JumpPower 0 and PlatformStand on the ones they bring.
local a, b, c = enemy(v3(100, 0, 0)), enemy(v3(-100, 0, 0)), enemy(v3(0, 0, 100))
pile = { a, b, c }
clock = 1
magnetTick()
check("pulled: frozen (WalkSpeed 0, JumpPower 0, PlatformStand)",
    a.hum.WalkSpeed == 0 and a.hum.JumpPower == 0 and a.hum.PlatformStand == true
        and c.hum.WalkSpeed == 0, a.hum.WalkSpeed .. " " .. a.hum.JumpPower .. " " .. tostring(a.hum.PlatformStand))
check("pulled: on the ring round the centre", (a.root.Position - pileCentre).Magnitude < 3.01
    and (a.root.Position - pileCentre).Magnitude > 2.99, (a.root.Position - pileCentre).Magnitude)

-- 2. ITS OWN PLACE. The ring slot was the enemy's index in the pile list, so
--    a death or a reorder moved every other one across the ring each time.
local atB, atC = b.root.Position, c.root.Position
pile = { c, b }                          -- a died; the list is rebuilt in another order
clock = 2
magnetTick()
check("a death / a reorder: the others keep their places on the ring",
    near(b.root.Position, atB) and near(c.root.Position, atC),
    string.format("b moved %.2f, c moved %.2f", (b.root.Position - atB).Magnitude, (c.root.Position - atC).Magnitude))

-- 3. two in the pile never share a spot
local d = enemy(v3(5, 0, 5))
pile = { c, b, d }
clock = 3
magnetTick()
check("a newcomer gets a spot of its own", (d.root.Position - b.root.Position).Magnitude > 1
    and (d.root.Position - c.root.Position).Magnitude > 1)

-- 3b. the game sets its speed back: frozen again the next frame
b.hum.WalkSpeed, b.hum.PlatformStand = 16, false
clock = 3.5
magnetTick()
check("speed set back by the game: frozen again", b.hum.WalkSpeed == 0 and b.hum.PlatformStand == true)

-- 4. one alone sits at the centre
pile = { d }
clock = 4
magnetTick()
check("one alone: at the centre", near(d.root.Position, pileCentre), (d.root.Position - pileCentre).Magnitude)

-- 5. THE BOSS THAT FLIES (BOSS_HOLD, user 2026-12-01: the Tyrant of the Skies
--    "stuck in the sky, not hitting"). Fought in place, and HELD where it was
--    while ours; a ghost the server still flies is let go and FOLLOWED.
local follows = 0
P.poseFollow = function() follows += 1 end
-- 5a. in place, no hold (an elite): never written
local el = enemy(v3(50, 80, 50))
pile, P.pileInPlace, pileCur = { el }, true, { name = "Diablo", elite = true }
clock = 10
magnetTick()
check("in place, no hold: never moved, never frozen", near(el.root.Position, v3(50, 80, 50)) and el.hum.WalkSpeed == 16)
-- 5b. ours: held where it was, frozen, whatever it tries
local ty = enemy(v3(200, 300, 200))
pile, pileCur = { ty }, { name = "Tyrant of the Skies", elite = true, hold = true }
clock = 11
magnetTick()
check("hold: frozen where it was, the pile's centre on it", ty.hum.PlatformStand == true
    and near(ty.root.Position, v3(200, 300, 200)) and near(pileCentre, v3(200, 300, 200)))
clock = 11.1
magnetTick()
check("hold, ours: counted held and owned", P.pileHeld == 1 and P.pileOwned == 1 and P.heldAt[ty.model] == 11.1)
-- 5c. not ours: the server flies it on (+20 a frame); every write is a ghost
local sky = enemy(v3(0, 300, 0))
pile = { sky }
local x = 0
for i = 1, 10 do
    clock = 20 + i * 0.02
    magnetTick()
    x += 20
    sky.root.CFrame = CFrame.new(v3(x, 300, 0))     -- the server's replication
end
clock = 20.3
magnetTick()
check("not ours: let go after 10 frames - no write, followed where it really is",
    near(sky.root.Position, v3(x, 300, 0)) and near(pileCentre, v3(x, 300, 0)) and follows >= 1,
    tostring(sky.root.Position.X) .. " centre " .. tostring(pileCentre.X) .. " follows " .. follows)
x += 20
sky.root.CFrame = CFrame.new(v3(x, 300, 0))
clock = 21
local f0 = follows
magnetTick()
check("...and followed every frame after", near(pileCentre, v3(x, 300, 0)) and follows == f0 + 1)
-- 5d. the hold is tried again 15 s later
clock = 36
magnetTick()
check("15 s later: held again where it is", near(pileCentre, v3(x, 300, 0)) and P.pileHeld == 1)
P.pileInPlace, pileCur = false, nil

print(all and "ALL PASS" or "SOME FAILED")
