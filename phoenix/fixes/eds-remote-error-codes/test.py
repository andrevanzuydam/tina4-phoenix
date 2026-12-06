"""Tests the error codes EXECUTE STATEMENT ON EXTERNAL prints for a remote error (#8257).

    uv run --project phoenix/bench python phoenix/fixes/eds-remote-error-codes/test.py <engine root>

Starts and stops the tree's server itself (phoenix/qa/qa.sh, port from firebird.conf) - give it an engine no
QA run is using. SYSDBA / masterkey are the local QA credentials. IscProvider::getRemoteError printed
"<code> : <message>" for each status argument, taking p[1] as the code whatever the argument was: for an
OS error it printed a meaningless number ("4339269276 : No such file or directory"), and for a SQLSTATE
argument (#8257, an ODBC provider) the string's address. Now only gds arguments get a code, and the message
text is kept. Each case checks every "<number> :" prefix is a gds code. Exit code = failed cases.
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


def is_gds(n):
    return 335544320 <= n < 335544320 + (31 << 16) * 2  # facility bits over the gds base


def main():
    cases = []
    subprocess.run([str(QA), "start", str(ROOT)], capture_output=True)
    try:
        with tempfile.TemporaryDirectory() as work:
            os.chmod(work, 0o777)
            db = f"localhost/{PORT}:{Path(work) / 't.fdb'}"
            subprocess.run([ISQL, "-q"], input=f"create database '{db}' user 'SYSDBA' password 'masterkey';\ncommit;\n",
                           capture_output=True, text=True, env=ENV)
            for name, target, stmt, want in (
                    ("8257-os-error-on-attach", f"localhost/{PORT}:{Path(work) / 'nosuch.fdb'}", "select 1 from rdb$database", "No such file or directory"),
                    ("prepare-error", db, "select nonsense from nowhere", "Table unknown"),
                    ("fetch-error", db, "select 1/0 from rdb$database", "divide by zero")):
                script = (f"set term ^;\nexecute block as declare x int; begin execute statement '{stmt}' on external '{target}' "
                          f"as user 'SYSDBA' password 'masterkey' into x; end^\nset term ;^\n")
                r = subprocess.run([ISQL, "-q", "-user", "SYSDBA", "-password", "masterkey", db], input=script, capture_output=True, text=True, env=ENV)
                codes = [int(c) for c in re.findall(r"^(\d+) : ", r.stderr, re.M)]
                bad = [c for c in codes if not is_gds(c)]
                ok = not bad and want in r.stderr
                cases.append((name, ok, f"codes {codes}" + (f" BAD {bad}" if bad else "") + ("" if want in r.stderr else f" missing '{want}'")))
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
