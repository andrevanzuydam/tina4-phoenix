"""Compare two isql outputs of sweep.sql statement by statement.

    python3 compare.py sweep.sql master.out fix.out

A statement may differ only if master failed it with "numeric value is out of range"
(the bug); every other difference - result, plan, described type, error - is a change to
something that works today, and is listed as such. Exit code: number of such changes.
"""
import re
import sys

sql, m_out, f_out = sys.argv[1:4]
stmts = []
echo = False
for line in open(sql):
    line = line.rstrip("\n")
    if line == "set echo on;":
        echo = True
        continue
    if echo and line and not line.startswith("set "):
        stmts.append(line)


def blocks(path):
    lines = open(path, errors="replace").read().splitlines()
    out, cur, i = {}, None, 0
    for line in lines:
        if i < len(stmts) and line.strip() == stmts[i].strip():
            cur = i
            out[cur] = []
            i += 1
            continue
        if cur is not None:
            # the script runs from a temporary folder of its own on each engine
            out[cur].append(re.sub(r" in file \S+$", "", line))
    return out, i


m, mi = blocks(m_out)
f, fi = blocks(f_out)
print(f"statements: {len(stmts)}, found in master output {mi}, in fix output {fi}")
same = bug_fixed = changed = plan_type = 0
m_err = f_err = 0
for k, s in enumerate(stmts):
    a = "\n".join(m.get(k, ["<missing>"])).strip()
    b = "\n".join(f.get(k, ["<missing>"])).strip()
    m_err += "Statement failed" in a
    f_err += "Statement failed" in b
    desc = lambda t: [l for l in t.splitlines() if l.lstrip().startswith(("PLAN", "Select Expression", "->", "INPUT", "OUTPUT", ":"))
                          or re.match(r"\d\d: sqltype", l)]
    if desc(a) != desc(b) and not ("Statement failed" in a and "out of range" in a):
        plan_type += 1
        print(f"PLAN OR TYPE CHANGED  {s}")
    if a == b:
        same += 1
    elif "numeric value is out of range" in a and "Statement failed" in a:
        bug_fixed += 1
        if "--show-fixed" in sys.argv:
            print(f"FIXED  {s}\n  master: {a[-160:]!r}\n  fix:    {b[-300:]!r}")
    else:
        changed += 1
        print(f"CHANGED  {s}\n--- master\n{a}\n--- fix\n{b}\n")
print(f"same {same}, master overflow now answered {bug_fixed}, other changes {changed}; "
      f"failing statements: master {m_err}, fix {f_err}; plans or described types changed {plan_type}")
sys.exit(changed + plan_type)
