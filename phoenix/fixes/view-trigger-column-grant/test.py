"""Tests UPDATE through a view with triggers by a user granted only some of its columns (#6491).

    uv run --project phoenix/bench python phoenix/fixes/view-trigger-column-grant/test.py <engine root>

Needs the tree's server running (phoenix/qa/qa.sh start); reads its port from firebird.conf. SYSDBA /
masterkey are the local QA credentials. User FOO may update X and Y. Through a plain view that worked;
through a view WITH CHECK OPTION (or any view with triggers) it failed with "no permission for UPDATE
access to COLUMN V.ID": the engine copies every column from OLD to NEW for such a view, and that copy
was checked as FOO's own update. Columns FOO really sets are still checked. Exit code = failed cases.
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
PORT = re.search(r"^RemoteServicePort\s*=\s*(\d+)", (ROOT / "firebird.conf").read_text(), re.M).group(1)

SETUP = """
create or alter user foo password 'bar';
commit;
create table test (id int, x int, y int);
create view v_plain as select * from test;
create view v_check as select * from test where x is null or x >= 0 with check option;
create view v_trig as select * from test;
set term ^;
create trigger v_trig_bu for v_trig before update as begin update test set x = new.x, y = new.y where id = old.id; end^
set term ;^
create view v_none as select * from test where 1 = 1 with check option;
create table test2 (id int, x int, y int);
create or alter user vown password 'vown';
commit;
grant select, update (x, y) on test2 to user vown with grant option;
grant create view to user vown;
insert into test2 (id) values (1);
commit;
grant select on v_plain to user foo;
grant select on v_check to user foo;
grant select on v_trig to user foo;
grant select on v_none to user foo;
grant update (x, y) on v_plain to user foo;
grant update (x, y) on v_check to user foo;
grant update (x, y) on v_trig to user foo;
grant all on test to view v_trig;
grant insert on v_check to user foo;
insert into test (id) values (1);
commit;
"""

CASES = [
    ("plain-view", "update v_plain set x = 1, y = 2 where id = 1", "1"),
    ("6491-check-option", "update v_check set x = 1, y = 2 where id = 1", "1"),
    ("view-with-trigger", "update v_trig set x = 1, y = 2 where id = 1", "1"),
    # still refused
    ("check-option-id-not-granted", "update v_check set id = 5 where id = 1", "no permission for UPDATE access to COLUMN"),
    ("check-option-no-update-grant", "update v_none set x = 1 where id = 1", "no permission for UPDATE access to TABLE"),
    ("check-option-still-checks", "update v_check set x = -1 where id = 1", "Operation violates CHECK constraint"),
    # the view's owner still needs the base table's columns: VOWN can't update TEST2.ID
    ("owner-base-columns-still-checked", "update v_owner set x = 1 where id = 1", "no permission for UPDATE access to COLUMN"),
    # INSERT goes through the same copy (INSERT grants have no column list)
    ("check-option-insert", "insert into v_check (x, y) values (1, 2)", "1"),
]


def isql(script, db=None, user="SYSDBA", password="masterkey"):
    args = [ISQL, "-q", "-user", user, "-password", password] + ([db] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        os.chmod(work, 0o777)
        db = f"localhost/{PORT}:{Path(work) / 't.fdb'}"
        run = isql(f"create database '{db}';\n{SETUP}")
        if run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        own = isql("create view v_owner as select * from test2 where 1 = 1 with check option;\n"
                   "grant select, update (x, y) on v_owner to user foo;\ncommit;\n", db, "VOWN", "vown")
        if own.stderr.strip():
            print("owner setup failed:", own.stderr)
            return 98
        for name, stmt, want in CASES:
            out = isql(f"set count on;\n{stmt};\nrollback;\n", db, "FOO", "bar")
            m = re.search(r"Records affected: (\d+)", out.stdout)
            err = " ".join(out.stderr.split())[:110]
            got = err if err else (m.group(1) if m else "(nothing)")
            ok = got.startswith(want) or want in got
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
        isql(f"drop user foo;\ndrop user vown;\ncommit;\n", db)
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
