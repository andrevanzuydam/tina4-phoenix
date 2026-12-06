"""Tests that `gbak -se ... -y <log>` writes its errors into the log (#7803).

    uv run --project phoenix/bench python phoenix/fixes/gbak-service-log-errors/test.py <engine root>

Starts and stops the tree's server itself (phoenix/qa/qa.sh, port from firebird.conf) - give it an engine no
QA run is using. SYSDBA / masterkey are the local QA credentials. Through the service manager the server-side
gbak writes the -y file; its errors only went into the service status, which the client prints on the
console, so the log ended without them (empty for an early failure). Without -se they were logged.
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
SVC = f"localhost/{PORT}:service_mgr"
AUTH = ["-user", "SYSDBA", "-pas", "masterkey"]


def run(*args, stdin=None):
    return subprocess.run([str(a) for a in args], input=stdin, capture_output=True, text=True, env=ENV)


def main():
    cases = []
    subprocess.run([str(QA), "start", str(ROOT)], capture_output=True)
    try:
        with tempfile.TemporaryDirectory() as work:
            os.chmod(work, 0o777)
            w = Path(work)
            run(BIN / "isql", "-q", "-user", "SYSDBA", "-password", "masterkey",
                stdin=f"create database 'localhost/{PORT}:{w / 'ok.fdb'}';\ncreate table t (i int);\ncommit;\n")
            log = w / "missing.log"
            r = run(BIN / "gbak", "-b", "-se", SVC, w / "nosuch.fdb", w / "x.fbk", *AUTH, "-y", log)
            text = log.read_text() if log.exists() else ""
            cases.append(("7803-backup-error-in-log", "Error while trying to open file" in text and "Exiting before completion" in text, text.strip()[:110] or "(empty log)"))
            cases.append(("error-still-on-console", "Error while trying to open file" in r.stdout + r.stderr, " ".join((r.stdout + r.stderr).split())[:80]))
            log = w / "restore.log"
            run(BIN / "gbak", "-b", "-se", SVC, w / "ok.fdb", w / "ok.fbk", *AUTH)
            r = run(BIN / "gbak", "-c", "-se", SVC, w / "ok.fbk", w / "ok.fdb", *AUTH, "-y", log)
            text = log.read_text() if log.exists() else ""
            cases.append(("restore-error-in-log", "already exists" in text, text.strip()[:110] or "(empty log)"))
            log = w / "good.log"
            r = run(BIN / "gbak", "-b", "-v", "-se", SVC, w / "ok.fdb", w / "ok2.fbk", *AUTH, "-y", log)
            text = log.read_text() if log.exists() else ""
            cases.append(("verbose-backup-logged-no-error", r.returncode == 0 and "closing file" in text and "ERROR" not in text,
                          f"exit {r.returncode}, {len(text.splitlines())} lines"))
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
