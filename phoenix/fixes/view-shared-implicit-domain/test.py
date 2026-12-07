"""Tests for an implicit domain a view on a view shares (#5140, #3440, #6384).

    uv run --project phoenix/bench python phoenix/fixes/view-shared-implicit-domain/test.py <engine root>

Uses the tree's own isql and gbak, embedded, a fresh database per case. When a view column changes from an
expression (an implicit RDB$n domain) to a plain column, the old domain is dropped only if no other view's
column still uses it, so CREATE OR ALTER no longer fails with "cannot delete DOMAIN RDB$n, there are 1
dependencies". Unused domains are still removed, also when the dependent view is altered later. ALTER TABLE
... ALTER COLUMN ... TYPE <domain> moves the fields of the views on the column, at any depth and with the
domain's schema, to the new domain before the old implicit one is removed (#6384), and what depends on the
column (procedures, functions, views over a procedure returning TYPE OF COLUMN of it) still follows it in the
same attachment. A check starting with SAME runs in the attachment that made the change. Exit code = failed
cases. The A1 cases run the procedures and the function before the change, so the attachment has them loaded.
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
GBAK = str(ROOT / "bin/gbak")

LEVELS = """
create domain xint as integer;
create view view_level1 (id) as select cast(null as xint) from rdb$database;
create view view_level2 (id) as select id from view_level1;
create table t (id xint);
commit;
insert into t values (7);
commit;
"""
ALTER1 = "create or alter view view_level1 (id) as select id from t;\ncommit;"
IMPLICIT = "select count(*) from rdb$fields where rdb$field_name starting with 'RDB$' and rdb$system_flag = 0"
ORPHANS = ("select count(*) r from rdb$fields f where f.rdb$field_name starting with 'RDB$' and f.rdb$system_flag = 0"
           " and not exists (select 1 from rdb$relation_fields x where x.rdb$field_source = f.rdb$field_name)"
           " and not exists (select 1 from rdb$procedure_parameters x where x.rdb$field_source = f.rdb$field_name)"
           " and not exists (select 1 from rdb$function_arguments x where x.rdb$field_source = f.rdb$field_name);")
V3440 = """
create table test_table (id integer);
create view test_view (t) as select id from test_table;
create view test2_view (t2) as select t from test_view;
commit;"""
V3440_CHANGE = """set autoddl off;
alter view test2_view (t2) as select cast(null as integer) from rdb$database;
alter view test_view (t) as select cast(null as integer) from rdb$database;
commit;
alter view test2_view (t2) as select t from test_view;
alter view test_view (t) as select id from test_table;
commit;"""
DEEP = """
create table t (id integer);
create view l1 (x) as select cast(null as integer) from rdb$database;
create view l2 (x) as select x from l1;
create view l3 (x) as select x from l2;
create view l4 (x) as select x from l3;
commit;
insert into t values (7);
commit;"""
PROC = """
set term ^;
create procedure p returns (o integer) as begin o = 5; suspend; end^
set term ;^
create view l1 (x) as select cast(null as integer) from rdb$database;
create view l2 (x) as select x from l1;
commit;"""
PROC_CHANGE = """alter view l1 (x) as select o from p;
commit;
set term ^;
alter procedure p returns (o bigint) as begin o = 6; suspend; end^
set term ;^
commit;"""
I6384 = """
create table some$table (some$field integer);
create view some$view1 (some$field) as select t.some$field from some$table t;
create view some$view2 (some$field) as select t.some$field from some$view1 t;
commit;
create domain d$some$domain as integer;
commit;"""
I6384_CHANGE = """alter table some$table alter column some$field type d$some$domain;
commit;
insert into some$table values (7);
commit;"""
CHAIN = """
create table t (f integer);
create view v1 (f) as select f from t;
create view v2 (f) as select f from v1;
create view v3 (f) as select a.f from v2 a join v1 b on a.f = b.f;
create domain dbig as bigint;
commit;"""
CHAIN_CHANGE = """alter table t alter column f type dbig;
commit;
insert into t values (9000000000);
commit;"""
A1 = """
create domain d as bigint;
create table t (f integer);
create view v1 (f) as select f from t;
create view v2 (f) as select f from v1;
commit;
set term ^;
create procedure p returns (o bigint) as begin for select f from t into :o do suspend; end^
create procedure pt returns (o type of column t.f) as begin for select f from t into :o do suspend; end^
create function fmax returns bigint as declare r bigint; begin select max(f) from t into :r; return r; end^
set term ;^
commit;"""
A1_CHANGE = """select count(*) from p;
select count(*) from pt;
select fmax() from rdb$database;
alter table t alter column f type d;
commit;
insert into t values (9000000000);
commit;"""
A2 = """
create domain d1 as integer;
create domain d2 as bigint;
create table t (f d1);
create view v1 (f) as select f from t;
create view v2 (f) as select f from v1;
commit;"""
PROCVIEW = """
create table t (f integer);
commit;
set term ^;
create procedure p returns (o type of column t.f) as begin o = 3000000000; suspend; end^
set term ;^
create view vp (o) as select o from p;
create view v1 (f) as select f from t;
commit;
set term ^;
create procedure pp (x type of column v1.f) returns (y type of column v1.f) as begin y = x; suspend; end^
set term ;^
create domain d as bigint;
commit;"""

CASES = [
    ("5140-as-reported", LEVELS, ALTER1, "select id r from view_level2;", "7"),
    ("level1-reads", LEVELS, ALTER1, "select id r from view_level1;", "7"),
    ("level1-on-xint", LEVELS, ALTER1, "select trim(rdb$field_source) r from rdb$relation_fields where rdb$relation_name = 'VIEW_LEVEL1';", "XINT"),
    ("union-variant", """
create view a as select d.rdb$relation_id val from rdb$database d union all select d.rdb$relation_id from rdb$database d;
create view b as select val from a;
commit;""", "alter view a as select d.rdb$relation_id val from rdb$database d;\ncommit;", "select count(*) r from b;", "1"),
    ("two-dependents", LEVELS + "create view view_level2b (id) as select id from view_level1;\ncommit;", ALTER1,
     "select (select count(*) from view_level2) + (select count(*) from view_level2b) r from rdb$database;", "2"),
    ("drop-dependent-removes-domain", LEVELS, ALTER1 + "\ndrop view view_level2;\ncommit;", f"select ({IMPLICIT}) r from rdb$database;", "0"),
    ("no-dependent-no-leftover", """
create table t (id int);
create view v (id) as select cast(null as integer) from rdb$database;
commit;""", "create or alter view v (id) as select id from t;\ncommit;", f"select ({IMPLICIT} and rdb$field_name not in (select rdb$field_source from rdb$relation_fields where rdb$relation_name = 'T')) r from rdb$database;", "0"),
    ("expression-to-expression", LEVELS, "create or alter view view_level1 (id) as select cast(5 as xint) from rdb$database;\ncommit;", "select id r from view_level2;", "5"),
    ("backup-restore", LEVELS, ALTER1, "GBAK select id r from view_level2;", "7"),
    ("3440-as-reported", V3440, V3440_CHANGE,
     "select trim(cast(rdb$view_source as varchar(100))) r from rdb$relations where rdb$relation_name = 'TEST_VIEW';",
     "select id from test_table"),
    ("four-levels", DEEP, "alter view l1 (x) as select id from t;\ncommit;", "select x r from l4;", "7"),
    ("four-levels-no-leftover", DEEP, "alter view l1 (x) as select id from t;\ncommit;", ORPHANS, "0"),
    ("view-over-procedure", PROC, PROC_CHANGE, "select x r from l2;", "6"),
    ("dependent-altered-to-field-no-leftover", LEVELS, ALTER1 + "\nalter view view_level2 (id) as select id from t;\ncommit;",
     ORPHANS, "0"),
    ("dependent-altered-to-expression-no-leftover", LEVELS,
     ALTER1 + "\nalter view view_level2 (id) as select cast(1 as bigint) from rdb$database;\ncommit;", ORPHANS, "0"),
    ("6384-as-reported", I6384, I6384_CHANGE, "select some$field r from some$view2;", "7"),
    ("6384-three-levels-new-type", CHAIN, CHAIN_CHANGE, "select f r from v3;", "9000000000"),
    ("6384-views-on-new-domain", CHAIN, CHAIN_CHANGE,
     "select count(*) r from rdb$relation_fields where rdb$relation_name in ('V1', 'V2', 'V3') and rdb$field_source = 'DBIG';", "3"),
    ("6384-no-leftover", CHAIN, CHAIN_CHANGE, ORPHANS, "0"),
    ("6384-domain-in-other-schema", """
create schema s2;
create domain s2.d as integer;
create table t (f integer);
create view v1 (f) as select f from t;
create view v2 (f) as select f from v1;
commit;""", "alter table t alter column f type s2.d;\ncommit;",
     "select trim(rdb$field_source_schema_name) || '.' || trim(rdb$field_source) r from rdb$relation_fields where rdb$relation_name = 'V2';",
     "S2.D"),
    ("6384-backup-restore", I6384, I6384_CHANGE, "GBAK select some$field r from some$view2;", "7"),
    ("a1-procedure-same-attachment", A1, A1_CHANGE, "SAME select o r from p;", "9000000000"),
    ("a1-procedure-type-of-column-same-attachment", A1, A1_CHANGE, "SAME select o r from pt;", "9000000000"),
    ("a1-function-same-attachment", A1, A1_CHANGE, "SAME select fmax() r from rdb$database;", "9000000000"),
    ("a2-view-on-view-new-type", A2, "alter table t alter column f type d2;\ncommit;\ninsert into t values (9000000000);\ncommit;",
     "select f r from v2;", "9000000000"),
    ("a1-view-over-procedure-reads-new-type", PROCVIEW, "alter table t alter column f type d;\ncommit;", "select o r from vp;",
     "3000000000"),
    ("a1-view-over-procedure-on-new-domain", PROCVIEW, "alter table t alter column f type d;\ncommit;",
     "select trim(rdb$field_source) r from rdb$relation_fields where rdb$relation_name = 'VP';", "D"),
    ("a1-parameters-type-of-view-column-on-new-domain", PROCVIEW, "alter table t alter column f type d;\ncommit;",
     "select count(*) r from rdb$procedure_parameters where rdb$procedure_name = 'PP' and rdb$field_source = 'D';", "2"),
    ("a1-view-over-procedure-no-leftover", PROCVIEW, "alter table t alter column f type d;\ncommit;\nset term ^;\n"
     "alter procedure p returns (o type of column t.f) as begin o = 3000000000; suspend; end^\nset term ;^\ncommit;", ORPHANS, "0"),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def value(out):
    m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
    return m.group(1) if m else (" ".join(out.stderr.split())[:100] or "(no row)")


def main():
    failed = 0
    for name, setup, change, check, want in CASES:
        with tempfile.TemporaryDirectory() as work:
            db = Path(work) / "t.fdb"
            run = isql(f"create database '{db}';\n{setup}")
            if run.returncode or run.stderr.strip():
                print(f"FAIL {name}: setup {' '.join(run.stderr.split())[:100]}")
                failed += 1
                continue
            if check.startswith("SAME "):
                run = isql(f"{change}\nset list on;\n{check[5:]}\n", db)
                got = " ".join(run.stderr.split())[:110] or value(run)
            elif err := " ".join(isql(change + "\n", db).stderr.split()):
                got = err[:110]
            elif check.startswith("GBAK "):
                fbk, db2 = Path(work) / "t.fbk", Path(work) / "t2.fdb"
                b = subprocess.run([GBAK, "-b", "-user", "SYSDBA", str(db), str(fbk)], capture_output=True, text=True, env=ENV)
                r = subprocess.run([GBAK, "-c", "-user", "SYSDBA", str(fbk), str(db2)], capture_output=True, text=True, env=ENV)
                got = (" ".join((b.stderr + r.stderr).split())[:110]) or value(isql(f"set list on;\n{check[5:]}\n", db2))
            else:
                got = value(isql(f"set list on;\n{check}\n", db))
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
