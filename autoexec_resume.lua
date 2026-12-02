-- Blox Fruits: after a CRASH, the farm comes back by itself. Roblox-Velocity.ps1's
-- Live Guard sees Roblox crash (a new crash dump, no game left), opens Blox
-- Fruits again and leaves bff_crash_resume.json in the executor's workspace:
--   { "at": <unix time>, "start": <the farm was running when it crashed> }
-- This file, in the executor's autoexec folder (Velocity: D:\Velocity\AutoExec),
-- loads fast_farm in the server you stay in and presses Start if the farm was
-- running. Once per crash: the file is used up before the load. Older than 5
-- minutes, or any other game: nothing. fast_farm's settings lock brings your
-- modes back, so Start runs what you had on.
-- Why (2026-11-10): Velocity 1.6.0 crashes Roblox every few joins; the user
-- keeps the script on it until Velocity ships a fix.
--
-- AFTER A HOP, TOO (2026-12-02, user: "server hopping is not working"). A hop
-- reloads the farm through queue_on_teleport - ONE copy, run in the first
-- server the teleport lands in. The log 2026-12-02 08:03: the hop landed, the
-- new server dropped the client 14 s later ("Disconnected from game, please
-- reconnect" - old servers shut down after a game update), the reconnect came
-- in through Home, and the queued copy had died with the dropped server: no
-- farm. Now any join reads the hop's own file (bff_elite_hop_<UserId>.json,
-- what fast_farm carries to the next server): resume on, under 5 minutes old,
-- written in ANOTHER server and not taken in this one = the farm is loaded
-- here. The queued copy gets 20 s to come first; fast_farm's own takeCarry
-- then resumes the hunt from that same file.

-- QUIET (2026-12-02): nothing in Roblox's own log - Roblox's crash handler sends
-- that log with every crash report. This account's lines go to its own log in
-- the executor's workspace (bff_log_<UserId>.txt, fast_farm's too), and to
-- Roblox's only with _G.BFF_LOUD = true.
local print = (function(roblox)
    return function(s)
        pcall(function()
            local f = "bff_log_" .. tostring(game:GetService("Players").LocalPlayer.UserId) .. ".txt"
            local l = os.date("!%Y-%m-%dT%H:%M:%SZ ") .. tostring(s) .. "\n"
            if appendfile and isfile and isfile(f) then
                appendfile(f, l)
            elseif writefile then
                writefile(f, ((isfile and isfile(f) and readfile(f)) or "") .. l)
            end
        end)
        if _G.BFF_LOUD then roblox(s) end
    end
end)(print)

-- PlaceId is only certain once the game has loaded.
if not game:IsLoaded() then game.Loaded:Wait() end
local START_PLACE = 2753915549
local BLOX_FRUITS = {
    [2753915549] = true, [85211729168715] = true,    -- First Sea
    [4442272183] = true, [79091703265657] = true,    -- Second Sea
    [7449423635] = true, [100117331123089] = true,   -- Third Sea
}
if not BLOX_FRUITS[game.PlaceId] then return end

local FLAG = "bff_crash_resume.json"
local SOURCE = "https://raw.githubusercontent.com/JodLHarDxD/blox-fast-farm/main/fast_farm.lua"
-- The key gate (2026-11-20): an account with a key file comes back through
-- the gate (its stage 1 reads the key from that file); without one, the raw
-- file as before.
local GATE = "https://bff-gate.farmgate-7q.workers.dev/l"
if not (isfile and readfile) then return end
local HttpService = game:GetService("HttpService")

-- The Guard's note, if there is one and it is fresh. fast_farm's AUTO-REJOIN
-- (2026-12-02: the server dropped you while farming) leaves the same note with
-- why = "drop" and its account's uid: only that account takes it (every account
-- shares this folder - another's join must not use it up).
local function note()
    local ok, t = pcall(function()
        if not isfile(FLAG) then return nil end
        return HttpService:JSONDecode(readfile(FLAG))
    end)
    if not (ok and type(t) == "table" and tonumber(t.at) and os.time() - t.at <= 300) then return nil end
    if t.uid ~= nil then
        local mine = pcall(function()
            assert(t.uid == game:GetService("Players").LocalPlayer.UserId)
        end)
        if not mine then return nil end
    end
    return t
end

-- The hop's note: resume on, fresh, from another server, not taken here yet.
local function hopNote()
    local ok, t = pcall(function()
        local uid = game:GetService("Players").LocalPlayer.UserId
        local f = "bff_elite_hop_" .. tostring(uid) .. ".json"
        if not isfile(f) then return nil end
        local d = HttpService:JSONDecode(readfile(f))
        if type(d) == "table" and d.userId ~= nil and d.userId ~= uid then return nil end
        return d
    end)
    if not (ok and type(t) == "table") then return nil end
    if t.resume ~= true then return nil end
    if not (tonumber(t.freshUntil) and os.time() <= t.freshUntil) then return nil end
    if t.fromJob == game.JobId or t.arrivedJob == game.JobId then return nil end
    return t
end

local kind = (note() and "crash") or (hopNote() and "hop") or nil
if not kind then return end

-- The start place sends a Second or Third Sea account on to its sea within
-- seconds, and that teleport ends this copy: wait here, so the farm loads in
-- the server you stay in. The note is still there for that server's copy.
if game.PlaceId == START_PLACE then task.wait(25) end
-- A hop's own queued copy comes first: 20 s for it to show up.
if kind == "hop" then
    for _ = 1, 40 do
        if _G.BFF then return end
        task.wait(0.5)
    end
end
local t
if kind == "crash" then t = note() else t = hopNote() and { start = true } or nil end
if kind == "crash" and t and t.why == "drop" then kind = "drop" end
if not t then return end              -- another copy took it meanwhile
if _G.BFF then return end             -- loaded already (by hand, or a hop's queued reload)

-- Used up BEFORE the load: a crash during the load must not come back to it.
-- (The hop's file stays: fast_farm's takeCarry reads it to resume the hunt.)
if kind ~= "hop" then
    if delfile then pcall(delfile, FLAG) else pcall(writefile, FLAG, "{}") end
end
local LABEL = kind .. " resume"

local url = _G.BFF_SOURCE
if not url then
    local keyed, has = pcall(function()
        return isfile("bff_key_" .. tostring(game:GetService("Players").LocalPlayer.UserId) .. ".txt")
    end)
    url = (keyed and has) and GATE or SOURCE
end
local buster = string.find(url, "?", 1, true) and "&cb=" or "?cb="
local got, src = pcall(function() return game:HttpGet(url .. buster .. tostring(tick())) end)
-- A scheduler pass between HttpGet and the first print (Roblox 0.746 + Velocity:
-- a print straight after HttpGet killed client, 2026-11-06).
task.wait()
-- THE KEEP (2026-12-02): what the gate served is kept beside fast_farm's own
-- (bff_cache_<UserId>.lua + its time); used only when the gate does not answer
-- at all, under 6 h old. A "no" (revoked, expired) is an answer: never kept,
-- never replaced by the kept copy.
if not got then src = nil end
local kept = false
local C = "bff_cache_" .. tostring(game:GetService("Players").LocalPlayer.UserId)
if type(src) == "string" and #src > 100000 then
    pcall(function() writefile(C .. ".lua", src) writefile(C .. ".json", '{"at":' .. os.time() .. '}') end)
elseif type(src) ~= "string" or src == "" then
    pcall(function()
        local at = HttpService:JSONDecode(readfile(C .. ".json")).at
        if tonumber(at) and os.time() - at < 21600 and isfile(C .. ".lua") then
            src, kept = readfile(C .. ".lua"), true
        end
    end)
end
if type(src) ~= "string" or src == "" then
    print("[BFF] " .. LABEL .. ": fast_farm could not be downloaded - load it by hand")
    return
end
local fn = loadstring(src)
if not fn then
    print("[BFF] " .. LABEL .. ": fast_farm did not compile - load it by hand")
    return
end
_G.BFF_SOURCE = url
-- Returns when fast_farm's load is done (its own yields run inside).
local loaded = pcall(fn)
if not (loaded and _G.BFF) then return end
local how
if not t.start then
    how = " - it was not running, press Start when you want it"
else
    -- A hunt carried over by the hop file starts by itself (deferred): give it a moment.
    task.wait(2)
    if _G.BFF.running then
        how = ", the farm was already running"
    else
        how = pcall(_G.BFF.start) and ", farm started again" or ", Start failed - press it by hand"
    end
end
print("[BFF] " .. LABEL .. ": fast_farm reloaded" .. how .. (kept and " (the kept copy - the gate did not answer)" or ""))
