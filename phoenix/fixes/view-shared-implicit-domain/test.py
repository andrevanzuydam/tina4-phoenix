"""Tests for altering a view whose expression column's domain another view uses (#5140).

    uv run --project phoenix/bench python phoenix/fixes/view-shared-implicit-domain/test.py <engine root>

Uses the tree's own isql and gbak, embedded, a fresh database per case. When a view column changes from an
expression (an implicit RDB$n domain) to a plain column, the old domain is dropped only if no other view's
column still uses it, so CREATE OR ALTER no longer fails with "cannot delete DOMAIN RDB$n, there are 1
dependencies". Unused domains are still removed. Exit code = failed cases.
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
GBAK = str(ROOT / "bin/gbak")

LEVELS = """
create domain xint as integer;
create view view_level1 (id) as select cast(null as xint) from rdb$database;
create view view_level2 (id) as select id from view_level1;
create table t (id xint);
commit;
insert into t values (7);
commit;
"""
ALTER1 = "create or alter view view_level1 (id) as select id from t;\ncommit;"
IMPLICIT = "select count(*) from rdb$fields where rdb$field_name starting with 'RDB$' and rdb$system_flag = 0"

CASES = [
    ("5140-as-reported", LEVELS, ALTER1, "select id r from view_level2;", "7"),
    ("level1-reads", LEVELS, ALTER1, "select id r from view_level1;", "7"),
    ("level1-on-xint", LEVELS, ALTER1, "select trim(rdb$field_source) r from rdb$relation_fields where rdb$relation_name = 'VIEW_LEVEL1';", "XINT"),
    ("union-variant", """
create view a as select d.rdb$relation_id val from rdb$database d union all select d.rdb$relation_id from rdb$database d;
create view b as select val from a;
commit;""", "alter view a as select d.rdb$relation_id val from rdb$database d;\ncommit;", "select count(*) r from b;", "1"),
    ("two-dependents", LEVELS + "create view view_level2b (id) as select id from view_level1;\ncommit;", ALTER1,
     "select (select count(*) from view_level2) + (select count(*) from view_level2b) r from rdb$database;", "2"),
    ("drop-dependent-removes-domain", LEVELS, ALTER1 + "\ndrop view view_level2;\ncommit;", f"select ({IMPLICIT}) r from rdb$database;", "0"),
    ("no-dependent-no-leftover", """
create table t (id int);
create view v (id) as select cast(null as integer) from rdb$database;
commit;""", "create or alter view v (id) as select id from t;\ncommit;", f"select ({IMPLICIT} and rdb$field_name not in (select rdb$field_source from rdb$relation_fields where rdb$relation_name = 'T')) r from rdb$database;", "0"),
    ("expression-to-expression", LEVELS, "create or alter view view_level1 (id) as select cast(5 as xint) from rdb$database;\ncommit;", "select id r from view_level2;", "5"),
    ("backup-restore", LEVELS, ALTER1, "GBAK", "7"),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def value(out):
    m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
    return m.group(1) if m else (" ".join(out.stderr.split())[:100] or "(no row)")


def main():
    failed = 0
    for name, setup, change, check, want in CASES:
        with tempfile.TemporaryDirectory() as work:
            db = Path(work) / "t.fdb"
            run = isql(f"create database '{db}';\n{setup}")
            if run.returncode or run.stderr.strip():
                print(f"FAIL {name}: setup {' '.join(run.stderr.split())[:100]}")
                failed += 1
                continue
            err = " ".join(isql(change + "\n", db).stderr.split())
            if err:
                got = err[:110]
            elif check == "GBAK":
                fbk, db2 = Path(work) / "t.fbk", Path(work) / "t2.fdb"
                b = subprocess.run([GBAK, "-b", "-user", "SYSDBA", str(db), str(fbk)], capture_output=True, text=True, env=ENV)
                r = subprocess.run([GBAK, "-c", "-user", "SYSDBA", str(fbk), str(db2)], capture_output=True, text=True, env=ENV)
                got = (" ".join((b.stderr + r.stderr).split())[:110]) or value(isql("set list on;\nselect id r from view_level2;\n", db2))
            else:
                got = value(isql(f"set list on;\n{check}\n", db))
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
