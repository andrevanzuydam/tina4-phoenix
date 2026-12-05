"""Tests for an expression index whose expression reads its own table (#4107, related #3616).

    uv run --project phoenix/bench python phoenix/fixes/index-expression-self-read/test.py <engine root>

Uses the tree's own isql, embedded, one database per case, so an engine crash shows as isql's exit code.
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

SETUP = "create table t (id int, a int);\ncreate table u (id int, v int);\ninsert into u values (1, 10);\ncommit;\n"
REFUSED = "error: Cannot have circular dependencies with computed fields"

# name, statements, expected outcome of the CREATE INDEX, follow-up that must work afterwards
CASES = [
    # #4107 itself - today the insert after this crashes the engine
    ("4107-min", "create index t_idx on t computed by ((select min(id) from t))", REFUSED),
    ("count", "create index t_idx on t computed by ((select count(*) from t))", REFUSED),
    ("correlated", "create index t_idx on t computed by ((select max(x.a) from t x where x.id = t.id))", REFUSED),
    ("nested-subquery", "create index t_idx on t computed by (a + (select max(v) from u where u.id = (select min(id) from t)))", REFUSED),
    ("exists", "create index t_idx on t computed by (iif(exists(select 1 from t x where x.id < t.id), 1, 0))", REFUSED),
    ("union", "create index t_idx on t computed by ((select max(x) from (select v x from u union all select a from t) d))", REFUSED),
    ("unique", "create unique index t_idx on t computed by ((select min(id) from t))", REFUSED),
    # controls - expressions that don't read the table itself, as before
    ("other-table", "create index t_idx on t computed by ((select max(v) from u where u.id = t.id))", "ok"),
    ("plain-expression", "create index t_idx on t computed by (a * 2)", "ok"),
    ("upper", "create index t_idx on t computed by (upper(cast(a as varchar(10))))", "ok"),
    ("partial", "create index t_idx on t (a) where a > 0", "ok"),
]

AFTER = "insert into t values (1, 2);\ncommit;\nset heading off;\nselect count(*) from t;\n"


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV, timeout=120)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        for i, (name, ddl, want) in enumerate(CASES):
            db = Path(work) / f"d{i}.fdb"
            isql(f"create database '{db}';\n{SETUP}")
            run = isql(f"{ddl};\ncommit;\n", db)
            err = " | ".join(l.strip() for l in run.stderr.splitlines() if l.strip() and not l.startswith("After line"))
            got = "error: " + err if err else "ok"
            after = isql(AFTER, db)
            crashed = after.returncode < 0 or after.returncode > 128
            row_ok = after.stdout.split()[:1] == ["1"]
            ok = (got == "ok" if want == "ok" else want[len("error: "):] in got) and not crashed and row_ok
            failed += not ok
            tail = "insert crashed the engine" if crashed else f"insert+count -> {after.stdout.split()[:1]}"
            print(f"{'PASS' if ok else 'FAIL'}  {name:<18} {got[:90]}  | {tail}")
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
