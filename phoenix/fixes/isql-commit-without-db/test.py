"""Tests for isql's COMMIT or ROLLBACK when no database is attached (#5550).

    uv run --project phoenix/bench python phoenix/fixes/isql-commit-without-db/test.py <engine root>

Uses the tree's own isql, embedded, in quiet mode (-q) with SET BAIL ON, as scripts run. A COMMIT or
ROLLBACK after DROP DATABASE has nothing to end and must not stop the script; any other statement without a
database still stops it, and now says why even in quiet mode. Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")


def script(work, between):
    return (f"set bail on;\nset list on;\ncreate database '{work}/d1.fdb' user sysdba;\nselect 1 first_db from rdb$database;\n"
            f"commit;\ndrop database;\n{between}\ncreate database '{work}/d2.fdb' user sysdba;\n"
            "select 2 second_db from rdb$database;\ncommit;\ndrop database;\n")


# (name, statements after DROP DATABASE, second database reached, exit code, text that must appear)
CASES = [
    ("5550-commit", "commit;", True, 0, None),
    ("commit-work", "commit work;", True, 0, None),
    ("rollback", "rollback;", True, 0, None),
    ("rollback-work-lower", "rollback work;", True, 0, None),
    ("commit-retain", "commit retain;", True, 0, None),
    ("commit-and-rollback", "commit;\nrollback;", True, 0, None),
    ("commented-commit", "/* done */ commit; -- again", True, 0, None),
    # still an error, now with its reason under -q
    ("select-stops-with-reason", "select 3 from rdb$database;", False, 1, "Use CONNECT or CREATE DATABASE"),
    ("rollback-to-savepoint-stops", "rollback to savepoint s1;", False, 1, "Use CONNECT or CREATE DATABASE"),
    ("commit-garbage-stops", "commit everything;", False, 1, "Use CONNECT or CREATE DATABASE"),
]


def main():
    failed = 0
    for name, between, reached, code, text in CASES:
        with tempfile.TemporaryDirectory() as work:
            run = subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=script(work, between),
                                 capture_output=True, text=True, env=ENV)
            out = run.stdout + run.stderr
            problems = []
            if ("SECOND_DB" in out) != reached:
                problems.append("second database " + ("not reached" if reached else "reached"))
            if run.returncode != code:
                problems.append(f"exit {run.returncode}, want {code}")
            if text and text not in out:
                problems.append(f"missing '{text}'")
            failed += bool(problems)
            print(f"{'ok  ' if not problems else 'FAIL'} {name}" + (": " + "; ".join(problems) if problems else ""))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
