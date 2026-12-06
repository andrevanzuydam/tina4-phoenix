"""Tests for ALTER TABLE ... DROP CONSTRAINT c, DROP column when c depends on that column (#5717).

    uv run --project phoenix/bench python phoenix/fixes/drop-constraint-and-column/test.py <engine root>

Uses the tree's own isql, embedded, a fresh database per case. Constraint drops are carried out after the
other clauses, and dropping the column already removes a CHECK or UNIQUE constraint on it, so the statement
failed with "CONSTRAINT ... does not exist". A constraint that never existed must still be refused.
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

LEFT = ("select (select count(*) from rdb$relation_fields where rdb$relation_name = 'T' and rdb$field_name = 'FOO') || '/' || "
        "(select count(*) from rdb$relation_constraints where rdb$relation_name = 'T' and rdb$constraint_type <> 'NOT NULL') r from rdb$database;")

# (name, setup, the ALTER, error text expected or None, what LEFT must show: FOO columns / constraints left)
CASES = [
    ("pk-on-other-column", "create table t (abc int not null, foo int, constraint pk primary key (abc));",
     "alter table t drop constraint pk, drop foo;", None, "0/0"),
    ("5717-check", "create table t (abc int not null, foo int, constraint c_foo check (foo > 0));",
     "alter table t drop constraint c_foo, drop foo;", None, "0/0"),
    ("5717-unique", "create table t (abc int not null, foo int, constraint u_foo unique (foo));",
     "alter table t drop constraint u_foo, drop foo;", None, "0/0"),
    ("unique-reversed-order", "create table t (abc int not null, foo int, constraint u_foo unique (foo));",
     "alter table t drop foo, drop constraint u_foo;", None, "0/0"),
    ("check-keeps-other", "create table t (abc int not null, foo int, constraint c_foo check (foo > 0), constraint c_abc check (abc > 0));",
     "alter table t drop constraint c_foo, drop foo;", None, "0/1"),
    ("fk-on-column", "create table p (id int not null primary key);\ncreate table t (abc int, foo int, constraint fk_foo foreign key (foo) references p (id));",
     "alter table t drop constraint fk_foo, drop foo;", None, "0/0"),
    ("data-kept", "create table t (abc int not null, foo int, constraint u_foo unique (foo));\ninsert into t values (1, 1);",
     "alter table t drop constraint u_foo, drop foo;", None, "0/0"),
    # still refused
    ("unknown-constraint", "create table t (abc int not null, foo int, constraint u_foo unique (foo));",
     "alter table t drop constraint no_such, drop foo;", "CONSTRAINT NO_SUCH does not exist", "1/1"),
    ("only-drop-unknown", "create table t (abc int not null, foo int);",
     "alter table t drop constraint no_such;", "CONSTRAINT NO_SUCH does not exist", "1/0"),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    for name, setup, alter, err, left in CASES:
        with tempfile.TemporaryDirectory() as work:
            db = Path(work) / "t.fdb"
            run = isql(f"create database '{db}';\n{setup}\ncommit;\n")
            problems = []
            if run.stderr.strip():
                problems.append("setup: " + " ".join(run.stderr.split())[:80])
            else:
                got_err = " ".join(isql(f"{alter}\ncommit;\n", db).stderr.split())
                if err is None and got_err:
                    problems.append(f"error: {got_err[:90]}")
                if err is not None and err not in got_err:
                    problems.append(f"want error '{err}', got '{got_err[:80] or 'none'}'")
                out = isql(f"set list on;\n{LEFT}\n", db)
                m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
                got = m.group(1) if m else " ".join(out.stderr.split())[:60]
                if got != left:
                    problems.append(f"left {got}, want {left}")
            failed += bool(problems)
            print(f"{'ok  ' if not problems else 'FAIL'} {name}" + (": " + "; ".join(problems) if problems else ""))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
