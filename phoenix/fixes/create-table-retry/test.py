"""Tests for CREATE TABLE after a failed CREATE TABLE in the same transaction (#4067).

    uv run --project phoenix/bench python phoenix/fixes/create-table-retry/test.py <engine root>

Uses the tree's own isql, embedded, one database per case, so a crash shows as isql's exit code (139 = SIGSEGV).
Each case runs its statements, commits, then checks the table works: two inserts of the same id (the second
refused when there's a primary key), and a count. Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

BIG = ", ".join(f"data{i} varchar(8000)" for i in range(1, 61))   # about 1.9 MB a record in UTF8: refused
OFF = "set autoddl off;\n"

# name, statements before the commit, the table to check, has a primary key, rows it should end with
CASES = [
    # #4067 itself: record too big, then the same table with only its primary key
    ("4067-record-too-big", OFF + f"create table test_a (id varchar(32) not null, {BIG}, primary key (id));\n"
                                  "create table test_a (id varchar(32) not null, primary key (id));\n", "test_a", True, 1),
    ("unknown-domain", OFF + "create table t (id int, x unknown_domain);\ncreate table t (id int);\n", "t", False, 2),
    ("duplicate-column", OFF + "create table t (id int, id int);\ncreate table t (id int primary key);\n", "t", True, 1),
    ("bad-foreign-key", OFF + "create table t (id int references nowhere);\ncreate table t (id int);\n", "t", False, 2),
    ("fail-twice", OFF + "create table t (id int, x unknown_domain);\ncreate table t (id int, id int);\n"
                         "create table t (id int primary key);\n", "t", True, 1),
    ("other-table-between", OFF + "create table t (id int, x unknown_domain);\ncreate table u (id int);\n"
                                  "create table t (id int primary key);\n", "t", True, 1),
    ("other-name-after", OFF + "create table t (id int, x unknown_domain);\ncreate table u (id int primary key);\n", "u", True, 1),
    ("recreate-after", OFF + "create table t (id int, x unknown_domain);\nrecreate table t (id int primary key);\n", "t", True, 1),
    ("gtt-after", OFF + "create table t (id int, x unknown_domain);\n"
                        "create global temporary table t (id int primary key) on commit preserve rows;\n", "t", True, 1),
    # controls - as before
    ("autoddl-on", f"create table test_a (id varchar(32) not null, {BIG}, primary key (id));\n"
                   "create table test_a (id varchar(32) not null, primary key (id));\n", "test_a", True, 1),
    ("rollback-between", OFF + "create table t (id int, x unknown_domain);\nrollback;\ncreate table t (id int primary key);\n", "t", True, 1),
    ("plain", OFF + "create table t (id int primary key);\n", "t", True, 1),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        for i, (name, sql, table, pk, rows) in enumerate(CASES):
            db = Path(work) / f"d{i}.fdb"
            run = isql(f"create database '{db}' default character set utf8;\n{sql}commit;\n")
            if run.returncode < 0 or run.returncode > 128:
                got = f"crash (isql exit {run.returncode})"
                ok = False
            else:
                check = isql(f"set heading off;\ninsert into {table} (id) values (1);\ninsert into {table} (id) values (1);\n"
                             f"select count(*) from {table};\n", db)
                count = check.stdout.split()[:1]
                dup_refused = "violation of PRIMARY or UNIQUE KEY" in check.stderr
                ok = count == [str(rows)] and dup_refused == pk
                got = f"table works: {count[0] if count else '-'} row(s)" + (", duplicate refused" if dup_refused else "")
                if not count:
                    got = "table missing: " + " | ".join(l for l in check.stderr.splitlines() if l.startswith("-"))[:80]
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  {name:<22} {got}")
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
