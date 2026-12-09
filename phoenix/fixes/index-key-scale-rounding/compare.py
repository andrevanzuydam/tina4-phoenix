"""Compare sweep outputs.

    python3 compare.py sweep.sql a.out            index against natural plan on one build
    python3 compare.py sweep.sql master.out fix.out   also each statement, master against fix

One build: every "plan (t index (...))" statement must give what its "plan (t natural)" twin
gives; each one that doesn't is listed. Two builds: every statement that differs between the
builds is listed, split into index statements (expected where master's index answer was
wrong) and everything else (natural plans, the optimizer's own plans - must be identical).
"""
import re
import sys

sql = sys.argv[1]
stmts = []
echo = False
for line in open(sql):
    line = line.rstrip("\n")
    if line == "set echo on;":
        echo = True
        continue
    if echo and line:
        stmts.append(line)


def blocks(path):
    out, cur, i = {}, None, 0
    for line in open(path, errors="replace").read().splitlines():
        if i < len(stmts) and line.strip() == stmts[i].strip():
            cur = i
            out[cur] = []
            i += 1
            continue
        if cur is not None:
            out[cur].append(re.sub(r" in file \S+$", "", line))
    return {k: "\n".join(v).strip() for k, v in out.items()}, i


def wrong(b):
    n = 0
    for k, s in enumerate(stmts):
        if " index (" in s and k + 1 < len(stmts) and "natural)" in stmts[k + 1]:
            if "cannot be used in the specified plan" in (b.get(k) or ""):
                continue
            if b.get(k) != b.get(k + 1):
                n += 1
                if "-q" not in sys.argv:
                    print(f"  INDEX != NATURAL  {s}\n      index:   {b.get(k)!r}\n      natural: {b.get(k + 1)!r}")
    return n


a, ai = blocks(sys.argv[2])
print(f"statements {len(stmts)}, found {ai} in {sys.argv[2]}")
print(f"{sys.argv[2]}: index plan disagrees with natural plan in {wrong(a)} statements")
if len(sys.argv) > 3 and not sys.argv[3].startswith("-"):
    b, bi = blocks(sys.argv[3])
    print(f"statements found {bi} in {sys.argv[3]}")
    print(f"{sys.argv[3]}: index plan disagrees with natural plan in {wrong(b)} statements")
    idx = other = 0
    for k, s in enumerate(stmts):
        if a.get(k) != b.get(k):
            if " index (" in s:
                idx += 1
            else:
                other += 1
                print(f"  CHANGED (not an index plan)  {s}\n    a: {a.get(k)!r}\n    b: {b.get(k)!r}")
    print(f"between the builds: {idx} index-plan statements differ, {other} other statements differ")
