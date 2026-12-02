-- The hop's turn between accounts (P.hopTurnWait) and the Roblox server list
-- with its retries and cache (robloxList), faked: BODIES is the queue of
-- answers game:HttpGet gives (a string, or false = the call errors).
local CLOCK, NOWT = 0, 1800000000
local os = { clock = function() return CLOCK end, time = function() return NOWT end }
local task = { wait = function(s) CLOCK += (s or 0.03) end }
local P, E = {}, {}
local BODIES, CALLS = {}, 0
local game = { PlaceId = 7449423635 }
function game:HttpGet(u)
    CALLS += 1
    local b = table.remove(BODIES, 1)
    if b == false or b == nil then error("HTTP 429 (Too Many Requests)") end
    return b
end
local DECODED = {}
local HttpService = { JSONDecode = function(_, s)
    local d = DECODED[s]
    if d == nil then error("not json") end
    return d
end }
local function stale() return false end
local function page(n, cursor)
    local rows = {}
    for i = 1, n do table.insert(rows, { id = "s" .. i, playing = i, maxPlayers = 12 }) end
    local key = "page" .. n .. tostring(cursor)
    DECODED[key] = { data = rows, nextPageCursor = cursor }
    return key
end
DECODED.limited = { errors = { { code = 0, message = "Too many requests" } } }
