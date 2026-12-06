"""Tests named parameters in EXECUTE STATEMENT ('CALL ...') (#7825).

    uv run --project phoenix/bench python phoenix/fixes/es-preparse-call/test.py <engine root>

Uses the tree's own isql, embedded. EXECUTE STATEMENT rewrites `:name` markers to `?` only for the
statements its preparser knows; CALL (new in 6.0) wasn't one, so `call sp(:a, :b, ?, ?)` reached the
parser as is: "Column unknown A". Output arguments stay `?`. Exit code = failed cases.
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

SETUP = """
set term ^;
create procedure sp (in_a int, in_b int) returns (out_c int, out_d int) as begin out_c = in_a + in_b; out_d = in_a + 1; end^
create procedure sp_noout (x int) as begin end^
set term ;^
commit;
"""

CASES = [
    ("7825-call-named", "execute statement ('call sp(:a, :b, ?, ?)') (a := 1, b := 2) into c, d", "3/2"),
    ("call-named-arguments", "execute statement ('call sp(in_a => :a, in_b => :b, out_c => ?, out_d => ?)') (a := 1, b := 2) into c, d", "3/2"),
    ("call-names-swapped", "execute statement ('call sp(:b, :a, ?, ?)') (a := 10, b := 20) into c, d", "30/21"),
    ("call-no-outputs", "execute statement ('call sp_noout(:x)') (x := 5); c = 0; d = 0", "0/0"),
    ("call-string-with-colon", "execute statement ('call sp(:a, char_length('':bb:''), ?, ?)') (a := 1) into c, d", "5/2"),
    # unchanged
    ("call-positional", "execute statement ('call sp(?, ?, ?, ?)') (1, 2) into c, d", "3/2"),
    ("execute-procedure-named", "execute statement ('execute procedure sp(:a, :b)') (a := 1, b := 2) into c, d", "3/2"),
    # named markers in output positions are a mistake: an error, not a crash
    ("call-named-output-refused", "execute statement ('call sp(:a, :b, :c, :d)') (a := 1, b := 2, c := 3, d := 4) into c, d", "ERROR"),
]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=f"create database '{db}';\n{SETUP}", capture_output=True, text=True, env=ENV)
        for name, stmt, want in CASES:
            script = (f"set list on;\nset term ^;\nexecute block returns (r varchar(20)) as declare c int; declare d int; "
                      f"begin {stmt}; r = c || '/' || d; suspend; end^\nset term ;^\n")
            out = subprocess.run([ISQL, "-q", "-user", "SYSDBA", str(db)], input=script, capture_output=True, text=True, env=ENV)
            m = re.search(r"^R\s+(\S+)", out.stdout, re.M)
            got = m.group(1) if m else ("ERROR" if "SQLSTATE" in out.stderr else f"exit {out.returncode}")
            ok = got == want and out.returncode in (0, 1)
            failed += not ok
            detail = got if m else " ".join(out.stderr.split())[:90]
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
