"""Tests for isql's HELP SET list and SET display (#3386).

    uv run --project phoenix/bench python phoenix/fixes/isql-help-set/test.py <engine root>

Uses the tree's own isql. Exit code = failed cases.
"""
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}


def isql(script):
    return subprocess.run([str(ROOT / "bin/isql"), "-q"], input=script, capture_output=True, text=True, env=ENV).stdout


HELP = isql("help set;\n")
SET = isql("set;\n")
SET_D1 = isql("set sql dialect 1;\nset;\n")

# name, text to search, what must be there (True) or not (False)
CASES = [
    # #3386: SET commands isql accepts that HELP SET didn't list
    ("help-warnings", HELP, "SET WARNINGS", True),
    ("help-sqlda", HELP, "SET SQLDA_DISPLAY", True),
    ("help-local-timeout", HELP, "SET LOCAL_TIMEOUT", True),
    ("help-exec-path", HELP, "SET EXEC_PATH_DISPLAY", True),
    # and SET didn't show the dialect
    ("set-dialect", SET, f"{'SQL dialect:':<25}3", True),
    ("set-dialect-changed", SET_D1, f"{'SQL dialect:':<25}1", True),
    # controls - what was there stays
    ("help-autoddl", HELP, "SET AUTOddl", True),
    ("help-wire", HELP, "SET WIRE_stats", True),
    ("help-footer", HELP, "All commands may be abbreviated", True),
    ("set-warnings-line", SET, f"{'Warnings:':<25}ON", True),
    ("set-terminator", SET, f"{'Terminator:':<25};", True),
    ("set-no-sqlda", SET, "SQLDA", False),
]


def main():
    failed = 0
    for name, text, needle, present in CASES:
        ok = (needle in text) == present
        failed += not ok
        print(f"{'PASS' if ok else 'FAIL'}  {name:<22} {'found' if needle in text else 'not found'}: {needle!r}")
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
