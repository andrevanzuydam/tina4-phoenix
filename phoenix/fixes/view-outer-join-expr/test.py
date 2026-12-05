"""Tests for view columns under an outer join that finds no row (#5250).

    uv run --project phoenix/bench python phoenix/fixes/view-outer-join-expr/test.py <engine root>

Uses the tree's own isql, embedded, one database. Each case is a query whose result is one value, printed as
text with '<null>' for NULL, and compared with what it should be. A view on the inner side of an outer join
with no matching row must give NULL in every column, the same as a derived table does. Exit code = failed cases.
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
create table t1 (a int);
insert into t1 values (1);
create table t2 (b int primary key, s varchar(10), n int);
insert into t2 values (1, null, null);
insert into t2 values (2, 'x', 5);
create table t3 (c int, d varchar(10));
insert into t3 values (1, null);
commit;
create index t2_up on t2 computed by (upper(s));
create view v (f1, f2) as
  select rdb$security_class, coalesce(rdb$security_class, 'B') from rdb$database where 1=0;
create view v2 (b, s, co, cs, ii, isn, nf, cat, k) as
  select b, s, coalesce(s, 'B'), case when s is null then 'N' else 'Y' end, iif(s is null, 1, 2),
         s is null, nullif(n, 5), s || 'x', 'K'
  from t2;
create view v3 (b, co) as select b, co from v2;
create view v4 (b, both_) as select t2.b, coalesce(t2.s, t3.d, 'J') from t2 join t3 on t3.c = t2.b;
create view v5 (b, c, co) as select t2.b, t3.c, coalesce(t3.d, 'L') from t2 left join t3 on t3.c = t2.b;
create view v6 (b, cnt) as select b, count(*) from t2 group by b;
create view v7 (b, us) as select b, upper(s) from t2;
create view v8 (b, ab) as select t2.b, abs(t2.n) from t2 left join t3 on t3.c = t2.b;
commit;
"""

def r(expr):
    return f"coalesce(cast({expr} as varchar(40)), '<null>')"

# name, query (one row, one column R), expected text
CASES = [
    ("5250-as-reported", f"select {r('v.f2')} r from rdb$database left join v on 1=0", "<null>"),
    ("coalesce-no-match", f"select {r('v2.co')} r from t1 left join v2 on v2.b = 99", "<null>"),
    ("case-no-match", f"select {r('v2.cs')} r from t1 left join v2 on v2.b = 99", "<null>"),
    ("iif-no-match", f"select {r('v2.ii')} r from t1 left join v2 on v2.b = 99", "<null>"),
    ("is-null-no-match", f"select {r('v2.isn')} r from t1 left join v2 on v2.b = 99", "<null>"),
    ("nested-view-no-match", f"select {r('v3.co')} r from t1 left join v3 on v3.b = 99", "<null>"),
    ("join-view-no-match", f"select {r('v4.both_')} r from t1 left join v4 on v4.b = 99", "<null>"),
    ("outer-join-view-no-match", f"select {r('v5.co')} r from t1 left join v5 on v5.b = 99", "<null>"),
    ("right-join-no-match", f"select {r('v2.co')} r from v2 right join t1 on v2.b = 99", "<null>"),
    ("full-join-no-match", f"select {r('v2.co')} r from t1 full join v2 on v2.b = 99 where t1.a = 1", "<null>"),
    ("aggregate-view-no-match", f"select {r('v6.cnt')} r from t1 left join v6 on v6.b = 99", "<null>"),
    # controls: rows that do match keep their values
    ("coalesce-match-null", f"select {r('v2.co')} r from t1 left join v2 on v2.b = 1", "B"),
    ("coalesce-match-value", f"select {r('v2.co')} r from t1 left join v2 on v2.b = 2", "x"),
    ("case-match", f"select {r('v2.cs')} r from t1 left join v2 on v2.b = 1", "N"),
    ("is-null-match", f"select {r('v2.isn')} r from t1 left join v2 on v2.b = 1", "TRUE"),
    ("nullif-match", f"select {r('v2.nf')} r from t1 left join v2 on v2.b = 2", "<null>"),
    ("inner-side-of-view-join", f"select {r('v5.co')} r from v5 where v5.b = 2", "L"),
    ("nested-view-match", f"select {r('v3.co')} r from t1 left join v3 on v3.b = 1", "B"),
    ("aggregate-view-match", f"select {r('v6.cnt')} r from t1 left join v6 on v6.b = 1", "1"),
    ("plain-field-no-match", f"select {r('v2.s')} r from t1 left join v2 on v2.b = 99", "<null>"),
    ("constant-no-match", f"select {r('v2.k')} r from t1 left join v2 on v2.b = 99", "<null>"),
    ("concat-no-match", f"select {r('v2.cat')} r from t1 left join v2 on v2.b = 99", "<null>"),
    ("derived-table-no-match",
     f"select {r('d.co')} r from t1 left join (select b, coalesce(s, 'B') co from t2) d on d.b = 99", "<null>"),
    ("view-direct", f"select {r('co')} r from v2 where b = 1", "B"),
    ("view-count", "select cast(count(*) as varchar(10)) r from v2 where co = 'B'", "1"),
    ("abs-no-match", f"select {r('v8.ab')} r from t1 left join v8 on v8.b = 99", "<null>"),
    ("abs-match", f"select {r('v8.ab')} r from v8 where ab = 5", "5"),
]

# plans that must keep their index
PLANS = [
    ("pk-through-view", "select * from v2 where b = 2", '"T2" INDEX ("PUBLIC"."RDB$PRIMARY'),
    ("expression-index-through-view", "select * from v7 where us = 'X'", 'INDEX ("PUBLIC"."T2_UP")'),
    ("expression-index-under-left-join", "select * from t1 left join v7 on v7.us = 'X'", 'INDEX ("PUBLIC"."T2_UP")'),
    # CORE-3981 (firebird-qa gh_4314): a filter on a view's abs() column is still pushed under the view's join
    ("filter-pushed-into-view", "select * from v8 where ab = 5", "Select Expression -> Nested Loop Join (outer) -> Filter"),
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
            print("setup failed:", run.stdout, run.stderr)
            return 99
        for name, query, want in CASES:
            out = isql(f"set list on;\n{query};\n", db)
            m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
            got = m.group(1) if m else (out.stderr.strip().splitlines() or ["(no row)"])[-1]
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
        for name, query, want in PLANS:
            out = isql(f"set planonly;\nset explain {'on' if 'Select Expression' in want else 'off'};\n{query};\n", db)
            plan = " ".join(out.stdout.replace("-> ", " -> ").split())
            ok = want in plan
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {plan[:120]}" + ("" if ok else f" (want {want})"))
    print(f"{len(CASES) + len(PLANS) - failed}/{len(CASES) + len(PLANS)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
