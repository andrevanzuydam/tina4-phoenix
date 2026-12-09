#!/usr/bin/env python3
"""Issue 5748 gate: run every script in /work/cpt-dbg-sql on a debug tree, embedded, connection
charsets NONE and UTF8. When isql aborts (an fb_assert), record the statement it was on, take
it out of a working copy and run again, until the script runs to the end.
    cpt-dbg-loop.py <tree> <out dir>
Prints each aborting statement once with the assert from firebird.log, then a summary."""
import glob, os, re, subprocess, sys
tree, out = sys.argv[1], sys.argv[2]
R = f"/work/{tree}/gen/Debug/firebird"
env = dict(os.environ, FIREBIRD=R); env.pop("FIREBIRD_BOOT_BUILD", None)
os.makedirs(out, exist_ok=True)
log = f"{R}/firebird.log"
START = re.compile(r"^(select|insert|update|delete|merge|with|execute block)", re.I)
aborts = {}
runs = 0
for f in sorted(glob.glob("/work/cpt-dbg-sql/*.sql")):
    b = os.path.basename(f)[:-4]; d = "1" if "d1" in b else "3"
    for ch in ("NONE", "UTF8"):
        text = open(f).read()
        while True:
            runs += 1
            db = f"/tmp/loop-{tree}.fdb"
            if os.path.exists(db): os.remove(db)
            subprocess.run([f"{R}/bin/isql", "-q"], input=f"set sql dialect {d};\ncreate database '{db}' user SYSDBA;\ncommit;\n",
                           text=True, env=env, capture_output=True)
            wf = f"{out}/{b}-{ch}.sql"; open(wf, "w").write(text)
            before = open(log, errors="replace").read() if os.path.exists(log) else ""
            p = subprocess.run([f"{R}/bin/isql", "-q", "-e", "-m", "-ch", ch, "-sql_dialect", d, "-user", "SYSDBA", db, "-i", wf],
                               env=env, capture_output=True, text=True, errors="replace")
            open(f"{out}/{b}-{ch}.out", "w").write(p.stdout + p.stderr)
            if p.returncode not in (134, -6):
                print(f"{b} {ch}: exit {p.returncode}", flush=True); break
            after = open(log, errors="replace").read() if os.path.exists(log) else ""
            new = after[len(before):]
            a = re.findall(r"Assertion .*", new)
            echoed = [l for l in (p.stdout + p.stderr).splitlines() if START.match(l)]
            last = echoed[-1] if echoed else None
            if not last or last not in text:
                print(f"{b} {ch}: abort on a statement I can't take out: {last!r}", flush=True); break
            aborts.setdefault(last, set()).add(a[-1] if a else "?")
            text = text.replace(last + "\n", "-- (aborted on debug build) " + last + "\n", 1)
for s, a in aborts.items():
    print(f"ABORT {sorted(a)} :: {s}")
print(f"{len(aborts)} distinct statements abort; {runs} isql runs")
