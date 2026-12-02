-- ---------------------------------------------------------------- cases
local all = true
local function check(name, cond, detail)
    print((cond and "PASS " or "FAIL ") .. name)
    if not cond then print("  " .. tostring(detail)) all = false end
end
local function k(code, msg) return (rejoinKind(code, msg)) end

-- THE DAY'S DROP (2026-12-02 08:04 UTC): "Disconnected from game, please reconnect"
check("the day's drop (no code read, its prompt): rejoin", k("", "Disconnected from game, please reconnect") == "rejoin")
check("lost connection: rejoin", k("DisconnectConnectionLost", "Lost connection to the game server, please reconnect") == "rejoin")
check("out of memory: rejoin", k("DisconnectOutOfMemoryKeepPlayingLeave", "Your device ran out of memory") == "rejoin")
check("server shut down (a game update): rejoin", k("ServerShutdown", "The server has shut down") == "rejoin")
check("idle 20 min: rejoin", k("DisconnectIdle", "You were disconnected for being idle 20 minutes") == "rejoin")
check("timeout: rejoin", k("DisconnectTimeout", "") == "rejoin")
check("the no-prompt watch's own words: rejoin", k("OK", "lost connection (no prompt)") == "rejoin")

-- NEVER
check("kicked by the game: stay", k("DisconnectLuaKick", "You were kicked from this experience") == "stay")
check("a kick message under a plain code: stay", k("DisconnectErrors", "You have been kicked: exploiting") == "stay")
check("banned: stay", k("", "You have been banned from this experience") == "stay")
check("the account playing elsewhere: stay", k("DisconnectDuplicateTicket", "Same account launched experience from different device") == "stay")
check("a version mismatch (the client behind live): stay", k("DisconnectWrongVersion", "") == "stay")
check("protocol mismatch: stay", k("DisconnectProtocolMismatch", "") == "stay")
check("you left: stay", k("DisconnectClientRequest", "") == "stay")
local _, word = rejoinKind("DisconnectLuaKick", "")
check("...and it says what decided", word == "LuaKick", word)

-- NOT A DROP
check("a failed teleport (still in the server): nothing", k("TeleportFailure", "Teleport failed, the server is full") == nil)
check("a place launch error: nothing", k("PlacelaunchGameFull", "") == nil)
check("no code, no message: nothing", k("OK", "") == nil and k(nil, nil) == nil)

-- SIX AN HOUR
local now = 1800000000
check("none before: allowed", (rejoinAllowed({}, now)))
check("five this hour: allowed", (rejoinAllowed({ now - 60, now - 600, now - 1200, now - 1800, now - 3000 }, now)))
local ok, why = rejoinAllowed({ now - 60, now - 600, now - 1200, now - 1800, now - 3000, now - 3500 }, now)
check("six this hour: refused, says so", ok == false and string.find(why or "", "6 rejoins", 1, true) ~= nil, why)
check("six, but two over an hour ago: allowed", (rejoinAllowed({ now - 60, now - 600, now - 1200, now - 1800, now - 3700, now - 9000 }, now)))
check("a time from the future is not counted", (rejoinAllowed({ now + 100, now + 200, now + 300, now + 400, now + 500, now + 600 }, now)))
check("junk in the file: no error", (rejoinAllowed({ "x", {}, now - 10 }, now)))

print(all and "ALL PASS" or "SOME FAILED")
