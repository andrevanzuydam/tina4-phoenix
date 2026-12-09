"""For every statement that works on master and gives other output on the fix, print the
lines that differ, and say whether each one is master's NULL (SQL_NULL) parameter type
being replaced. Uses r2-sweep/compare2.py's statement split.

    python3 changed-lines.py <master.txt> <fix.txt>
Exit code: the number of changed statements whose master lines are not all SQL_NULL types.
"""
import difflib
import importlib.util
import sys
from pathlib import Path

spec = importlib.util.spec_from_file_location("c2", Path(__file__).parent / "r2-sweep/compare2.py")
src = (Path(__file__).parent / "r2-sweep/compare2.py").read_text()
chunks_src = src.split("m, f = chunks")[0]
ns = {}
exec(chunks_src, ns)
m, f = ns["chunks"](sys.argv[1]), ns["chunks"](sys.argv[2])
other = 0
for k, mo in m.items():
    fo = f.get(k)
    if any("Statement failed" in x for x in mo) or mo == fo:
        continue
    gone = [l for l in difflib.ndiff(mo, fo or []) if l.startswith("- ")]
    came = [l for l in difflib.ndiff(mo, fo or []) if l.startswith("+ ")]
    null_only = all("32766 NULL" in l for l in gone if "sqltype" in l) and \
        all("sqltype" in l for l in gone)
    if not null_only:
        other += 1
    print(("NULL->type " if null_only else "OTHER      ") + k[:140])
    for l in gone + came:
        print("    " + l)
print(f"{other} changed statement(s) other than a NULL parameter type replaced")
sys.exit(other)
