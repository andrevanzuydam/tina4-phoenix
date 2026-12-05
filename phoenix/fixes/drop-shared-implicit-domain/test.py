"""Tests for dropping and altering routines whose parameters name a generated RDB$n domain (#2856).

    uv run --project phoenix/bench python phoenix/fixes/drop-shared-implicit-domain/test.py <engine root>

Uses the tree's own isql, embedded, one database per case. Every case starts with
    create table t (a int, c varchar(10))   -- columns get generated domains RDB$1 and RDB$2
runs its statements, and then checks: did each statement do what it should, does the routine still
exist or not, are RDB$1 and RDB$2 still there, and does T still work. Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

SETUP = "create table t (a int, c varchar(10));\ninsert into t values (1, 'x');\ncommit;\n"

# name, statements (isql, ^ terminator), query for the routines left, expected routines left,
# expected number of generated RDB$ domains left in the database
CASES = [
    # #2856 itself: a parameter of the type of a column's generated domain
    ("proc-type-of", ["create procedure p (x type of rdb$1) as begin end", "commit", "drop procedure p", "commit"],
     "select count(*) from rdb$procedures where rdb$procedure_name = 'P'", 0, 2),
    ("proc-domain-name", ["create procedure p (x rdb$1) as begin end", "commit", "drop procedure p", "commit"],
     "select count(*) from rdb$procedures where rdb$procedure_name = 'P'", 0, 2),
    ("proc-output", ["create procedure p returns (y type of rdb$2) as begin end", "commit", "drop procedure p", "commit"],
     "select count(*) from rdb$procedures where rdb$procedure_name = 'P'", 0, 2),
    ("func-type-of", ["create function f (x type of rdb$1) returns int as begin return 1; end", "commit", "drop function f", "commit"],
     "select count(*) from rdb$functions where rdb$function_name = 'F'", 0, 2),
    ("func-returns", ["create function f returns type of rdb$2 as begin return 'a'; end", "commit", "drop function f", "commit"],
     "select count(*) from rdb$functions where rdb$function_name = 'F'", 0, 2),
    ("proc-alter", ["create procedure p (x type of rdb$1) as begin end", "commit",
                    "alter procedure p (x int) as begin end", "commit"],
     "select count(*) from rdb$procedure_parameters where rdb$procedure_name = 'P' and rdb$field_source starting 'RDB$'", 1, 3),
    ("package", ["create package pk as begin procedure pp (x type of rdb$1); end",
                 "create package body pk as begin procedure pp (x type of rdb$1) as begin end end", "commit",
                 "drop package pk", "commit"],
     "select count(*) from rdb$packages where rdb$package_name = 'PK'", 0, 2),
    ("two-procs-share", ["create procedure p (x type of rdb$1) as begin end",
                         "create procedure q (x type of rdb$1) as begin end", "commit", "drop procedure p", "commit",
                         "drop procedure q", "commit"],
     "select count(*) from rdb$procedures where rdb$procedure_name in ('P', 'Q')", 0, 2),
    # controls - a parameter's own generated domain still goes with it
    ("own-domain-dropped", ["create procedure p (x int, y varchar(5)) returns (z int) as begin end", "commit",
                            "drop procedure p", "commit"],
     "select count(*) from rdb$procedures where rdb$procedure_name = 'P'", 0, 2),
    ("own-func-domain-dropped", ["create function f (x int) returns varchar(5) as begin return 'a'; end", "commit",
                                 "drop function f", "commit"],
     "select count(*) from rdb$functions where rdb$function_name = 'F'", 0, 2),
    ("package-own-domains", ["create package pk as begin procedure pp (x int); function ff (y varchar(5)) returns int; end",
                             "create package body pk as begin procedure pp (x int) as begin end "
                             "function ff (y varchar(5)) returns int as begin return 1; end end", "commit",
                             "drop package pk", "commit"],
     "select count(*) from rdb$packages where rdb$package_name = 'PK'", 0, 2),
    ("recreate-after-drop", ["create procedure p (x type of rdb$1) as begin end", "commit", "drop procedure p", "commit",
                             "create procedure p (x type of rdb$1) as begin end", "commit"],
     "select count(*) from rdb$procedures where rdb$procedure_name = 'P'", 1, 2),
    ("variable", ["create procedure p as declare v type of rdb$1; begin end", "commit", "drop procedure p", "commit"],
     "select count(*) from rdb$procedures where rdb$procedure_name = 'P'", 0, 2),
    ("user-domain", ["create domain d int", "create procedure p (x d) as begin end", "commit", "drop procedure p", "commit"],
     "select count(*) from rdb$procedures where rdb$procedure_name = 'P'", 0, 2),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def scalar(db, query):
    out = isql(f"set heading off;\n{query};\n", db).stdout.split()
    return int(out[0]) if out and out[0].lstrip("-").isdigit() else out


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        for i, (name, statements, query, routines, domains) in enumerate(CASES):
            db = Path(work) / f"d{i}.fdb"
            body = "".join(f"{s}^\n" for s in statements)
            run = isql(f"create database '{db}';\n{SETUP}set term ^;\n{body}set term ;^\n")
            errors = [l.strip() for l in run.stderr.splitlines() if l.strip() and not l.startswith("After line")]
            left = scalar(db, query)
            generated = scalar(db, "select count(*) from rdb$fields where rdb$field_name starting 'RDB$' and rdb$system_flag = 0")
            table = isql("set heading off;\nselect a || c from t;\n", db).stdout.split()
            ok = not errors and left == routines and generated == domains and table[:1] == ["1x"]
            failed += not ok
            detail = f"routines left {left}, generated domains {generated}, t {'ok' if table[:1] == ['1x'] else table}"
            print(f"{'PASS' if ok else 'FAIL'}  {name:<24} {detail}" + (f"  | {' '.join(errors)[:110]}" if errors else ""))
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
