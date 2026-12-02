"""Test QUIET MODE (user, 2026-12-02: "why show Roblox what is happening - a big
safety issue"): fast_farm's print / warn write to bff_log_<UserId>.txt in the
executor's workspace and NOTHING reaches Roblox's own print / warn (Roblox's
log goes out with every crash report); _G.BFF_LOUD puts lines back there for a
test session; the file rotates past its size.

The REAL block is cut out of fast_farm.lua -- "-- QUIET MODE (user,
2026-12-02" to "-- ONLY IN BLOX FRUITS" -- and run in luau.exe.

usage: python tools/quiet_test.py [path-to-luau.exe]
"""
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
LUAU = sys.argv[1] if len(sys.argv) > 1 else \
    r"C:\Users\sarka\Downloads\scripts\tools\luau-0.735\luau.exe"
src = open(os.path.join(HERE, "..", "fast_farm.lua"), encoding="utf-8").read()
a = src.index("-- QUIET MODE (user, 2026-12-02")
b = src.index("-- ONLY IN BLOX FRUITS", a)
block = src[a:b]

stubs = r'''
local REPORT = print
local ROBLOX = {}
local print = function(...) table.insert(ROBLOX, table.concat({ ... }, " ")) end
local warn = function(...) table.insert(ROBLOX, "W " .. table.concat({ ... }, " ")) end
local _G = {}
local FILES = {}
local function isfile(n) return FILES[n] ~= nil end
local function readfile(n) return FILES[n] end
local function writefile(n, s) FILES[n] = s end
local function appendfile(n, s) FILES[n] = (FILES[n] or "") .. s end
local SPAWNED = {}
local task = { wait = function() end, spawn = function(f) table.insert(SPAWNED, f) end }
local TP
local game = { GetService = function(_, n)
    return { LocalPlayer = { UserId = 42, OnTeleport = { Connect = function(_, f) TP = f end } } }
end }
'''
cases = r'''
local all = true
local function check(name, cond, detail)
    REPORT((cond and "PASS " or "FAIL ") .. name)
    if not cond then REPORT("  " .. tostring(detail)) all = false end
end
print("[BFF] running - build test")
warn("[BFF] the panel failed")
check("nothing reaches Roblox's print or warn", #ROBLOX == 0, table.concat(ROBLOX, " | "))
_G.BFF_LOGFLUSH()
local log = FILES["bff_log_42.txt"] or ""
check("both lines in this account's own log", string.find(log, "[BFF] running - build test", 1, true) ~= nil
    and string.find(log, "WARN [BFF] the panel failed", 1, true) ~= nil, log)
check("...with UTC time", string.find(log, "^%d%d%d%d%-%d%d%-%d%dT%d%d:%d%d:%d%dZ ") ~= nil, log)
print("before a hop")
TP()
check("a teleport writes the last lines at once", string.find(FILES["bff_log_42.txt"], "before a hop", 1, true) ~= nil)
_G.BFF_LOUD = true
print("[BFF] loud test")
check("_G.BFF_LOUD: the line goes to Roblox's log too", ROBLOX[1] == "[BFF] loud test", ROBLOX[1])
_G.BFF_LOUD = nil
for _ = 1, 4 do
    print(string.rep("x", 400000))
    _G.BFF_LOGFLUSH()
end
check("past 1.5 MB: the old part kept, a fresh file", FILES["bff_log_42.old.txt"] ~= nil
    and #FILES["bff_log_42.txt"] < 1000, #FILES["bff_log_42.txt"])
REPORT(all and "ALL PASS" or "SOME FAILED")
'''
with tempfile.NamedTemporaryFile("w", suffix=".lua", delete=False, encoding="utf-8") as f:
    f.write(stubs + block + cases)
    path = f.name
r = subprocess.run([LUAU, path], capture_output=True, text=True)
os.unlink(path)
print(r.stdout + r.stderr)
sys.exit(0 if "ALL PASS" in r.stdout else 1)
