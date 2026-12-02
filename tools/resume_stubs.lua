
-- What autoexec_resume.lua touches, faked. mk(opts) builds one join:
--   place      the PlaceId once loaded
--   loaded     false = the game is still loading (PlaceId 0 until Loaded)
--   flag       the Guard's note as a table (nil = no file), written as JSON
--   raw        the note's raw text instead (garbage, say)
--   age        how old the note is, seconds (default 30)
--   bff        _G.BFF already there (loaded by hand / a queued reload)
--   getFails   game:HttpGet errors
--   noCompile  loadstring returns nil
--   noDelfile  the executor has no delfile
--   selfStart  the loaded copy starts by itself (a carried-over hunt)
--   startFails _G.BFF.start errors
--   uid        the account's UserId (default 42)
--   keyFor     a key file (bff_key_<id>.txt) for this UserId is in the folder
--   hop        the hop's file (bff_elite_hop_<uid>.json): { resume, age, from,
--              arrived, uid } - age = seconds since the hop (fresh 300 s)
--   job        this server's JobId (default "job-here")
--   queuedAt   the hop's queued copy shows up (_G.BFF) at this clock
--   served     what the gate's HttpGet answers (default a short stand-in)
--   keptAge    a kept copy (bff_cache_<uid>.lua, "KEPT") this many seconds old
-- The file runs as RUN(game, task, print); its `return`s end RUN.
local NOW = 1794290000
local FILES, GETS, STARTS, CLOCK, GET_AT, PRINT_AT
local _G = {}
local os = { time = function() return NOW + CLOCK end, date = function() return "2026-12-02T00:00:00Z " end }
local function tick() return CLOCK end
local function isfile(n) return FILES[n] ~= nil end
local function readfile(n)
    if FILES[n] == nil then error("no such file") end
    return FILES[n]
end
local function writefile(n, s)
    FILES[n] = s
    if string.find(n, "^bff_log_") then table.insert(PRINT_AT, CLOCK) end
end
local delfile = function(n) FILES[n] = nil end
local HttpService = {}
-- Just enough JSON: the note is { at = n, start = b }.
function HttpService:JSONDecode(s)
    if s == "{}" then return {} end
    if not string.find(s, '"start"', 1, true) and not string.find(s, '"resume"', 1, true) then
        local at = string.match(s, '"at"%s*:%s*(%d+)')
        if at then return { at = tonumber(at) } end
    end
    if string.find(s, '"resume"', 1, true) then
        local function str(k) return string.match(s, '"' .. k .. '"%s*:%s*"([^"]*)"') end
        local fu = string.match(s, '"freshUntil"%s*:%s*(%d+)')
        local uid = string.match(s, '"userId"%s*:%s*(%d+)')
        return { resume = string.match(s, '"resume"%s*:%s*(%a+)') == "true", freshUntil = tonumber(fu),
            fromJob = str("fromJob"), arrivedJob = str("arrivedJob"), userId = tonumber(uid) }
    end
    local at = string.match(s, '"at"%s*:%s*(%d+)')
    local st = string.match(s, '"start"%s*:%s*(%a+)')
    if not at then error("bad json") end
    local uid = string.match(s, '"uid"%s*:%s*(%d+)')
    return { at = tonumber(at), start = st == "true", why = string.match(s, '"why"%s*:%s*"([^"]*)"'),
        uid = tonumber(uid) }
end
local OPTS
local function loadstring(src)
    if OPTS.noCompile then return nil end
    return function()
        local P = { running = false }
        function P.start()
            if OPTS.startFails then error("no mode on") end
            STARTS += 1
            P.running = true
        end
        _G.BFF = P
        if OPTS.selfStart then P.running = true end
    end
end
local function mk(opts)
    OPTS = opts
    FILES, GETS, STARTS, CLOCK, GET_AT, PRINT_AT = {}, {}, 0, 0, nil, {}
    for k in pairs(_G) do _G[k] = nil end
    if opts.bff then _G.BFF = { running = false, start = function() STARTS += 1 end } end
    if opts.flag then
        local at = NOW - (opts.age or 30)
        FILES["bff_crash_resume.json"] = string.format('{"at": %d, "start": %s%s%s}', at, tostring(opts.flag.start),
            opts.flag.why and (', "why": "' .. opts.flag.why .. '"') or "",
            opts.flag.uid and (', "uid": ' .. opts.flag.uid) or "")
    elseif opts.raw then
        FILES["bff_crash_resume.json"] = opts.raw
    end
    if opts.noDelfile then delfile = nil else delfile = function(n) FILES[n] = nil end end
    if opts.hop then
        local h = opts.hop
        local uid = h.uid or opts.uid or 42
        FILES["bff_elite_hop_" .. tostring(opts.uid or 42) .. ".json"] = string.format(
            '{"resume": %s, "freshUntil": %d, "fromJob": "%s"%s, "userId": %d}', tostring(h.resume ~= false),
            NOW + 300 - (h.age or 30), h.from or "job-before", h.arrived and (', "arrivedJob": "' .. h.arrived .. '"') or "", uid)
    end
    if opts.keptAge then
        FILES["bff_cache_42.lua"] = "KEPT"
        FILES["bff_cache_42.json"] = string.format('{"at":%d}', NOW - opts.keptAge)
    end
    if opts.keyFor then FILES["bff_key_" .. tostring(opts.keyFor) .. ".txt"] = "BFF-TEST" end
    local printed = {}
    local loaded = opts.loaded ~= false
    local game = { PlaceId = loaded and opts.place or 0, JobId = opts.job or "job-here" }
    function game:IsLoaded() return loaded end
    game.Loaded = { Wait = function() loaded = true game.PlaceId = opts.place end }
    function game:GetService(n)
        if n == "HttpService" then return HttpService end
        if n == "Players" then return { LocalPlayer = { UserId = opts.uid or 42 } } end
        return nil
    end
    function game:HttpGet(u)
        table.insert(GETS, u)
        GET_AT = CLOCK
        if opts.getFails then error("HttpGet failed") end
        return opts.served or "-- fast_farm source"
    end
    local task = { wait = function(s)
        CLOCK += (s or 0.03)
        if opts.queuedAt and CLOCK >= opts.queuedAt and not _G.BFF then
            _G.BFF = { running = true, start = function() STARTS += 1 end }
        end
    end }
    local function pr(s) table.insert(printed, s) table.insert(PRINT_AT, CLOCK) end
    return { game = game, task = task, print = pr, printed = printed }
end
