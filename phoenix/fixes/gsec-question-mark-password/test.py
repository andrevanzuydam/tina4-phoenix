"""Tests gsec with a password that starts with '?' (#8313).

    uv run --project phoenix/bench python phoenix/fixes/gsec-question-mark-password/test.py <engine root>

Starts and stops the tree's server itself (phoenix/qa/qa.sh, port from firebird.conf) - give it an engine no
QA run is using. SYSDBA / masterkey are the local QA credentials; the test user is created and dropped.
gsec took any argument starting with '?' as a request for help, so `-modify U -pw ??` printed the usage and
left the password alone. A '?' word means help now only where no switch waits for its value.
Exit code = failed cases.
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
BIN = ROOT / "bin"
PORT = re.search(r"^RemoteServicePort\s*=\s*(\d+)", (ROOT / "firebird.conf").read_text(), re.M).group(1)
GSEC = [str(BIN / "gsec"), "-user", "SYSDBA", "-password", "masterkey", "-database", f"localhost/{PORT}:security.db"]


def run(args, stdin=None):
    return subprocess.run(args, input=stdin, capture_output=True, text=True, env=ENV)


def can_login(db, password):
    r = run([str(BIN / "isql"), "-q", "-user", "U8313", "-password", password, db], "select 1 from rdb$database;\n")
    return "SQLSTATE" not in r.stderr


def main():
    cases = []
    subprocess.run([str(QA), "start", str(ROOT)], capture_output=True)
    try:
        with tempfile.TemporaryDirectory() as work:
            os.chmod(work, 0o777)
            db = f"localhost/{PORT}:{Path(work) / 't.fdb'}"
            run([str(BIN / "isql"), "-q", "-user", "SYSDBA", "-password", "masterkey"], f"create database '{db}';\ncommit;\n")
            run([str(BIN / "isql"), "-q", "-user", "SYSDBA", "-password", "masterkey", db], "create or alter user u8313 password 'start1';\ncommit;\n")
            for name, pw in (("8313-pw-??", "??"), ("pw-?abc", "?abc"), ("pw-plain", "plain12")):
                r = run(GSEC + ["-modify", "u8313", "-pw", pw])
                usage = "usage" in (r.stdout + r.stderr).lower()
                cases.append((name, can_login(db, pw) and not usage, f"usage shown: {usage}, login with new password: {can_login(db, pw)}"))
            r = run(GSEC + ["?"])
            cases.append(("bare-?-still-help", "usage" in (r.stdout + r.stderr).lower(), " ".join((r.stdout + r.stderr).split())[:60]))
            r = run(GSEC + ["-?"])
            cases.append(("dash-?-still-help", "usage" in (r.stdout + r.stderr).lower(), " ".join((r.stdout + r.stderr).split())[:60]))
            run([str(BIN / "isql"), "-q", "-user", "SYSDBA", "-password", "masterkey", db], "drop user u8313;\ncommit;\n")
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
