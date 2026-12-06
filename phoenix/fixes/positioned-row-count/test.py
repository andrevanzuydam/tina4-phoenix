"""Tests for ROW_COUNT after positioned UPDATE/DELETE (WHERE CURRENT OF) in PSQL (#6065).

    uv run --project phoenix/bench python phoenix/fixes/positioned-row-count/test.py <engine root>

Uses the tree's own isql, embedded, a fresh database per case. Three positioned UPDATEs of the same row
gave ROW_COUNT 1, 2, 3: nothing reset the counter between them (a searched statement's FOR does). Each
positioned UPDATE or DELETE now counts its own row; other statements count as before. Exit code = failed cases.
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
create table t (id int, v int);
commit;
insert into t select row_number() over (), 0 from rdb$types rows 5;
commit;
"""


def block(body):
    return f"set term ^;\nexecute block returns (r varchar(100)) as declare x int; begin r = ''; {body} suspend; end^\nset term ;^"


CASES = [
    ("6065-three-updates", block("for select id from t where id = 1 as cursor c do begin "
                                 "update t set v = 1 where current of c; r = r || row_count; "
                                 "update t set v = 2 where current of c; r = r || row_count; "
                                 "update t set v = 3 where current of c; r = r || row_count; end"), "111"),
    ("update-then-delete", block("for select id from t where id = 2 as cursor c do begin "
                                 "update t set v = 1 where current of c; r = r || row_count; "
                                 "delete from t where current of c; r = r || row_count; end"), "11"),
    ("each-row-of-loop", block("for select id from t where id < 4 as cursor c do begin "
                               "update t set v = 9 where current of c; r = r || row_count; end"), "111"),
    ("after-searched-update", block("update t set v = 5; r = r || row_count || ','; "
                                    "for select id from t where id = 1 as cursor c do begin "
                                    "update t set v = 6 where current of c; r = r || row_count; end"), "5,1"),
    # as before
    ("searched-update", block("update t set v = 7; r = row_count;"), "5"),
    ("searched-delete", block("delete from t where id > 3; r = row_count;"), "2"),
    ("insert", block("insert into t values (9, 9); r = row_count;"), "1"),
    ("select-into", block("select first 1 v from t into x; r = row_count;"), "1"),
]


def main():
    failed = 0
    for name, script, want in CASES:
        with tempfile.TemporaryDirectory() as work:
            db = Path(work) / "t.fdb"
            run = subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=f"create database '{db}';\n{SETUP}\nset list on;\n{script}\n",
                                 capture_output=True, text=True, env=ENV)
            m = re.search(r"^R\s+(.*?)\s*$", run.stdout, re.M)
            got = m.group(1) if m else " ".join(run.stderr.split())[:100]
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
