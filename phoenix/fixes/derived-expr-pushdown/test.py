"""Tests for filters on a derived table's expression columns being pushed into it (#5169, follow-up to #4314).

    uv run --project phoenix/bench python phoenix/fixes/derived-expr-pushdown/test.py <engine root>

Uses the tree's own isql, embedded, one database. Plans: a filter on a derived table's abs() or arithmetic column
must be checked under the derived table's own LEFT JOIN, as it is for the same view, not above it. Results: every
kind of derived column must still be NULL under an outer join that finds no row, and keep its value when one
does. Exit code = failed cases.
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
insert into t2 values (2, 'x', -5);
create table t3 (c int, d varchar(10));
insert into t3 values (1, null);
create table rr (rel_name varchar(63), id int, fid int);
create table rf (rel_name varchar(63), fid int, fnm varchar(63));
commit;
insert into rr select a.rdb$relation_name, a.rdb$relation_id, a.rdb$field_id from rdb$relations a;
insert into rf select f.rdb$relation_name, f.rdb$field_id, f.rdb$field_name from rdb$relation_fields f;
commit;
alter table rr add constraint rr_rel_name_unq unique (rel_name);
create index rr_id on rr (id);
alter table rf add constraint rf_fnm_rel_name_unq unique (fnm, rel_name);
create index rf_rel_name on rf (rel_name);
create index t2_up on t2 computed by (upper(s));
commit;
create view v (rel_name, id) as
  select r.rel_name, abs(r.id) from rr r left join rf on r.rel_name = rf.rel_name and r.fid = rf.fid where r.id < 128;
commit;
"""

def r(expr):
    return f"coalesce(cast({expr} as varchar(40)), '<null>')"

D = "(select b, s, n, abs(n) ab, n * 2 n2, s || 'x' cat, coalesce(s, 'B') co, " \
    "case when s is null then 'N' else 'Y' end cs, s is null isn, 'K' k from t2)"

# name, query (one row, column R), expected
CASES = [
    ("abs-no-match", f"select {r('d.ab')} r from t1 left join {D} d on d.b = 99", "<null>"),
    ("arith-no-match", f"select {r('d.n2')} r from t1 left join {D} d on d.b = 99", "<null>"),
    ("concat-no-match", f"select {r('d.cat')} r from t1 left join {D} d on d.b = 99", "<null>"),
    ("coalesce-no-match", f"select {r('d.co')} r from t1 left join {D} d on d.b = 99", "<null>"),
    ("case-no-match", f"select {r('d.cs')} r from t1 left join {D} d on d.b = 99", "<null>"),
    ("is-null-no-match", f"select {r('d.isn')} r from t1 left join {D} d on d.b = 99", "<null>"),
    ("constant-no-match", f"select {r('d.k')} r from t1 left join {D} d on d.b = 99", "<null>"),
    ("field-no-match", f"select {r('d.s')} r from t1 left join {D} d on d.b = 99", "<null>"),
    ("lateral-outer-only", f"select {r('d.z')} r from t1 left join lateral (select t1.a + 0 z from t2 where 1 = 0) d on true", "<null>"),
    ("lateral-mixed", f"select {r('d.z')} r from t1 left join lateral (select t1.a + t2.n z from t2 where t2.b = 99) d on true", "<null>"),
    ("lateral-outer-only-match", f"select {r('d.z')} r from t1 left join lateral (select t1.a + 0 z from t2 where t2.b = 2) d on true", "1"),
    ("nested-no-match", f"select {r('d.z')} r from t1 left join (select abs(x.n) + 1 z, x.b from (select b, n from t2) x) d on d.b = 99", "<null>"),
    ("union-no-match", f"select {r('d.z')} r from t1 left join (select b, abs(n) z from t2 union all select b, abs(n) from t2) d on d.b = 99", "<null>"),
    ("aggregate-no-match", f"select {r('d.z')} r from t1 left join (select b, count(*) + 0 z from t2 group by b) d on d.b = 99", "<null>"),
    ("window-no-match", f"select {r('d.z')} r from t1 left join (select b, row_number() over (order by b) + 0 z from t2) d on d.b = 99", "<null>"),
    ("inner-outer-join-side", f"select {r('d.z')} r from (select t2.b, t3.d || 'x' z from t2 left join t3 on t3.c = t2.b) d where d.b = 2", "<null>"),
    ("right-join-no-match", f"select {r('d.ab')} r from {D} d right join t1 on d.b = 99", "<null>"),
    ("full-join-no-match", f"select {r('d.ab')} r from t1 full join {D} d on d.b = 99 where t1.a = 1", "<null>"),
    # matches keep their values
    ("abs-match", f"select {r('d.ab')} r from t1 left join {D} d on d.b = 2", "5"),
    ("arith-match", f"select {r('d.n2')} r from t1 left join {D} d on d.b = 2", "-10"),
    ("coalesce-match", f"select {r('d.co')} r from t1 left join {D} d on d.b = 1", "B"),
    ("constant-match", f"select {r('d.k')} r from t1 left join {D} d on d.b = 1", "K"),
    ("window-match", f"select {r('d.z')} r from t1 left join (select b, row_number() over (order by b) + 0 z from t2) d on d.b = 2", "2"),
    ("cursor-expression-after-delete", """set term ^;
execute block returns (r varchar(40)) as begin
  for select b, n * 2 n2 from t2 where b = 2 as cursor c do begin
    delete from t2 where current of c;
    r = coalesce(cast(c.n2 as varchar(40)), '<null>');
    suspend;
  end
end^
set term ;^
rollback;""", "<null>"),
    ("filter-result", "select cast(count(*) as varchar(10)) r from (select r.rel_name, abs(r.id) id from rr r left join rf on r.rel_name = rf.rel_name and r.fid = rf.fid where r.id < 128) d where d.id = 0", "1"),
]

PLANS = [
    ("gh_4314-derived-table",
     "select d.rel_name, d.id from (select r.rel_name, abs(r.id) as id from rr r left join rf on r.rel_name = rf.rel_name and r.fid = rf.fid where r.id < 128) d where d.id = 0",
     "Select Expression -> Nested Loop Join (outer) -> Filter"),
    ("5169-as-reported",
     "select * from (select r.rdb$relation_name, abs(r.rdb$relation_id) as id from rdb$relations r left join rdb$relation_fields rf on r.rdb$relation_name = rf.rdb$relation_name where rdb$relation_id < 128) where id = 0",
     "Select Expression -> Nested Loop Join (outer) -> Filter"),
    ("gh_4314-view", "select v.rel_name, v.id from v where id = 0", "Select Expression -> Nested Loop Join (outer) -> Filter"),
    ("arith-derived-table",
     "select * from (select t2.b, t2.n * 2 n2 from t2 left join t3 on t3.c = t2.b) d where d.n2 = 4",
     "Select Expression -> Nested Loop Join (outer) -> Filter"),
    ("expression-index-through-derived-table",
     "select * from (select b, upper(s) us from t2) d where d.us = 'X'", 'INDEX ("PUBLIC"."T2_UP")'),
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
        for name, query, want in CASES:
            sql = query if query.rstrip().endswith((";^", "rollback;")) else f"{query};"
            out = isql(f"set list on;\n{sql}\n", db)
            m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
            got = m.group(1) if m else (" ".join(out.stderr.split())[:100] or "(no row)")
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
        for name, query, want in PLANS:
            explain = "on" if "Select Expression" in want else "off"
            out = isql(f"set planonly;\nset explain {explain};\n{query};\n", db)
            plan = " ".join(out.stdout.replace("-> ", " -> ").split())
            ok = want in plan
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {plan[:110]}" + ("" if ok else f" (want {want})"))
    total = len(CASES) + len(PLANS)
    print(f"{total - failed}/{total} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
