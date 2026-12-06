"""Tests ALTER TRIGGER on a trigger that doesn't exist (#6197).

    uv run --project phoenix/bench python phoenix/fixes/alter-missing-trigger/test.py <engine root>

Uses the tree's own isql, embedded, a fresh database per case. With a trigger type given and OLD in the body,
ALTER TRIGGER of a missing trigger failed with "Column unknown OLD.I" instead of "Trigger ... not found": the
existence check ran only when no type was given, so the body was compiled without the table's contexts.
Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

EXISTING = "create trigger trg for t active after delete position 1 as begin end^"
BODY_OLD = "as declare v int; begin v = old.i; end"

# (name, statements before, the ALTER, text that must be in the error, or None for success)
CASES = [
    ("6197-type-and-old", "", f"alter trigger xyzxx active after delete position 1000 {BODY_OLD}^", "not found"),
    ("type-no-old", "", "alter trigger xyzxx active after delete position 1000 as begin end^", "not found"),
    ("no-type-as-before", "", "alter trigger xyzxx inactive^", "not found"),
    # unchanged
    ("existing-with-type-and-old", EXISTING, f"alter trigger trg active after delete position 5 {BODY_OLD}^", None),
    ("existing-inactive", EXISTING, "alter trigger trg inactive^", None),
    ("create-or-alter-missing", "", f"create or alter trigger xyzxx for t active after delete position 1 {BODY_OLD}^", None),
    ("existing-wrong-column-still-errs", EXISTING, "alter trigger trg active after delete as declare v int; begin v = old.nosuch; end^", "Column unknown"),
]


def main():
    failed = 0
    for name, before, alter, err in CASES:
        with tempfile.TemporaryDirectory() as work:
            db = Path(work) / "t.fdb"
            script = (f"create database '{db}';\ncreate table t (i int);\ncommit;\nset term ^;\n{before}\ncommit^\n"
                      f"{alter}\nset term ;^\ncommit;\n")
            run = subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=script, capture_output=True, text=True, env=ENV)
            out = " ".join(run.stderr.split())
            ok = (err in out and ("Column unknown" not in out or err == "Column unknown")) if err else not out
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {out[:110] or 'ok'}" + ("" if ok else f" (want {err or 'no error'})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
