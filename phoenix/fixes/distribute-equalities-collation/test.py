"""Tests that a predicate isn't copied across an equality of text fields with different collations (#6343).

    uv run --project phoenix/bench python phoenix/fixes/distribute-equalities-collation/test.py <engine root>

Uses the tree's own isql, embedded, one UTF8 database. With T_CI.ID (UNICODE_CI) = T_CS.ID (UNICODE), the
optimizer copied `t_ci.id like '%bc%'` (or `= 'abcd'`) onto T_CS.ID, where it's case sensitive: the outer
join lost T_CS's half, the inner join lost the row. Same-collation joins still get the copy (and its index).
Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k not in ("FIREBIRD_BOOT_BUILD", "LANG", "LC_ALL")} | {"FIREBIRD": str(ROOT), "LC_ALL": "en_US.UTF-8"}
ISQL = str(ROOT / "bin/isql")

SETUP = """
create table t_ci (id varchar(10) character set utf8 primary key collate unicode_ci, payload integer);
create table t_cs (id varchar(10) character set utf8 primary key collate unicode, payload integer);
create table t_cs2 (id varchar(10) character set utf8 primary key collate unicode, payload integer);
create table t_w (id varchar(10) character set win1252 primary key collate pxw_intl, payload integer);
insert into t_cs values ('ABCD', -100);
insert into t_ci values ('ABCD', 22);
insert into t_cs2 values ('ABCD', 7);
insert into t_w values ('ABCD', 5);
commit;
"""

CASES = [
    ("6343-left-join-like", "select t_ci.payload || '/' || coalesce(t_cs.payload, 0) r from t_ci left join t_cs on t_cs.id = t_ci.id where t_ci.id like '%bc%'", "22/-100"),
    ("inner-join-like", "select t_ci.payload || '/' || t_cs.payload r from t_ci join t_cs on t_cs.id = t_ci.id where t_ci.id like '%bc%'", "22/-100"),
    ("left-join-equals", "select t_ci.payload || '/' || coalesce(t_cs.payload, 0) r from t_ci left join t_cs on t_cs.id = t_ci.id where t_ci.id = 'abcd'", "22/-100"),
    ("left-join-containing", "select t_ci.payload || '/' || coalesce(t_cs.payload, 0) r from t_ci left join t_cs on t_cs.id = t_ci.id where t_ci.id containing 'bc'", "22/-100"),
    ("other-charset", "select t_w.payload || '/' || coalesce(t_cs.payload, 0) r from t_w left join t_cs on t_cs.id = t_w.id where t_w.id = 'ABCD'", "5/-100"),
    # same collation: results and the copied predicate as before
    ("same-collation", "select t_cs.payload || '/' || t_cs2.payload r from t_cs join t_cs2 on t_cs2.id = t_cs.id where t_cs.id = 'ABCD'", "-100/7"),
    ("same-collation-case", "select count(*) r from t_cs join t_cs2 on t_cs2.id = t_cs.id where t_cs.id = 'abcd'", "0"),
]

PLAN = ("same-collation-copies-predicate",
        "select * from t_cs join t_cs2 on t_cs2.id = t_cs.id where t_cs.id = 'ABCD'", 2)


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA", "-ch", "utf8"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        run = isql(f"create database '{db}' default character set utf8;\n{SETUP}")
        if run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        for name, query, want in CASES:
            out = isql(f"set list on;\n{query};\n", db)
            m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
            got = m.group(1) if m else (" ".join(out.stderr.split())[:100] or "(no row)")
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
        name, query, indexes = PLAN
        plan = [l for l in isql(f"set planonly;\n{query};\n", db).stdout.splitlines() if l.startswith("PLAN")][-1]
        ok = plan.count("INDEX") >= indexes and "NATURAL" not in plan
        failed += not ok
        print(f"{'ok  ' if ok else 'FAIL'} {name}: {plan[:120]}")
    print(f"{len(CASES) + 1 - failed}/{len(CASES) + 1} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
