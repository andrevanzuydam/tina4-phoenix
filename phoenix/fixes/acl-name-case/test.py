"""Tests column UPDATE grants to objects whose names differ only in case (#8212).

    uv run --project phoenix/bench python phoenix/fixes/acl-name-case/test.py <engine root>

Starts and stops the tree's server itself (phoenix/qa/qa.sh, port from firebird.conf) - give it an engine no
QA run is using. SYSDBA / masterkey are the local QA credentials. Procedures P1 and "p1" each get UPDATE on
one column of T1. When T1's ACL is built, entries for the same grantee are merged with a name comparison
that ignored case, so P1's entry was absorbed into "p1"'s and P1 was refused at run time (the access check
compares names exactly). The same applied to users JOE and "joe". Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
QA = Path(__file__).resolve().parents[2] / "qa" / "qa.sh"
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")
PORT = re.search(r"^RemoteServicePort\s*=\s*(\d+)", (ROOT / "firebird.conf").read_text(), re.M).group(1)

SETUP = """
create or alter user u8212 password 'u';
create or alter user joe password 'j1';
create or alter user "joe" password 'j2';
commit;
create table t1 (n1 integer, n2 integer);
insert into t1 values (1, 1);
set term ^;
create procedure p1 as begin update t1 set n1 = 0; end^
create procedure "p1" as begin update t1 set n2 = 0; end^
set term ;^
grant update (n1) on t1 to procedure p1;
grant update (n2) on t1 to procedure "p1";
grant execute on procedure p1 to public;
grant execute on procedure "p1" to public;
grant select, update (n1) on t1 to user joe;
grant select, update (n2) on t1 to user "joe";
commit;
"""


def isql(script, db, user="SYSDBA", password="masterkey"):
    return subprocess.run([ISQL, "-q", "-user", user, "-password", password] + ([db] if db else []), input=script,
                          capture_output=True, text=True, env=ENV)


def main():
    cases = []
    subprocess.run([str(QA), "start", str(ROOT)], capture_output=True)
    try:
        with tempfile.TemporaryDirectory() as work:
            os.chmod(work, 0o777)
            db = f"localhost/{PORT}:{Path(work) / 't.fdb'}"
            run = isql(f"create database '{db}';\n{SETUP}", None)
            if run.stderr.strip():
                print("setup failed:", run.stderr)
                return 99
            for name, user, pw, stmt, want_ok in (
                    ("8212-procedure-P1", "U8212", "u", "execute procedure p1", True),
                    ("procedure-quoted-p1", "U8212", "u", 'execute procedure "p1"', True),
                    ("user-JOE-n1", "JOE", "j1", "update t1 set n1 = 5", True),
                    ("user-quoted-joe-n2", '"joe"', "j2", "update t1 set n2 = 5", True),
                    # still refused: the other's column
                    ("user-JOE-n2-refused", "JOE", "j1", "update t1 set n2 = 5", False),
                    ("user-quoted-joe-n1-refused", '"joe"', "j2", "update t1 set n1 = 5", False)):
                r = isql(f"{stmt};\nrollback;\n", db, user, pw)
                ok = ("no permission" not in r.stderr) == want_ok
                cases.append((name, ok, " ".join(r.stderr.split())[:80] or "ok"))
            isql('drop user u8212;\ndrop user joe;\ndrop user "joe";\ncommit;\n', db)
    finally:
        subprocess.run([str(QA), "stop", str(ROOT)], capture_output=True)
    failed = 0
    for name, ok, detail in cases:
        failed += not ok
        print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
    print(f"{len(cases) - failed}/{len(cases)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
