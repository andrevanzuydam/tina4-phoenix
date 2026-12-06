"""Tests for `isql -x` with routines that write to a view made updatable by its triggers (#5078).

    uv run --project phoenix/bench python phoenix/fixes/isql-extract-bodies-after-triggers/test.py <engine root>

Uses the tree's own isql, embedded. Each case builds a schema, extracts it with `isql -x`, runs the script
on a new database (no errors allowed), extracts that one again (must match the first extract), and runs a
check query on it. Exit code = failed cases.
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

BASE = """
create generator g_common;
create table tscalars(id int not null primary key, x int, y int);
create table tblobs(id int references tscalars(id), u blob, v blob);
create view v_all_data(id, x, y, u, v) as select m.id, m.x, m.y, d.u, d.v from tscalars m left join tblobs d on (m.id = d.id);
commit;
set term ^;
create trigger v_all_data_bi for v_all_data active before insert position 0 as
  declare v_id int;
begin
  v_id = gen_id(g_common, 1);
  insert into tscalars(id, x, y) values (:v_id, new.x, new.y);
  insert into tblobs(id, u, v) values (:v_id, new.u, new.v);
end^
set term ;^
commit;
"""

CASES = [
    ("5078-procedure", BASE + """set term ^;
create procedure sp_data_handle(a_x int, a_y int, a_u blob, a_v blob) as
begin
  insert into v_all_data(x, y, u, v) values (:a_x, :a_y, :a_u, :a_v);
end^
set term ;^""", "execute procedure sp_data_handle(1, 2, 'u', 'v');\nselect x || '/' || y || '/' || cast(u as varchar(5)) r from v_all_data;", "1/2/u"),
    ("function", BASE + """set term ^;
create function f_add(a_x int) returns int as
begin
  insert into v_all_data(x, y) values (:a_x, :a_x);
  return a_x;
end^
set term ;^""", "select f_add(7) r from rdb$database;", "7"),
    ("package", BASE + """set term ^;
create package pk as begin procedure p(a_x int); end^
create package body pk as begin
  procedure p(a_x int) as begin insert into v_all_data(x, y) values (:a_x, 0); end
end^
set term ;^""", "execute procedure pk.p(5);\nselect count(*) || ':' || max(x) r from v_all_data;", "1:5"),
    ("trigger-calls-procedure", """
create table t (id int, d int);
set term ^;
create procedure sp_double(a int) returns (r int) as begin r = a * 2; suspend; end^
create trigger t_bi for t before insert as begin new.d = (select r from sp_double(new.id)); end^
set term ;^""", "insert into t (id) values (21);\nselect d r from t;", "42"),
    ("computed-and-check-use-function", """
set term ^;
create function f_sq(a int) returns int as begin return a * a; end^
set term ;^
create table c (a int, b computed by (f_sq(a)), constraint c_chk check (f_sq(a) < 100));""", "insert into c (a) values (3);\nselect b r from c;", "9"),
]


def isql(args, script=""):
    return subprocess.run([ISQL, "-q", "-user", "SYSDBA"] + args, input=script, capture_output=True, text=True, env=ENV)


def extract(db):
    out = isql(["-x", str(db)]).stdout
    # the database name differs; nothing else may
    return [l for l in out.splitlines() if "CREATE DATABASE" not in l]


def main():
    failed = 0
    for name, schema, check, want in CASES:
        with tempfile.TemporaryDirectory() as work:
            src, dst = Path(work) / "src.fdb", Path(work) / "dst.fdb"
            run = isql([], f"create database '{src}';\n{schema}\ncommit;\n")
            problems = []
            if run.returncode or run.stderr.strip():
                problems.append("setup: " + " ".join(run.stderr.split())[:100])
            else:
                first = extract(src)
                replay = isql([], f"create database '{dst}';\n" + "\n".join(first) + "\ncommit;\n")
                if replay.stderr.strip():
                    problems.append("replay: " + " ".join(replay.stderr.split())[:120])
                elif extract(dst) != first:
                    problems.append("second extract differs")
                else:
                    out = isql([str(dst)], f"set list on;\n{check}\n")
                    m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
                    got = m.group(1) if m else " ".join(out.stderr.split())[:100]
                    if got != want:
                        problems.append(f"check {got}, want {want}")
            failed += bool(problems)
            print(f"{'ok  ' if not problems else 'FAIL'} {name}" + (": " + "; ".join(problems) if problems else ""))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
