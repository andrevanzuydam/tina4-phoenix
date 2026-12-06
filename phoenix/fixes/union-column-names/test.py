"""Tests that UNION result columns get the names their expressions get outside a UNION (#6182).

    uv run --project phoenix/bench python phoenix/fixes/union-column-names/test.py <engine root>

Uses the tree's own isql with SET SQLDA_DISPLAY, embedded, one database. Without a UNION
`select rdb$get_context('SYSTEM', 'CURRENT_USER') from rdb$database` describes the column as RDB$GET_CONTEXT;
with a UNION it was described with an empty name and alias. Each case compares the names of a UNION with
those of its first SELECT alone. Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

SETUP = """
create table t (a int, s varchar(10));
set term ^;
create function f (x int) returns int as begin return x * 2; end^
set term ;^
commit;
"""

SELECTS = [
    ("6182-get-context", "rdb$get_context('SYSTEM', 'CURRENT_USER'), r.rdb$character_set_name", "rdb$database r"),
    ("system-functions", "upper(s), abs(a), lpad(s, 3)", "t"),
    ("stored-function", "f(a)", "t"),
    ("cast-and-arithmetic", "cast(a as bigint), a + 1, s || 'x'", "t"),
    ("coalesce-case-subquery", "coalesce(a, 0), case when a > 0 then 1 end, (select 1 from rdb$database)", "t"),
    ("literals-of-other-lengths", "'ab', power(3, 2)", "rdb$database union all select 'abcdef', power(3, 2) from rdb$database"),
    # unchanged kinds
    ("fields-literals-aggregate", "a, 'lit', 5, count(*)", "t group by a"),
]


def names(db, select):
    run = subprocess.run([ISQL, "-q", "-user", "SYSDBA", str(db)],
                         input=f"set sqlda_display on;\nset planonly;\n{select};\n", capture_output=True, text=True, env=ENV)
    return re.findall(r":\s+name:\s*(\S*)\s+alias:\s*(\S*)", run.stdout) or [("ERR", " ".join(run.stderr.split())[:80])]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=f"create database '{db}';\n{SETUP}", capture_output=True, text=True, env=ENV)
        for name, cols, src in SELECTS:
            single = names(db, f"select {cols} from {src.split(' union all ')[0]}")
            union = names(db, f"select {cols} from {src} union all select {cols} from {src}")
            blank = any(not n or not a for n, a in union)
            ok = union == single and not blank
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {union}" + ("" if ok else f" (alone: {single})"))
    print(f"{len(SELECTS) - failed}/{len(SELECTS)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
