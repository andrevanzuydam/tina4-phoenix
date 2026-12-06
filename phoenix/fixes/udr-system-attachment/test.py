"""Tests a UDR in an expression index when the server's garbage collector evaluates it (#6843).

    uv run --project phoenix/bench python phoenix/fixes/udr-system-attachment/test.py <engine root>

Starts and stops the tree's server itself (phoenix/qa/qa.sh, port from firebird.conf). SYSDBA / masterkey
are the local QA credentials. Index T_MULT is on mult(a, 2) from the example UDR library. After an UPDATE
and a DELETE of every row, the garbage collector thread - a system attachment, no provider - removes the old
index keys and calls the UDR: ExternalContextImpl registered that attachment with a null provider and the
server crashed (SIGSEGV in YAttachment). The routine now runs without an external attachment there.
Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
QA = Path(__file__).resolve().parents[2] / "qa" / "qa.sh"
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")
PORT = re.search(r"^RemoteServicePort\s*=\s*(\d+)", (ROOT / "firebird.conf").read_text(), re.M).group(1)

SETUP = """
create function mult (a decfloat(34) not null, b decfloat(34) not null) returns decfloat(34) not null
  external name 'udrcpp_example!mult' engine udr;
create table t (a int, b int);
create index t_mult on t computed by (mult(a, 2));
commit;
insert into t select row_number() over (), 1 from rdb$types a, rdb$types b rows 20000;
commit;
"""


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA", "-password", "masterkey"] + ([db] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV, timeout=300)


def server_pid():
    out = subprocess.run(["lsof", "-nP", "-t", f"-iTCP:{PORT}", "-sTCP:LISTEN"], capture_output=True, text=True).stdout.split()
    return out[0] if out else None


def alive(pid):
    return pid is not None and subprocess.run(["kill", "-0", pid]).returncode == 0


def main():
    failed = 0
    subprocess.run([str(QA), "start", str(ROOT)], capture_output=True)
    try:
        with tempfile.TemporaryDirectory() as work:
            os.chmod(work, 0o777)
            db = f"localhost/{PORT}:{Path(work) / 't.fdb'}"
            run = isql(f"create database '{db}';\n{SETUP}")
            pid = server_pid()
            cases = []
            q = isql("set list on;\nselect count(*) r from t where mult(a, 2) = 20;\nselect mult(3, 4) m from rdb$database;\n", db)
            cases.append(("udr-index-lookup", re.search(r"^R\s+1\s*$", q.stdout, re.M) is not None, q.stdout.split()))
            cases.append(("udr-in-select", re.search(r"^M\s+12\s*$", q.stdout, re.M) is not None, q.stdout.split()[-2:]))
            isql("update t set a = a + 1;\ncommit;\ndelete from t;\ncommit;\n", db)
            for _ in range(3):
                isql("select count(*) from t;\n", db)
                time.sleep(2)
            ok = alive(pid)
            cases.append(("6843-garbage-collector", ok, "server alive" if ok else "SERVER GONE"))
            after = isql("set list on;\nselect count(*) r from t;\n", db) if ok else None
            cases.append(("database-usable-after", bool(after) and re.search(r"^R\s+0\s*$", after.stdout, re.M) is not None,
                          after.stdout.split() if after else "no server"))
            if run.stderr.strip():
                cases.insert(0, ("setup", False, " ".join(run.stderr.split())[:100]))
            for name, ok, detail in cases:
                failed += not ok
                print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
    finally:
        subprocess.run([str(QA), "stop", str(ROOT)], capture_output=True)
    print(f"{len(cases) - failed}/{len(cases)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
