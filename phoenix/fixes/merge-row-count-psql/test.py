"""Tests ROW_COUNT after a MERGE in PSQL: it counts every row the MERGE touched (unreported).

    uv run --project phoenix/bench python phoenix/fixes/merge-row-count-psql/test.py <engine root>

Uses the tree's own isql, embedded, one database. A MERGE that updated 5 rows and inserted 2 left ROW_COUNT
at 1 inside a PSQL block, where the same MERGE run from isql reports 7: every INSERT cleared the counter
before counting itself, so only the last row was left. Exit code = failed cases.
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
create table s (id int, v int);
create view vt as select id, v from t;
create table log (id int);
set term ^;
create trigger t_ai for t after insert as begin insert into log values (new.id); end^
set term ;^
commit;
"""

RESET = """
delete from t; delete from s; delete from log;
insert into t select row_number() over (), 0 from rdb$types rows 5;
insert into s select row_number() over (), 1 from rdb$types rows 7;
commit;
"""

CASES = [
    ("update-and-insert", "merge into t using s on t.id = s.id when matched then update set v = 7 when not matched then insert values (s.id, s.v)", "7"),
    ("insert-only", "merge into t using s on t.id = s.id when not matched then insert values (s.id, s.v)", "2"),
    ("insert-only-into-view", "merge into vt using s on vt.id = s.id when not matched then insert values (s.id, s.v)", "2"),
    ("update-and-insert-into-view", "merge into vt using s on vt.id = s.id when matched then update set v = 7 when not matched then insert values (s.id, s.v)", "7"),
    ("delete-and-update", "merge into t using s on t.id = s.id when matched and s.id < 3 then delete when matched then update set v = 8", "5"),
    ("nothing-matches", "merge into t using (select * from s where id > 100) s on t.id = s.id when not matched then insert values (s.id, s.v)", "0"),
    # unchanged: a plain INSERT, and a MERGE run as a statement
    ("plain-insert", "insert into t values (99, 9)", "1"),
    ("insert-select", "insert into t select id + 10, v from s", "7"),
]


def isql(script, db=None):
    return subprocess.run([ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else []), input=script,
                          capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        isql(f"create database '{db}';\n{SETUP}")
        for name, stmt, want in CASES:
            block = f"set term ^;\nexecute block returns (r bigint) as begin {stmt}; r = row_count; suspend; end^\nset term ;^\n"
            out = isql(f"{RESET}set list on;\n{block}rollback;\n", db)
            m = re.search(r"^R\s+(\S+)", out.stdout, re.M)
            got = m.group(1) if m else " ".join(out.stderr.split())[:100]
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
        out = isql(f"{RESET}set count on;\nmerge into t using s on t.id = s.id when matched then update set v = 7 when not matched then insert values (s.id, s.v);\nrollback;\n", db)
        ok = "Records affected: 7" in out.stdout
        failed += not ok
        counts = re.findall(r"Records affected: \d+", out.stdout)
        print(f"{'ok  ' if ok else 'FAIL'} dsql-merge-count: {counts}")
    print(f"{len(CASES) + 1 - failed}/{len(CASES) + 1} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
