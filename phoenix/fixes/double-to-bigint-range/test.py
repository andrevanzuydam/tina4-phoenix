"""Tests DOUBLE PRECISION -> BIGINT at the top of the range (#8959).

    uv run --project phoenix/bench python phoenix/fixes/double-to-bigint-range/test.py <engine root>

Uses the tree's own isql, embedded. CVT_get_int64 refused a double only when it was greater than
(double) MAX_SINT64 - which is 2^63 itself, a value no BIGINT holds - so a double equal to 2^63 was cast:
undefined in C++, INT64_MIN on x86 (the report's -9223372036854775808), 9223372036854775807 on ARM.
It's refused as out of range now. Exit code = failed cases.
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
    ("8959-power-2-63", "cast(power(2e0, 63) as bigint)", "out of range"),
    ("report-literal", "cast(9.223372036854775e18 as bigint)", "out of range"),
    ("assign-to-column", "(select first 1 x from tb)", "out of range"),
    # unchanged
    ("minus-2-63-fits", "cast(-power(2e0, 63) as bigint)", "-9223372036854775808"),
    ("power-2-62", "cast(power(2e0, 62) as bigint)", "4611686018427387904"),
    ("far-above", "cast(9.3e18 as bigint)", "out of range"),
    ("string-near-max", "cast('9.223372036854775e18' as bigint)", "9223372036854775000"),
]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=f"create database '{db}';\ncreate table tb (x bigint);\ncommit;\n",
                       capture_output=True, text=True, env=ENV)
        for name, expr, want in CASES:
            script = "set list on;\n"
            if name == "assign-to-column":
                script += "insert into tb values (power(2e0, 63));\n"
            script += f"select {expr} r from rdb$database;\nrollback;\n"
            out = subprocess.run([ISQL, "-q", "-user", "SYSDBA", str(db)], input=script, capture_output=True, text=True, env=ENV)
            m = re.search(r"^R\s+(\S+)", out.stdout, re.M)
            got = m.group(1) if m else ("out of range" if "out of range" in out.stderr else " ".join(out.stderr.split())[:70])
            if name == "assign-to-column" and "out of range" in out.stderr:
                got = "out of range"
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
