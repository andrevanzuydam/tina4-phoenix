"""Tests isql's CREATE DATABASE with its own USER while isql was started with -user/-password (#8385).

    uv run --project phoenix/bench python phoenix/fixes/isql-create-db-own-login/test.py <engine root>

Starts and stops the tree's server itself (phoenix/qa/qa.sh, port from firebird.conf) - give it an engine no
QA run is using. SYSDBA / masterkey are the local QA credentials; TMP_BOSS is created and dropped. isql put
its command-line USER and PASSWORD into CREATE DATABASE and then the statement's own USER ... PASSWORD
after them, and the client refused: "Different logins in connect and attach packets". The statement's
own clauses win now. Each case reads CURRENT_USER in the new database. Exit code = failed cases.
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


def main():
    cases = []
    subprocess.run([str(QA), "start", str(ROOT)], capture_output=True)
    try:
        with tempfile.TemporaryDirectory() as work:
            os.chmod(work, 0o777)
            w = Path(work)
            base = f"localhost/{PORT}:{w / 'base.fdb'}"
            subprocess.run([ISQL, "-q"], input=f"create database '{base}' user 'SYSDBA' password 'masterkey';\n"
                           "create or alter user tmp_boss password '123';\ncommit;\ngrant create database to user tmp_boss;\ncommit;\n",
                           capture_output=True, text=True, env=ENV)
            for name, cmdline, clause, want in (
                    ("8385-own-user-wins", ["-user", "SYSDBA", "-pas", "masterkey"], "user tmp_boss password '123'", "TMP_BOSS"),
                    ("command-line-user-used", ["-user", "SYSDBA", "-pas", "masterkey"], "", "SYSDBA"),
                    ("no-command-line", [], "user tmp_boss password '123'", "TMP_BOSS")):
                db = f"localhost/{PORT}:{w / (name + '.fdb')}"
                sql = w / f"{name}.sql"
                sql.write_text(f"create database '{db}' {clause};\nset list on;\nselect current_user u from rdb$database;\ndrop database;\n")
                r = subprocess.run([ISQL, "-q", "-i", str(sql)] + cmdline, capture_output=True, text=True, env=ENV)
                m = re.search(r"^U\s+(\S+)", r.stdout, re.M)
                got = m.group(1) if m else " ".join(r.stderr.split())[:100]
                cases.append((name, got == want, got))
            subprocess.run([ISQL, "-q", "-user", "SYSDBA", "-password", "masterkey", base], input="revoke create database from user tmp_boss;\ndrop user tmp_boss;\ncommit;\n",
                           capture_output=True, text=True, env=ENV)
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
