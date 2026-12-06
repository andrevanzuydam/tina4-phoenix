"""Tests for isql's SHOW CHECK with no name, a table name or a check constraint name (#5471).

    uv run --project phoenix/bench python phoenix/fixes/isql-show-check/test.py <engine root>

Uses the tree's own isql, embedded, a fresh database per case. Help lists `SHOW CHECK [<name>]`: with no
name it lists every table's check constraints (or says there are none), with a table name that table's,
and a check constraint's name shows that constraint. Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

TABLES = """
recreate table test (x int, y int, constraint test_chk check (x + y > 0));
recreate table t2 (a int check (a > 1));
recreate table plain (a int);
commit;
"""

# (name, setup, command, text that must appear, text that must not)
CASES = [
    ("5471-constraint-name", TABLES, "show check test_chk;", ["TEST_CHK", "x + y > 0"], ["There is no table"]),
    ("no-name-lists-all", TABLES, "show check;", ["TEST_CHK ON PUBLIC.TEST", "INTEG_1 ON PUBLIC.T2", "a > 1"], ["Command error"]),
    ("no-name-empty-database", "", "show check;", ["There are no check constraints in this database"], ["Command error"]),
    ("table-name-as-before", TABLES, "show check test;", ["CONSTRAINT TEST_CHK:", "x + y > 0"], ["INTEG_1"]),
    ("table-without-checks-as-before", TABLES, "show check plain;", ["There are no check constraints on table PLAIN"], []),
    ("unknown-name-as-before", TABLES, "show check nosuch;", ["There is no table NOSUCH in this database"], []),
    ("schema-qualified-table", TABLES, "show check public.test;", ["TEST_CHK"], ["INTEG_1"]),
]


def main():
    failed = 0
    for name, setup, command, must, mustnot in CASES:
        with tempfile.TemporaryDirectory() as work:
            db = Path(work) / "t.fdb"
            run = subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=f"create database '{db}';\n{setup}\n{command}\n",
                                 capture_output=True, text=True, env=ENV)
            out = run.stdout + run.stderr
            problems = [f"missing '{m}'" for m in must if m not in out] + [f"has '{m}'" for m in mustnot if m in out]
            failed += bool(problems)
            print(f"{'ok  ' if not problems else 'FAIL'} {name}" + (": " + "; ".join(problems) + " | " + " ".join(out.split())[:100] if problems else ""))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
