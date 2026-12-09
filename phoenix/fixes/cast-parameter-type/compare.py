"""Compare two run.sh outputs of sweep.sql statement by statement.

    python3 compare.py <master.txt> <fix.txt>

Prints one line per statement: whether it prepares (or runs) on master and on the fix,
and whether the output is the same. Exit code: the number of statements that work on
master and give different output on the fix (must be 0).
"""
import re
import sys

START = re.compile(r"^(select|insert|update|delete|merge|with|execute block|execute procedure|call|set |create|commit)", re.I)


def chunks(path):
    out, key, buf, block = {}, None, [], False
    for line in open(path, encoding="utf-8", errors="replace"):
        line = line.rstrip("\n")
        if not block and START.match(line):
            if key:
                out[key] = buf
            key, buf = line, []
            block = line.lower().startswith("execute block") and not line.rstrip().endswith("end^")
            continue
        if block:
            if line.endswith("end^"):
                block = False
            key += " " + line.strip() if "execute statement" in line else ""
            continue
        buf.append(line)
    if key:
        out[key] = buf
    return out


m, f = chunks(sys.argv[1]), chunks(sys.argv[2])
bad = 0
for k in m:
    if not re.match(r"(select|insert|update|delete|merge|with|execute block|execute procedure|call)", k, re.I):
        continue
    mo, fo = m[k], f.get(k)
    mfail = any("Statement failed" in x for x in mo)
    ffail = fo is None or any("Statement failed" in x for x in fo)
    same = mo == fo
    if not mfail and not same:
        bad += 1
        verdict = "CHANGED (works on master)"
    elif mfail and not ffail:
        verdict = "fixed (fails on master)"
    elif mfail and not same:
        verdict = "fails on both, other error"
    elif mfail:
        verdict = "fails on both, same error"
    else:
        verdict = "same"
    print(f"{verdict:30} {k[:150]}")
print(f"\n{bad} statement(s) that work on master changed on the fix")
sys.exit(bad)
