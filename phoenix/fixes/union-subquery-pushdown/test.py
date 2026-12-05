"""Tests for a condition comparing a UNION (or aggregate) column with a subquery (#5267).

    uv run --project phoenix/bench python phoenix/fixes/union-subquery-pushdown/test.py <engine root>

Uses the tree's own isql, embedded, one database. Plans: `v.x = (select ...)` on a UNION view must use each
branch's index, as `v.x = 1` does. Results: the rows must be the same as before for singleton, correlated,
IN, EXISTS-style and aggregate cases, including a subquery that reads the UNION itself. Exit code = failed cases.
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

SETUP = """
create table thead (id int primary key using descending index thead_pk, x int);
create table tdata_1 (x int, y int);
create table tdata_2 (x int, y int);
create index tdata_1_x on tdata_1 (x);
create index tdata_2_x on tdata_2 (x);
create view v as select x, y from tdata_1 union all select x, y from tdata_2;
create view vd as select x, y from tdata_1 union select x, y from tdata_2;
create view va (x, c, s) as select x, count(*), sum(y) from tdata_1 group by x;
create table outer_t (k int);
commit;
insert into thead values (1, 3);
insert into thead values (2, 7);
insert into outer_t values (3);
insert into outer_t values (5);
set term ^;
execute block as declare i int = 0; begin
  while (i < 2000) do begin
    insert into tdata_1 values (mod(:i, 100), :i);
    insert into tdata_2 values (mod(:i, 100), :i + 10000);
    i = i + 1;
  end
end^
set term ;^
commit;
set statistics index thead_pk;
set statistics index tdata_1_x;
set statistics index tdata_2_x;
commit;
"""

SUB = "(select h.x from thead h order by id desc rows 1)"   # 7

PLANS = [
    ("literal", "select * from v where v.x = 7", 2),
    ("5267-as-reported", f"select * from v where v.x = {SUB}", 2),
    ("subquery-on-left", f"select * from v where {SUB} = v.x", 2),
    ("subquery-range", f"select * from v where v.x >= {SUB}", 2),
    ("union-distinct", f"select * from vd where vd.x = {SUB}", 2),
    ("aggregate-view", f"select * from va where va.x = {SUB}", 1),
    ("or-with-subquery", f"select * from v where v.x = {SUB} or v.x = 1", 4),
    ("in-list-with-subquery", f"select * from v where v.x in ({SUB}, 1)", 4),
]

def q(sql):
    return f"select coalesce(cast(({sql}) as varchar(200)), '<null>') r from rdb$database"

CASES = [
    ("5267-count", q(f"select count(*) || '/' || sum(y) from v where v.x = {SUB}"), "40/238280"),
    ("literal-count", q("select count(*) || '/' || sum(y) from v where v.x = 7"), "40/238280"),
    ("range-count", q(f"select count(*) from v where v.x >= {SUB}"), "3720"),
    ("distinct-count", q(f"select count(*) from vd where vd.x = {SUB}"), "40"),
    ("aggregate-row", q(f"select c || '/' || s from va where va.x = {SUB}"), "20/19140"),
    ("or-count", q(f"select count(*) from v where v.x = {SUB} or v.x = 1"), "80"),
    ("in-count", q(f"select count(*) from v where v.x in ({SUB}, 1)"), "80"),
    ("empty-subquery", q("select count(*) from v where v.x = (select h.x from thead h where h.id = 99)"), "0"),
    ("correlated-outer", q("select count(*) from outer_t o where exists (select * from v where v.x = (select o.k from rdb$database))"), "2"),
    ("subquery-reads-union", q("select count(*) from v where v.x = (select max(w.x) from v w where w.y < 10)"), "40"),
    ("correlated-on-union-row", q("select count(*) from v where v.x = (select h.x from thead h where h.id = v.y - v.y + 2)"), "40"),
    ("having-with-subquery", q(f"select count(*) from (select x, count(*) c from tdata_1 group by x having x = {SUB})"), "1"),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        run = isql(f"create database '{db}' default character set utf8;\n{SETUP}")
        if run.returncode or run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        for name, query, indexes in PLANS:
            plan = [l for l in isql(f"set planonly;\n{query};\n", db).stdout.splitlines() if l.startswith("PLAN")][-1]
            got = plan.count("TDATA_1_X") + plan.count("TDATA_2_X")
            ok = got == indexes and "NATURAL" not in plan
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {plan[:120]}" + ("" if ok else f" (want {indexes} index(es), no NATURAL)"))
        for name, query, want in CASES:
            out = isql(f"set list on;\n{query};\n", db)
            m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
            got = m.group(1) if m else (" ".join(out.stderr.split())[:100] or "(no row)")
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    total = len(PLANS) + len(CASES)
    print(f"{total - failed}/{total} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
