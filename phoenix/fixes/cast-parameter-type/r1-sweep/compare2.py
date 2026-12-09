# compare2.py <script.sql> <master.out> <fix.out>: split outputs on the echoed script lines,
# classify each statement; print CHANGED ones (work on master, differ on fix) in full.
import sys, re
lines = [l.rstrip("\n") for l in open(sys.argv[1])]
keys = set(l for l in lines if re.match(r"(select|insert|update|merge|execute block)", l))
def split(p):
    out, k, buf = {}, None, []
    for l in open(p, errors="replace"):
        l = l.rstrip("\n")
        if l in keys:
            if k: out[k] = buf
            k, buf = l, []
        elif k:
            buf.append(re.sub(r"After line \d+|At line \d+", "line N", l))
    if k: out[k] = buf
    return out
m, f = split(sys.argv[2]), split(sys.argv[3])
from collections import Counter
c = Counter(); changed = []
for k in [l for l in lines if l in keys]:
    mo, fo = m.get(k, ["<missing>"]), f.get(k, ["<missing>"])
    fail = lambda o: any("Statement failed" in x or "<missing>" in x for x in o)
    mf, ff = fail(mo), fail(fo)
    if not mf and mo != fo: v = "CHANGED"; changed.append((k, mo, fo))
    elif not mf: v = "same-ok"
    elif not ff: v = "fixed"
    elif mo != fo: v = "fail-both-other"
    else: v = "fail-both-same"
    c[v] += 1
    if v in ("fixed", "fail-both-other") and len(sys.argv) > 4: print(v, k)
print(dict(c))
for k, mo, fo in changed:
    print("=== CHANGED:", k)
    import difflib
    for d in difflib.unified_diff(mo, fo, "master", "fix", lineterm="", n=0): print(d)
