"""Tests CREATE DATABASE ... SET NAMES with the character set name as an identifier (#7733).

    uv run --project phoenix/bench python phoenix/fixes/create-db-set-names-ident/test.py <engine root>

Uses the tree's own isql, embedded. `create database ... set names win1251` failed with "Token unknown
win1251": both the client's CREATE DATABASE preparser and the DSQL grammar took SET NAMES only as a
string literal, though a character set name is an identifier everywhere else (DEFAULT CHARACTER SET
win1251 works). Each case creates a database and reads the attachment's character set.
Exit code = failed cases.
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

CASES = [
    ("7733-unquoted", "set names win1251", "WIN1251"),
    ("unquoted-utf8", "set names utf8", "UTF8"),
    # unchanged
    ("string-literal", "set names 'win1251'", "WIN1251"),
    ("delimited", 'set names "WIN1251"', "WIN1251"),
    ("unknown-charset-refused", "set names nosuchcs", "ERROR"),
]

QUERY = ("set list on;\nselect trim(c.rdb$character_set_name) cs from mon$attachments a join rdb$character_sets c "
         "on a.mon$character_set_id = c.rdb$character_set_id where a.mon$attachment_id = current_connection;\n")


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        for i, (name, clause, want) in enumerate(CASES):
            db = Path(work) / f"t{i}.fdb"
            run = subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=f"create database '{db}' user sysdba {clause} default character set win1251;\n{QUERY}",
                                 capture_output=True, text=True, env=ENV)
            m = re.search(r"^CS\s+(\S+)", run.stdout, re.M)
            got = m.group(1) if m else ("ERROR" if "SQLSTATE" in run.stderr else "?")
            ok = got == want and (want != "ERROR" or "Token unknown" not in run.stderr)
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if m else " " + " ".join(run.stderr.split())[:90]))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
