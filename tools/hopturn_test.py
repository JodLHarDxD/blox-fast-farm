"""Test the hop's turn between accounts (P.hopTurnWait: one account hops at a
time - two maps loading at once on a 7.3 GB PC dropped both, 2026-12-02) and
the Roblox server list with retries and a 3-minute cache (robloxList).

The REAL code is cut out of fast_farm.lua every run -- "local HOP_TURN_FILE"
to "local function turnRead()", and "THE ROBLOX LIST, NOT GIVEN UP" to
"-- One join." -- and run in luau.exe between hopturn_stubs.lua and
hopturn_cases.lua.

usage: python tools/hopturn_test.py [path-to-luau.exe]
"""
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
LUAU = sys.argv[1] if len(sys.argv) > 1 else \
    r"C:\Users\sarka\Downloads\scripts\tools\luau-0.735\luau.exe"


def read(name):
    with open(os.path.join(HERE, name), encoding="utf-8") as f:
        return f.read()


src = read(os.path.join("..", "fast_farm.lua"))


def cut(start, end):
    a = src.index(start)
    return src[a:src.index(end, a)]


body = (cut("local HOP_TURN_FILE", "local function turnRead()")
        + cut("-- THE ROBLOX LIST, NOT GIVEN UP", "-- One join."))
with tempfile.NamedTemporaryFile("w", suffix=".lua", delete=False, encoding="utf-8") as f:
    f.write(read("hopturn_stubs.lua") + body + read("hopturn_cases.lua"))
    path = f.name
r = subprocess.run([LUAU, path], capture_output=True, text=True)
os.unlink(path)
print(r.stdout + r.stderr)
sys.exit(0 if "ALL PASS" in r.stdout else 1)
