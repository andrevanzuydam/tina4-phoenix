"""Tests that `isql -x` replays routines whose parameters are TYPE OF COLUMN on a view (#6862).

    uv run --project phoenix/bench python phoenix/fixes/isql-type-of-view-column/test.py <engine root>

Uses the tree's own isql, embedded, UTF8. The script declares procedure and function headers before views,
and the header said `TYPE OF COLUMN V_TEST.X` for a view not created yet: "column X does not exist in
table/view V_TEST", and the replay failed. A header now gives such a parameter the column's own type (or
domain); the body keeps TYPE OF COLUMN. Each case extracts, replays into a new database, and compares
the parameters' TYPE OF COLUMN links and the routines' results. Exit code = failed cases.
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
create domain d_name as varchar(20) character set utf8 collate unicode_ci;
create table t (id int, nm d_name);
create view v_test as select 1 as x, cast('abc' as varchar(10)) as s, nm from t;
set term ^;
create procedure sp_x (a_x type of column v_test.x) returns (r type of column v_test.x) as begin r = a_x * 2; suspend; end^
create procedure sp_s (a_s type of column v_test.s, a_nm type of column v_test.nm) returns (r varchar(40)) as begin r = a_s || '/' || a_nm; suspend; end^
create function f_x (a_x type of column v_test.x) returns type of column v_test.x as begin return a_x + 1; end^
create procedure sp_table (a type of column t.id) returns (r int) as begin r = a; suspend; end^
set term ;^
commit;
"""

CHECK = """
set list on;
select (select r from sp_x(21)) rx, (select r from sp_s('ab', 'CD')) rs, f_x(41) fx, (select r from sp_table(7)) rt from rdb$database;
select cast(list(trim(rdb$parameter_name) || '=' || trim(coalesce(rdb$relation_name, '-')) || '.' || trim(coalesce(rdb$field_name, '-')), ' ') as varchar(2000)) params
  from (select * from rdb$procedure_parameters where coalesce(rdb$system_flag, 0) = 0 order by rdb$procedure_name, rdb$parameter_type, rdb$parameter_number);
select cast(list(trim(coalesce(rdb$argument_name, 'RET')) || '=' || trim(coalesce(rdb$relation_name, '-')) || '.' || trim(coalesce(rdb$field_name, '-')), ' ') as varchar(2000)) args
  from (select * from rdb$function_arguments where rdb$function_name = 'F_X' order by rdb$argument_position);
"""


def isql(args, script=""):
    return subprocess.run([ISQL, "-q", "-user", "SYSDBA", "-ch", "utf8"] + args, input=script, capture_output=True, text=True, env=ENV)


def state(db):
    out = isql([str(db)], CHECK)
    return dict(re.findall(r"^(\w+)\s+(.*?)\s*$", out.stdout, re.M)), out.stderr


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        src, copy = Path(work) / "src.fdb", Path(work) / "copy.fdb"
        run = isql([], f"create database '{src}' default character set utf8;\n{SETUP}")
        if run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        script = isql(["-x", str(src)]).stdout
        replay = isql([], f"create database '{copy}' default character set utf8;\n{script}\ncommit;\n")
        want, _ = state(src)
        got, err = state(copy)
        cases = [("6862-script-replays", not replay.stderr.strip(), " ".join(replay.stderr.split())[:110] or "no errors")]
        for key in ("RX", "RS", "FX", "RT"):
            cases.append((f"result-{key.lower()}", got.get(key) == want.get(key), f"{want.get(key)} -> {got.get(key)}"))
        cases.append(("type-of-column-kept", got.get("PARAMS") == want.get("PARAMS") and got.get("ARGS") == want.get("ARGS"),
                      f"{got.get('PARAMS')} | {got.get('ARGS')}"))
        headers = [l for l in script.splitlines() if l.startswith("CREATE OR ALTER PROCEDURE") or l.startswith("CREATE OR ALTER FUNCTION")]
        for name, ok, detail in cases:
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
        print("   headers:", headers)
    print(f"{len(cases) - failed}/{len(cases)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
