"""Tests for isql -x when an object's source ends in a line comment (#2827).

    uv run --project phoenix/bench python phoenix/fixes/isql-extract-line-comment/test.py <engine root>

Uses the tree's own isql, embedded. Each object is created with a "-- comment" on the last line of its
source, the database is extracted with isql -x, the script is replayed into a fresh database, and the
object must exist there. Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

# name, DDL in isql syntax with ^ as terminator (setup first), query that returns 1 when the object
# exists after the replay. Each case gets its own database, so one broken statement can't hide another.
CASES = [
    ("view-line-comment", "create view v1 as select 1 n from rdb$database -- trailing comment\n^",
     "select count(*) from rdb$relations where rdb$relation_name = 'V1'"),
    ("view-comment-then-blank", "create view v2 as select 2 n from rdb$database -- comment\n\n^",
     "select count(*) from rdb$relations where rdb$relation_name = 'V2'"),
    ("view-dashes-in-string", "create view v3 as select '--' s from rdb$database\n^",
     "select count(*) from rdb$relations where rdb$relation_name = 'V3'"),
    ("view-block-comment", "create view v4 as select 4 n from rdb$database /* block */\n^",
     "select count(*) from rdb$relations where rdb$relation_name = 'V4'"),
    ("view-plain", "create view v5 as select 5 n from rdb$database\n^",
     "select count(*) from rdb$relations where rdb$relation_name = 'V5'"),
    ("view-on-commented-view", "create view v1 as select 1 n from rdb$database -- c\n^\ncreate view v6 as select n from v1\n^",
     "select count(*) from rdb$relations where rdb$relation_name = 'V6'"),
    ("procedure", "create procedure p1 as begin end -- trailing comment\n^",
     "select count(*) from rdb$procedures where rdb$procedure_name = 'P1'"),
    ("function", "create function f1 returns int as begin return 1; end -- trailing comment\n^",
     "select count(*) from rdb$functions where rdb$function_name = 'F1'"),
    ("trigger", "create table t (i int)^\ncreate trigger t1 for t active before insert as begin end -- trailing comment\n^",
     "select count(*) from rdb$triggers where rdb$trigger_name = 'T1'"),
    ("package-header", "create package pk1 as begin procedure pp; end -- trailing comment\n^",
     "select count(*) from rdb$packages where rdb$package_name = 'PK1'"),
    ("package-body", "create package pk1 as begin procedure pp; end^\ncreate package body pk1 as begin procedure pp as begin end end -- trailing comment\n^",
     "select count(*) from rdb$packages where rdb$package_name = 'PK1' and rdb$package_body_source is not null"),
    ("domain-check", "create domain d_pos int check (value > 0) -- trailing comment\n^",
     "select count(*) from rdb$fields where rdb$field_name = 'D_POS' and rdb$validation_source is not null"),
    ("procedure-no-comment", "create procedure p2 as begin end\n^",
     "select count(*) from rdb$procedures where rdb$procedure_name = 'P2'"),
    ("check-constraint", "create table c (i int, constraint c_pos check (i > 0) -- trailing comment\n)^",
     "select count(*) from rdb$relation_constraints where rdb$constraint_name = 'C_POS'"),
]


def isql(*args, script):
    return subprocess.run([ISQL, "-q", "-user", "SYSDBA", *args], input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        for i, (name, ddl, query) in enumerate(CASES):
            src, dst = Path(work) / f"s{i}.fdb", Path(work) / f"d{i}.fdb"
            made = isql(script=f"create database '{src}';\nset term ^;\n{ddl}\nset term ;^\ncommit;\n")
            if made.stderr.strip():
                print(f"SETUP {name}: {made.stderr.strip()[:120]}")
                failed += 1
                continue
            extract = subprocess.run([ISQL, "-x", "-user", "SYSDBA", str(src)], capture_output=True, text=True, env=ENV).stdout
            replay = isql(script=f"create database '{dst}';\n{extract}\ncommit;\n")
            out = isql(str(dst), script=f"set heading off;\n{query};\n").stdout.split()
            ok = out[:1] == ["1"] and "Statement failed" not in replay.stderr
            failed += not ok
            err = " | ".join(l.strip() for l in replay.stderr.splitlines() if l.startswith(("Statement failed", "-Token")))
            print(f"{'PASS' if ok else 'FAIL'}  {name:<24} {'replayed' if ok else 'replay broke: ' + err[:90]}")
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
