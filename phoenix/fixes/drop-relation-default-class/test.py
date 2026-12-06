"""Tests that DROP TABLE / DROP VIEW remove the relation's default security class (#6868).

    uv run --project phoenix/bench python phoenix/fixes/drop-relation-default-class/test.py <engine root>

Uses the tree's own isql, embedded. Creating a table or view gives it RDB$SECURITY_CLASS (SQL$n) and
RDB$DEFAULT_CLASS (SQL$DEFAULTn); DROP removed only the first, so each create/drop left a
SQL$DEFAULTn row in RDB$SECURITY_CLASSES. Each case counts the classes the object left behind.
Exit code = failed cases.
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

CASES = [
    ("6868-table-and-view", "create table t (id int);\ncreate view v as select * from t;\ncommit;\ndrop view v;\ndrop table t;\ncommit;\n"),
    ("table-with-grants", "create table t (id int, x int);\ngrant select, update (x) on t to public;\ncommit;\ndrop table t;\ncommit;\n"),
    ("recreate-table", "create table t (id int);\ncommit;\nrecreate table t (id int, y int);\ncommit;\ndrop table t;\ncommit;\n"),
    ("gtt", "create global temporary table g (id int) on commit delete rows;\ncommit;\ndrop table g;\ncommit;\n"),
]

COUNT = "set list on;\nselect count(*) n from rdb$security_classes where rdb$security_class not in (select s from base_classes);\n"


def isql(script, db=None):
    return subprocess.run([ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else []), input=script,
                          capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        for i, (name, ddl) in enumerate(CASES):
            db = Path(work) / f"t{i}.fdb"
            isql(f"create database '{db}';\ncreate table base_classes (s varchar(63));\ncommit;\n"
                 "insert into base_classes select rdb$security_class from rdb$security_classes;\ncommit;\n")
            run = isql(ddl, db)
            out = isql(COUNT, db).stdout
            left = re.search(r"^N\s+(\d+)", out, re.M).group(1)
            ok = left == "0" and not run.stderr.strip()
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {left} class(es) left" + (f" {' '.join(run.stderr.split())[:80]}" if run.stderr.strip() else ""))
        # a surviving table keeps working grants after another table is dropped
        db = Path(work) / "keep.fdb"
        isql(f"create database '{db}';\ncreate table keep (id int, x int);\ncreate table gone (id int);\n"
             "grant select, update (x) on keep to public;\ncommit;\ndrop table gone;\ncommit;\n")
        out = isql("set list on;\nselect count(*) n from rdb$user_privileges where rdb$relation_name = 'KEEP' and rdb$user = 'PUBLIC';\n"
                   "select count(*) d from rdb$relations r join rdb$security_classes s on s.rdb$security_class = r.rdb$default_class where r.rdb$relation_name = 'KEEP';\n", db).stdout
        n, d = re.search(r"^N\s+(\d+)", out, re.M).group(1), re.search(r"^D\s+(\d+)", out, re.M).group(1)
        ok = n == "2" and d == "1"
        failed += not ok
        print(f"{'ok  ' if ok else 'FAIL'} other-table-keeps-grants: {n} privileges, default class present {d}")
    print(f"{len(CASES) + 1 - failed}/{len(CASES) + 1} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
