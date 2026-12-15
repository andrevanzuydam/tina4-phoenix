"""Tests that dropping a column removes only the CHECK constraints on that column (not reported upstream).

    uv run --project phoenix/bench python phoenix/fixes/drop-column-check-cleanup/test.py <engine root>

Uses the tree's own isql, embedded, a fresh database per case. On 6.0 the system trigger run when a column is
deleted (SystemTriggers.epp, beforeDeleteRelationField) erased every CHECK constraint of the table as soon as
one check trigger read the column: its query didn't join RDB$CHECK_CONSTRAINTS to the constraint it erases.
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

CHECKS = ("select coalesce(cast(list(trim(rdb$constraint_name), ',') as varchar(200)), '-') r from "
          "(select rdb$constraint_name from rdb$relation_constraints where rdb$relation_name = 'T' "
          "and rdb$constraint_type = 'CHECK' order by 1);")

# (name, table, the ALTER, error expected or None, CHECKs left, statement that must be refused afterwards or None)
CASES = [
    ("other-check-kept", "create table t (abc int not null, foo int, constraint c_foo check (foo > 0), constraint c_abc check (abc > 0));",
     "alter table t drop foo;", None, "C_ABC", "insert into t (abc) values (-1);"),
    ("two-other-checks-kept", "create table t (a int, b int, foo int, constraint c_foo check (foo > 0), constraint c_a check (a > 0), constraint c_b check (b < 10));",
     "alter table t drop foo;", None, "C_A,C_B", "insert into t (a, b) values (1, 20);"),
    ("both-checks-on-column-go", "create table t (a int, foo int, constraint c_foo1 check (foo > 0), constraint c_foo2 check (foo < 100), constraint c_a check (a > 0));",
     "alter table t drop foo;", None, "C_A", "insert into t (a) values (0);"),
    ("column-level-check", "create table t (a int check (a > 0), foo int check (foo > 0));",
     "alter table t drop foo;", None, "INTEG_1", "insert into t (a) values (0);"),
    ("unrelated-column", "create table t (a int, foo int, bar int, constraint c_a check (a > 0), constraint c_foo check (foo > 0));",
     "alter table t drop bar;", None, "C_A,C_FOO", "insert into t (a, foo) values (1, 0);"),
    # as before
    ("multi-column-check-blocks", "create table t (a int, foo int, constraint c_af check (a < foo));",
     "alter table t drop foo;", "", "C_AF", None),
    ("not-null-other-column", "create table t (a int not null, foo int, constraint c_foo check (foo > 0));",
     "alter table t drop foo;", None, "-", "insert into t (a) values (null);"),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    for name, table, alter, err, left, refused in CASES:
        with tempfile.TemporaryDirectory() as work:
            db = Path(work) / "t.fdb"
            run = isql(f"create database '{db}';\n{table}\ncommit;\n")
            problems = []
            got_err = " ".join(isql(f"{alter}\ncommit;\n", db).stderr.split())
            if err is None and got_err:
                problems.append(f"error: {got_err[:90]}")
            if err is not None and not got_err:
                problems.append("want an error")
            out = isql(f"set list on;\n{CHECKS}\n", db)
            m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
            got = m.group(1) if m else " ".join(out.stderr.split())[:60]
            if got != left:
                problems.append(f"checks left {got}, want {left}")
            if refused:
                ins = " ".join(isql(f"{refused}\n", db).stderr.split())
                if "violat" not in ins and "validation error" not in ins:
                    problems.append(f"'{refused}' accepted")
            failed += bool(problems)
            print(f"{'ok  ' if not problems else 'FAIL'} {name}" + (": " + "; ".join(problems) if problems else ""))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
