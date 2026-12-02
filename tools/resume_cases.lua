
-- ---------------------------------------------------------------- cases
local all = true
local function check(name, cond, detail)
    print((cond and "PASS " or "FAIL ") .. name)
    if not cond then print("  " .. tostring(detail)) all = false end
end
local function logged(w)
    -- QUIET: what the script wrote to its log file (timestamps cut), and what
    -- reached Roblox's own log (must be nothing).
    w.roblox = w.printed
    local out = {}
    for _, f in ipairs({ "bff_log_42.txt" }) do
        local s = FILES[f]
        if s then
            for l in string.gmatch(s, "[^\n]+") do table.insert(out, (string.gsub(l, "^%S+ ", "", 1))) end
        end
    end
    w.printed = out
    return w
end
local function run(opts)
    local w = mk(opts)
    local ok, err = pcall(RUN, w.game, w.task, w.print)
    w.ok, w.err = ok, err
    return logged(w)
end
local SECOND, START = 79091703265657, 2753915549
-- QUIET: nothing ever reaches Roblox's own log
do
    local q = run({ place = SECOND, flag = { start = true } })
    check("quiet: its lines in its own log, none in Roblox's", #q.roblox == 0 and #q.printed >= 1, #q.roblox)
end
local FLAG = "bff_crash_resume.json"

-- 1. crashed while farming: fast_farm loaded and started, note used up
local w = run({ place = SECOND, flag = { start = true } })
check("farm was running: loaded", w.ok and #GETS == 1 and _G.BFF ~= nil, tostring(w.err))
check("farm was running: Start pressed once", STARTS == 1, STARTS)
check("note used up", FILES[FLAG] == nil)
check("from fast_farm's own url", string.find(GETS[1] or "", "JodLHarDxD/blox-fast-farm/main/fast_farm.lua", 1, true) ~= nil, GETS[1])
check("says so", w.printed[#w.printed] == "[BFF] crash resume: fast_farm reloaded, farm started again", w.printed[#w.printed])

-- 2. crashed while NOT farming: loaded, no Start
w = run({ place = SECOND, flag = { start = false } })
check("not running: loaded, not started", w.ok and #GETS == 1 and STARTS == 0, STARTS)
check("not running: says press Start", string.find(w.printed[#w.printed] or "", "press Start", 1, true) ~= nil, w.printed[#w.printed])

-- 3. a note from an old crash (over 5 minutes): nothing
w = run({ place = SECOND, flag = { start = true }, age = 400 })
check("stale note: nothing loaded", w.ok and #GETS == 0 and STARTS == 0 and #w.printed == 0, #GETS)

-- 4. no note (a normal launch): nothing
w = run({ place = SECOND })
check("no note: nothing", w.ok and #GETS == 0 and #w.printed == 0, #GETS)

-- 5. any other game: nothing, note left alone
w = run({ place = 12345, flag = { start = true } })
check("other game: nothing", w.ok and #GETS == 0 and FILES[FLAG] ~= nil, #GETS)

-- 6. the start place: waits for the sea's forward before loading
w = run({ place = START, flag = { start = true } })
check("start place: waited 25 s first", w.ok and CLOCK >= 25 and #GETS == 1, CLOCK)

-- 7. fast_farm already there (loaded by hand / a hop's queue): no second copy
w = run({ place = SECOND, flag = { start = true }, bff = true })
check("already loaded: no download, no Start", w.ok and #GETS == 0 and STARTS == 0, #GETS)

-- 8. the loaded copy carried a hunt over and started itself: no second Start
w = run({ place = SECOND, flag = { start = true }, selfStart = true })
check("started by itself: Start not pressed again", w.ok and STARTS == 0, STARTS)
check("started by itself: says already running", string.find(w.printed[#w.printed] or "", "already running", 1, true) ~= nil, w.printed[#w.printed])

-- 9. download fails: a line, no error, note still used up (no loop)
w = run({ place = SECOND, flag = { start = true }, getFails = true })
check("download fails: no error", w.ok, tostring(w.err))
check("download fails: says load by hand", string.find(w.printed[1] or "", "could not be downloaded", 1, true) ~= nil, w.printed[1])
check("download fails: note used up", FILES[FLAG] == nil)
check("a scheduler pass between HttpGet and the print after it", GET_AT and PRINT_AT[1] and PRINT_AT[1] > GET_AT, tostring(GET_AT) .. " " .. tostring(PRINT_AT[1]))

-- 10. does not compile: a line, no error
w = run({ place = SECOND, flag = { start = true }, noCompile = true })
check("no compile: no error, says so", w.ok and string.find(w.printed[1] or "", "did not compile", 1, true) ~= nil, tostring(w.err))

-- 11. Start errors (no mode on): no error out of the file, says so
w = run({ place = SECOND, flag = { start = true }, startFails = true })
check("Start fails: no error, says press it", w.ok and string.find(w.printed[#w.printed] or "", "Start failed", 1, true) ~= nil, w.printed[#w.printed])

-- 12. an executor without delfile: the note is blanked instead
w = run({ place = SECOND, flag = { start = true }, noDelfile = true })
check("no delfile: note blanked, not used twice", w.ok and FILES[FLAG] == "{}" and STARTS == 1, FILES[FLAG])

-- 13. a broken note: nothing, no error
w = run({ place = SECOND, raw = "not json" })
check("broken note: nothing", w.ok and #GETS == 0, tostring(w.err))

-- 14. still loading: the place is read AFTER the load
w = run({ place = SECOND, loaded = false, flag = { start = true } })
check("loading: waits, then resumes", w.ok and #GETS == 1 and STARTS == 1, tostring(w.err))

-- 15. this account has a key file: back through the key gate
w = run({ place = SECOND, flag = { start = true }, uid = 42, keyFor = 42 })
check("key file: through the gate", w.ok and string.find(GETS[1] or "", ".workers.dev/l?cb=", 1, true) ~= nil, GETS[1])
check("key file: gate URL filled in", string.find(GETS[1] or "", "SUBDOMAIN", 1, true) == nil, GETS[1])
check("key file: farm started", STARTS == 1, STARTS)

-- 16. only ANOTHER account's key file on this PC: the raw file, as before
w = run({ place = SECOND, flag = { start = true }, uid = 42, keyFor = 7 })
check("other account's key: raw file", string.find(GETS[1] or "", "fast_farm.lua?cb=", 1, true) ~= nil, GETS[1])

-- ---------------------------------------------------------------- AFTER A HOP (2026-12-02)
-- The hop landed, the new server dropped the client, the reconnect came in
-- through Home: the queued copy died with the dropped server. The hop's file
-- brings the farm back.
local HOPF = "bff_elite_hop_42.json"
-- H1. dropped and reconnected: no queued copy - loaded after its 20 s, started
w = run({ place = SECOND, hop = { resume = true } })
check("hop, no queued copy: loaded after waiting 20 s for it", w.ok and #GETS == 1 and CLOCK >= 20, tostring(w.err) .. " " .. CLOCK)
check("hop: started", STARTS == 1, STARTS)
check("hop: says hop resume", w.printed[#w.printed] == "[BFF] hop resume: fast_farm reloaded, farm started again", w.printed[#w.printed])
check("hop: the hop's file is kept (fast_farm's takeCarry reads it)", FILES[HOPF] ~= nil)
-- H2. the queued copy came (a normal hop): no second copy
w = run({ place = SECOND, hop = { resume = true }, queuedAt = 5 })
check("hop, the queued copy came: nothing loaded, no Start", w.ok and #GETS == 0 and STARTS == 0, #GETS)
-- H3. a stopped farm (resume off): nothing
w = run({ place = SECOND, hop = { resume = false } })
check("hop with resume off: nothing", w.ok and #GETS == 0, #GETS)
-- H4. an old hop (over 5 min): nothing
w = run({ place = SECOND, hop = { resume = true, age = 400 } })
check("hop over 5 min old: nothing", w.ok and #GETS == 0, #GETS)
-- H5. written in THIS server (no hop happened - a second autoexec run): nothing
w = run({ place = SECOND, hop = { resume = true, from = "job-here" } })
check("hop file written in this server: nothing", w.ok and #GETS == 0, #GETS)
-- H6. already taken here (a copy loaded and wrote arrivedJob): nothing
w = run({ place = SECOND, hop = { resume = true, arrived = "job-here" } })
check("hop already taken in this server: nothing", w.ok and #GETS == 0, #GETS)
-- H7. taken in the DROPPED server, not this one: loaded here
w = run({ place = SECOND, hop = { resume = true, arrived = "job-dropped" } })
check("taken only in the dropped server: loaded here", w.ok and #GETS == 1, #GETS)
-- H8. another account's file: nothing
w = run({ place = SECOND, hop = { resume = true, uid = 7 } })
check("another account's hop: nothing", w.ok and #GETS == 0, #GETS)
-- H9. the start place: the forward first (25 s), then the queued wait
w = run({ place = START, hop = { resume = true } })
check("hop through the start place: 25 s, then 20 s for the queued copy, then loaded",
    w.ok and CLOCK >= 45 and #GETS == 1, CLOCK)
-- H10. a crash note wins over the hop's (used up, no 20 s wait)
w = run({ place = SECOND, flag = { start = true }, hop = { resume = true } })
check("crash note and hop file: crash resume, at once", w.ok and #GETS == 1 and CLOCK < 20 and FILES[FLAG] == nil
    and string.find(w.printed[#w.printed] or "", "crash resume", 1, true) ~= nil, CLOCK)

-- ---------------------------------------------------------------- AFTER A DROP (fast_farm's auto-rejoin)
-- D1. this account's drop note: loaded, started, used up, said as a drop
w = run({ place = SECOND, flag = { start = true, why = "drop", uid = 42 } })
check("drop note, this account: loaded and started at once", w.ok and #GETS == 1 and STARTS == 1 and CLOCK < 20, CLOCK)
check("drop note: used up", FILES[FLAG] == nil)
check("drop note: says drop resume", w.printed[#w.printed] == "[BFF] drop resume: fast_farm reloaded, farm started again",
    w.printed[#w.printed])
-- D2. another account's drop note: not taken, left for its owner
w = run({ place = SECOND, flag = { start = true, why = "drop", uid = 7 } })
check("another account's drop note: nothing, left in place", w.ok and #GETS == 0 and FILES[FLAG] ~= nil, #GETS)
-- D3. the Guard's note (no uid): any account, as before
w = run({ place = SECOND, flag = { start = true } })
check("the Guard's crash note (no uid): taken as before", w.ok and #GETS == 1
    and string.find(w.printed[#w.printed] or "", "crash resume", 1, true) ~= nil, w.printed[#w.printed])

-- ---------------------------------------------------------------- THE KEEP
-- K1. the gate answers with the script: kept, with its time
FILES = nil
w = run({ place = SECOND, flag = { start = true }, served = string.rep("x", 200000) })
check("the gate answers: the script kept", w.ok and FILES["bff_cache_42.lua"] ~= nil and FILES["bff_cache_42.json"] ~= nil,
    tostring(w.err))
-- K2. the gate down, a copy 1 h old: loaded from it, said so
w = run({ place = SECOND, flag = { start = true }, getFails = true, keptAge = 3600 })
check("gate down, kept copy 1 h old: loaded and started", w.ok and _G.BFF ~= nil and STARTS == 1, tostring(w.err))
check("...says the kept copy", string.find(w.printed[#w.printed] or "", "kept copy", 1, true) ~= nil, w.printed[#w.printed])
-- K3. the gate down, a copy 7 h old: not used
w = run({ place = SECOND, flag = { start = true }, getFails = true, keptAge = 7 * 3600 })
check("gate down, kept copy 7 h old: not loaded, says load by hand", w.ok and _G.BFF == nil
    and string.find(w.printed[#w.printed] or "", "could not be downloaded", 1, true) ~= nil, w.printed[#w.printed])
-- K4. the gate says no: the no is run, the kept copy is not
w = run({ place = SECOND, flag = { start = true }, served = "warn('key revoked')", keptAge = 60 })
check("the gate says no: the kept copy untouched, never loaded", w.ok and FILES["bff_cache_42.lua"] == "KEPT", FILES["bff_cache_42.lua"])

print(all and "ALL PASS" or "SOME FAILED")
