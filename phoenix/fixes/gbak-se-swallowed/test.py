"""Tests gbak when a value-taking switch has no value right before -se (#9228).

    uv run --project phoenix/bench python phoenix/fixes/gbak-se-swallowed/test.py <engine root>

Starts and stops the tree's server itself (phoenix/qa/qa.sh, port from firebird.conf) - give it an engine no
QA run is using. SYSDBA / masterkey are the local QA credentials. In `gbak -b -par -se <svc> ...` -par took
"-se" as its value, the service name stayed empty, and the in-process service manager ran the same command
line again, -se included: endless recursion, thousands of threads in seconds. gbak now stops with "service
name parameter missing". Each command gets 5 seconds; one still running then is killed and fails.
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
GBAK = str(ROOT / "bin/gbak")
PORT = re.search(r"^RemoteServicePort\s*=\s*(\d+)", (ROOT / "firebird.conf").read_text(), re.M).group(1)
SVC = f"localhost/{PORT}:service_mgr"
AUTH = ["-user", "SYSDBA", "-pas", "masterkey"]


def gbak(args):
    try:
        r = subprocess.run([GBAK] + args, capture_output=True, text=True, env=ENV, timeout=5)
        return r.returncode, " ".join((r.stdout + r.stderr).split())
    except subprocess.TimeoutExpired:
        return None, "STILL RUNNING after 5 s (killed)"


def main():
    cases = []
    subprocess.run([str(QA), "start", str(ROOT)], capture_output=True)
    try:
        with tempfile.TemporaryDirectory() as work:
            os.chmod(work, 0o777)
            w = Path(work)
            db = w / "t.fdb"
            subprocess.run([str(ROOT / "bin/isql"), "-q"], input=f"create database 'localhost/{PORT}:{db}' user 'SYSDBA' password 'masterkey';\ncommit;\n",
                           capture_output=True, text=True, env=ENV)
            for sw in ("-par", "-y", "-role", "-st"):
                code, out = gbak(["-b", sw, "-se", SVC, str(db), str(w / "x.fbk")] + AUTH)
                cases.append((f"9228{sw}-before-se", code is not None and code != 0 and "service name parameter missing" in out, out[:90]))
            code, out = gbak(["-b", "-se", SVC, str(db), str(w / "ok.fbk")] + AUTH)
            cases.append(("normal-se-backup", code == 0 and (w / "ok.fbk").exists(), out[:80] or "exit 0"))
            code, out = gbak(["-b", "-par", "2", "-se", SVC, str(db), str(w / "ok2.fbk")] + AUTH)
            cases.append(("par-with-value-se", code == 0 and (w / "ok2.fbk").exists(), out[:80] or "exit 0"))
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
