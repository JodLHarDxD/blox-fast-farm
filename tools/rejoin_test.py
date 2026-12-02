"""Test the auto-rejoin's rules (2026-12-02: a server that drops you while
farming is rejoined by itself): rejoinKind - what a disconnect is ("rejoin",
"stay" for a kick / ban / the account elsewhere / a version mismatch, nil for
a teleport that failed) - and rejoinAllowed, six an hour at most.

The REAL rules are cut out of fast_farm.lua every run -- "-- WHAT A
DISCONNECT IS (pure" to "-- (end of the rejoin rules)" -- and run in luau.exe
before rejoin_cases.lua.

usage: python tools/rejoin_test.py [path-to-luau.exe]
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
a = src.index("-- WHAT A DISCONNECT IS (pure")
b = src.index("-- (end of the rejoin rules)", a)
with tempfile.NamedTemporaryFile("w", suffix=".lua", delete=False, encoding="utf-8") as f:
    f.write(src[a:b] + read("rejoin_cases.lua"))
    path = f.name
r = subprocess.run([LUAU, path], capture_output=True, text=True)
os.unlink(path)
print(r.stdout + r.stderr)
sys.exit(0 if "ALL PASS" in r.stdout else 1)
