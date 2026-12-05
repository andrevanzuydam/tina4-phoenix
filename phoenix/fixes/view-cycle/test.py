"""Tests for refusing a view definition that makes views select from each other (#3129).

    uv run --project phoenix/bench python phoenix/fixes/view-cycle/test.py <engine root>

Uses the tree's own isql, embedded, one database per case. Every case starts with
    t (a int) holding 1;  v1 on t;  v2 on v1;  v3 on v2
runs its statement, then checks the statement's outcome and that every view still answers.
Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

SETUP = """create table t (a int);
insert into t values (1);
create table u (a int);
insert into u values (2);
create view v1 as select a from t;
create view v2 as select a from v1;
create view v3 as select a from v2;
create view vs as select a from t where exists (select 1 from v1);
commit;
"""

CYCLE = "error: references itself"

# name, statement(s), expected ("ok" or "error: <text>"), views that must still answer afterwards
CASES = [
    # #3129 itself: v2 is on v1, then v1 is put on v2
    ("3129-alter", "alter view v1 as select a from v2", CYCLE, ["v1", "v2", "v3"]),
    ("longer-cycle", "alter view v1 as select a from v3", CYCLE, ["v1", "v2", "v3"]),
    ("create-or-alter", "create or alter view v1 as select a from v2", CYCLE, ["v1", "v2", "v3"]),
    # a view on itself is already refused (DSQL doesn't see the view it's defining); any error will do
    ("self", "alter view v1 as select a from v1", "error: ALTER VIEW", ["v1", "v2", "v3"]),
    ("through-join", "alter view v1 as select t.a from t join v3 on v3.a = t.a", CYCLE, ["v1", "v2", "v3"]),
    ("through-subquery", "alter view v1 as select a from t where exists (select 1 from v2)", CYCLE, ["v1", "v2", "v3"]),
    ("other-view-subquery", "alter view v1 as select a from vs", CYCLE, ["v1", "v2", "v3", "vs"]),
    ("through-aggregate-subquery", "alter view v1 as select (select max(a) from v2) a from t", CYCLE, ["v1", "v2", "v3"]),
    ("through-union-subquery", "alter view v1 as select (select max(x) from (select a x from t union all select a from v3) d) a from t", CYCLE, ["v1", "v2", "v3"]),
    ("aggregate-other-table", "alter view v1 as select (select max(a) from u) a from t", "ok", ["v1", "v2", "v3"]),
    ("through-derived", "alter view v1 as select a from (select a from v2) d", CYCLE, ["v1", "v2", "v3"]),
    ("through-union", "alter view v1 as select a from t union all select a from v3", CYCLE, ["v1", "v2", "v3"]),
    ("message", "alter view v1 as select a from v2",
     'error: View "PUBLIC"."V1" references itself, directly or through other views', ["v1", "v2", "v3"]),
    ("middle-of-chain", "alter view v2 as select a from v3", CYCLE, ["v1", "v2", "v3"]),
    # controls - not cycles
    ("alter-to-other-table", "alter view v1 as select a from u", "ok", ["v1", "v2", "v3"]),
    ("alter-top", "alter view v3 as select a from v1", "ok", ["v1", "v2", "v3"]),
    ("diamond", "create view v4 as select v2.a from v2 join v3 on v3.a = v2.a", "ok", ["v1", "v2", "v3", "v4"]),
    ("alter-into-diamond", "alter view v3 as select v1.a from v1 join v2 on v2.a = v1.a", "ok", ["v1", "v2", "v3"]),
    ("same-view-twice", "alter view v3 as select x.a from v2 x join v2 y on y.a = x.a", "ok", ["v1", "v2", "v3"]),
    ("new-view", "create view v5 as select a from v3", "ok", ["v1", "v2", "v3", "v5"]),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        for i, (name, sql, want, views) in enumerate(CASES):
            db = Path(work) / f"d{i}.fdb"
            setup = isql(f"create database '{db}';\n{SETUP}")
            if setup.stderr.strip():
                print(f"SETUP {name}: {setup.stderr.strip()[:120]}")
                failed += 1
                continue
            run = isql(f"{sql};\ncommit;\n", db)
            err = " | ".join(l.strip() for l in run.stderr.splitlines() if l.strip() and not l.startswith("After line"))
            got = "error: " + err if err else "ok"
            answers = {v: isql(f"set heading off;\nselect count(*) from (select a from {v});\nselect max(a) from {v};\n", db) for v in views}
            broken = [v for v, r in answers.items() if r.stderr.strip()]
            ok = (got == "ok" if want == "ok" else want[len("error: "):] in got) and not broken
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  {name:<20} {got[:110]}" + (f"  | views failing: {broken}" if broken else ""))
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
