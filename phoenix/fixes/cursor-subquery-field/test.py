"""Tests for a cursor field computed by a subquery and read more than once (#5646).

    uv run --project phoenix/bench python phoenix/fixes/cursor-subquery-field/test.py <engine root>

Uses the tree's own isql, embedded, one database. Each reference to such a field generates the subquery
again; it must compile ("context already in use" before) and give the same value at every reference.
Plain cursor fields, derived tables and LATERAL behave as before. A recursive CTE inside such a
subquery is not covered and still gives the old error; the test checks that it does. Exit code = failed cases.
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
create table test (id smallint, v int);
create table t2 (x int);
commit;
insert into test values (1, 0);
insert into test values (2, 0);
insert into t2 values (10);
insert into t2 values (30);
set term ^;
create procedure sp_double (a int) returns (r int) as begin r = a * 2; suspend; end^
create procedure sp_5646 returns (result smallint) as
begin
  result = 0;
  for select t.id, (select t.id+1 from rdb$database) as id_1 from test t where t.id = 1 as cursor c do begin
    if (c.id_1 between 0 and 1) then result=1;
    if (c.id_1 between 2 and 3) then result=2;
  end
  suspend;
end^
set term ;^
commit;
"""


def block(field, use, where="", rows="test t"):
    """An EXECUTE BLOCK looping over a cursor with one computed field; `use` builds R from c.f."""
    return f"""set term ^;
execute block returns (r varchar(200)) as begin
  r = '';
  for select t.id, {field} as f from {rows} {where} order by t.id as cursor c do
    r = r || iif(r = '', '', ',') || ({use});
  suspend;
end^
set term ;^"""


CASES = [
    ("5646-procedure", "select result r from sp_5646;", "2"),
    ("twice-in-expression", block("(select t.id + 1 from rdb$database)", "c.f || ':' || (c.f * 10)"), "2:20,3:30"),
    ("three-times", block("(select t.id + 1 from rdb$database)", "c.f + c.f + c.f"), "6,9"),
    ("aggregate-subquery", block("(select max(x) + t.id from t2)", "c.f || '/' || c.f"), "31/31,32/32"),
    ("union-subquery", block("(select sum(u) from (select t.id u from rdb$database union all select 5 from rdb$database))", "(c.f - c.f) || '/' || c.f"), "0/6,0/7"),
    ("window-subquery", block("(select max(rn) from (select row_number() over (order by x) rn from t2))", "c.f * c.f"), "4,4"),
    ("nested-subquery", block("(select (select t.id * 100 from rdb$database) + 1 from rdb$database)", "c.f || '/' || c.f"), "101/101,201/201"),
    ("procedure-subquery", block("(select r from sp_double(t.id))", "c.f || '/' || c.f"), "2/2,4/4"),
    ("derived-table-subquery", block("(select d.v + t.id from (select 5 v from rdb$database) d)", "c.f || '/' || c.f"), "6/6,7/7"),
    ("two-subquery-fields", block("(select t.id + 2 from rdb$database) as g, (select t.id + 1 from rdb$database)", "c.f || '/' || c.g || '/' || c.f || '/' || c.g"), "2/3/2/3,3/4/3/4"),
    ("grouped-cursor-outer-ref", """set term ^;
execute block returns (r varchar(50)) as begin
  r = '';
  for select t.id, count(*) n, (select t.id * 10 + count(*) from rdb$database) as f from test t group by t.id order by t.id as cursor c do
    r = r || iif(r = '', '', ',') || c.f || '/' || c.f;
  suspend;
end^
set term ;^""", "11/11,21/21"),
    ("recursive-cte-subquery", block("(with recursive q (n) as (select 1 from rdb$database union all select n + 1 from q where n < t.id + 2) select max(n) from q)", "c.f || '/' || c.f"), "~context already in use"),  # not covered: same error as before
    ("union-max-subquery", block("(select max(u) from (select t.id u from rdb$database union all select 5 from rdb$database))", "c.f + c.f"), "10,10"),
    ("plain-field-twice", block("t.id * 3", "c.f || '/' || c.f || '/' || c.id"), "3/3/1,6/6/2"),
    ("in-condition", """set term ^;
execute block returns (r int) as begin
  r = 0;
  for select t.id, (select t.id + 1 from rdb$database) as f from test t as cursor c do
    if (c.f > 2 and c.f < 4) then r = r + c.f;
  suspend;
end^
set term ;^""", "3"),
    ("declared-cursor", """set term ^;
execute block returns (r varchar(50)) as
  declare c cursor for (select t.id, (select t.id + 1 from rdb$database) as f from test t order by t.id);
begin
  open c; fetch c; r = c.f || '/' || (c.f + c.f); close c;
  suspend;
end^
set term ;^""", "2/4"),
    ("dbkey-beside-subquery", """set term ^;
execute block returns (r varchar(50)) as
  declare k char(8);
  declare c cursor for (select t.rdb$db_key as k0, (select t.id + 1 from rdb$database) as f from test t order by t.id);
begin
  open c; fetch c into k, r; r = r || '/' || c.f || '/' || iif(k = c.k0, 'same', 'diff'); close c;
  suspend;
end^
set term ;^""", "2/2/same"),
    ("positioned-update", """set term ^;
execute block as begin
  for select t.id, (select t.id + 1 from rdb$database) as f from test t as cursor c do
    update test set v = c.f + c.f where current of c;
end^
set term ;^
select cast(list(v, ',') as varchar(100)) r from (select v from test order by id);
rollback;""", "4,6"),
    ("derived-table", "select cast(list(d.x || '/' || (d.x + 1), ',') as varchar(100)) r from (select (select t.id + 1 from rdb$database) x from test t order by t.id) d;", "2/3,3/4"),
    ("lateral", "select cast(list(d.x || '/' || d.x, ',') as varchar(100)) r from test t, lateral (select (select t.id + 1 from rdb$database) x from rdb$database) d where d.x > 0 and d.x < 9;", "2/2,3/3"),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        run = isql(f"create database '{db}';\n{SETUP}", None)
        if run.returncode or run.stderr.strip():
            print("setup failed:", run.stderr)
            # the #5646 procedure itself fails to compile on an unfixed engine; go on without it
            if "context already in use" not in run.stderr:
                return 99
        for name, script, want in CASES:
            out = isql(f"set list on;\n{script}\n", db)
            m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
            got = m.group(1) if m else (" ".join(out.stderr.split())[:100] or "(no row)")
            ok = (want[1:] in got) if want.startswith("~") else got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
