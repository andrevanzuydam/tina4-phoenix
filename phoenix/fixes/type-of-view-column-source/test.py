"""Tests TYPE OF COLUMN on a view's column after the column's source changes (#6499).

    uv run --project phoenix/bench python phoenix/fixes/type-of-view-column-source/test.py <engine root>

Uses the tree's own isql, embedded. A parameter declared TYPE OF COLUMN V.C copies V.C's RDB$FIELD_SOURCE.
When V.C's source changed - the procedure under the view got a domain, or the table under the view had its
column moved to a domain, or the view was altered (#6500) - the view's column followed but the parameter
kept the old implicit domain (RDB$n), which the change (or the next ALTER of the procedure) deleted. The procedure then crashed the engine from a new connection. Each case
checks every TYPE OF COLUMN source exists and the procedure or function runs in a new connection.
Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

MISSING = """
select count(*) from (
  select p.rdb$field_source s from rdb$procedure_parameters p where p.rdb$relation_name is not null
  union all
  select a.rdb$field_source from rdb$function_arguments a where a.rdb$relation_name is not null
) x where not exists (select * from rdb$fields f where f.rdb$field_name = x.s);
"""

CASES = [
    ("6499-procedure-under-view", """
create domain ttext1024 as varchar(1024) character set win1251 collate win1251;
set term ^;
create procedure aa_int returns (with_domain ttext1024, without_domain varchar(1024)) as
begin with_domain = 'with domain'; without_domain = 'without domain'; suspend; end^
create view aa_view (with_domain, without_domain) as
select d.with_domain, d.without_domain from rdb$database r left join aa_int d on 1 = 1^
create procedure aa_ext returns (with_domain type of column aa_view.with_domain,
  without_domain type of column aa_view.without_domain) as
begin for select with_domain, without_domain from aa_view into with_domain, without_domain do suspend; end^
commit^
alter procedure aa_int returns (with_domain ttext1024, without_domain ttext1024) as
begin with_domain = 'with domain'; without_domain = 'without domain'; suspend; end^
set term ;^
commit;
""", "select without_domain from aa_ext", "without domain"),
    ("table-under-view", """
create domain dtext as varchar(20);
create table t (c varchar(10));
create view v as select c from t;
set term ^;
create procedure p returns (x type of column v.c) as begin for select c from v into x do suspend; end^
set term ;^
insert into t values ('row');
commit;
alter table t alter c type dtext;
commit;
""", "select x from p", "row"),
    ("function-argument-on-view", """
create domain dtext as varchar(20);
create table t (c varchar(10));
create view v as select c from t;
set term ^;
create function f (a type of column v.c) returns varchar(30) as begin return 'got ' || a; end^
set term ;^
commit;
alter table t alter c type dtext;
commit;
""", "select f('x') from rdb$database", "got x"),
    ("6500-view-altered-then-procedure", """
set term ^;
create procedure gl_user returns (id integer, unev varchar(30)) as begin suspend; end^
create view v (id, unev) as select id, unev from gl_user^
create procedure q returns (x type of column v.id, y type of column v.unev) as begin x = 7; suspend; end^
commit^
create or alter view v (id, unev) as select 1, cast('a' as varchar(30)) from rdb$database^
commit^
create or alter procedure gl_user returns (id integer, unev varchar(30)) as begin id = 1; suspend; end^
commit^
set term ;^
""", "select x from q", "7"),
    # unchanged: TYPE OF COLUMN on the table itself
    ("table-column-itself", """
create domain dtext as varchar(20);
create table t (c varchar(10));
set term ^;
create procedure p returns (x type of column t.c) as begin x = 'direct'; suspend; end^
set term ;^
commit;
alter table t alter c type dtext;
commit;
""", "select x from p", "direct"),
]


def isql(script, db=None):
    return subprocess.run([ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else []), input=script,
                          capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        for i, (name, setup, query, want) in enumerate(CASES):
            db = Path(work) / f"t{i}.fdb"
            run = isql(f"create database '{db}';\n{setup}")
            if run.stderr.strip():
                print(f"FAIL {name}: setup {' '.join(run.stderr.split())[:100]}")
                failed += 1
                continue
            missing = isql(f"set list on;\n{MISSING}", db).stdout.split()[-1]
            out = isql(f"set heading off;\n{query};\n", db)
            got = out.stdout.strip() or " ".join(out.stderr.split())[:80] or f"(no output, exit {out.returncode})"
            ok = missing == "0" and got == want and out.returncode == 0
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: missing sources {missing}, {got}" + ("" if ok else f" (want 0, {want})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
