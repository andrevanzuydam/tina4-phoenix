"""Deepest sum that works in embedded isql (the process's main thread), master against the fix.

    python3 phoenix/fixes/deep-expression-crash/embedded.py <engine root> [shape]

The main thread isn't started by the engine, so it doesn't get the extra stack: this
measures what the reserve costs there (review r2, S5). A crash is isql dying on a signal.
"""
import os, subprocess, sys, tempfile
from pathlib import Path

root = Path(sys.argv[1]).resolve()
env = dict(os.environ, FIREBIRD=str(root), DYLD_LIBRARY_PATH=str(root / "lib"))
env.pop("FIREBIRD_BOOT_BUILD", None)
db = Path(tempfile.mkdtemp()) / "e.fdb"
subprocess.run([str(root / "bin/isql"), "-q", "-user", "SYSDBA"], input=f"create database '{db}';\n",
               text=True, env=env, capture_output=True)


def attempt(n):
    sql = f"select {'+'.join(['1'] * n)} from rdb$database;\n"
    p = subprocess.run([str(root / "bin/isql"), "-q", "-user", "SYSDBA", str(db)], input=sql, text=True,
                       env=env, capture_output=True)
    if p.returncode < 0 or p.returncode > 1:
        return "crash"
    return "ok" if str(n) in p.stdout else "error: " + (p.stdout + p.stderr).strip().splitlines()[-1][:60]


lo, hi = 1, 200_000
fail = attempt(hi)
while hi - lo > 1:
    mid = (lo + hi) // 2
    r = attempt(mid)
    if r == "ok":
        lo = mid
    else:
        hi, fail = mid, r
print(f"embedded sum works up to {lo}; next: {fail}")
