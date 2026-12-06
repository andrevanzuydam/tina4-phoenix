"""Tests isql's "Rolling back work." around SET TRANSACTION in a script (#8013).

    uv run --project phoenix/bench python phoenix/fixes/isql-set-transaction-message/test.py <engine root>

Uses the tree's own isql, embedded. isql keeps a transaction open for user statements, starting one when it
connects and again before each statement after a COMMIT. SET TRANSACTION ends the current one through
end_trans, which in a script rolls it back and prints "Rolling back work." - even when nothing ran in it,
so every script with SET TRANSACTION printed it although all its work was committed. Now a transaction
nothing ran in ends quietly; one that did work still gets the message. Exit code = failed cases.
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
MSG = "Rolling back work."

CASES = [
    ("8013-set-transaction-first", "set transaction read committed lock timeout 5;\ninsert into t values (1);\ncommit;\n", False, 1),
    ("set-transaction-after-commit", "insert into t values (1);\ncommit;\nset transaction;\ninsert into t values (2);\ncommit;\n", False, 2),
    ("set-transaction-twice", "set transaction;\nset transaction read committed;\ninsert into t values (1);\ncommit;\n", False, 1),
    # work would be lost: the message stays
    ("uncommitted-work-then-set-transaction", "insert into t values (1);\nset transaction;\ncommit;\n", True, 0),
    ("select-then-set-transaction", "select count(*) from t;\nset transaction;\ncommit;\n", True, 0),
]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        for i, (name, script, want_msg, want_rows) in enumerate(CASES):
            db = Path(work) / f"t{i}.fdb"
            subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=f"create database '{db}';\ncreate table t (i int);\ncommit;\n",
                           capture_output=True, text=True, env=ENV)
            sql = Path(work) / f"s{i}.sql"
            sql.write_text(script)
            run = subprocess.run([ISQL, "-q", "-user", "SYSDBA", str(db), "-i", str(sql)], capture_output=True, text=True, env=ENV)
            has_msg = MSG in run.stdout + run.stderr
            rows = re.search(r"^N\s+(\d+)", subprocess.run([ISQL, "-q", "-user", "SYSDBA", str(db)], input="set list on;\nselect count(*) n from t;\n",
                                                          capture_output=True, text=True, env=ENV).stdout, re.M).group(1)
            ok = has_msg == want_msg and int(rows) == want_rows
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: message {'yes' if has_msg else 'no'}, rows {rows}"
                  + ("" if ok else f" (want message {'yes' if want_msg else 'no'}, rows {want_rows})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
