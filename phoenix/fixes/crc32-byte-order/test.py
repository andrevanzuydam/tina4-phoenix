"""Tests HASH(... USING CRC32) against the standard CRC-32 (zlib) (#7898).

    uv run --project phoenix/bench python phoenix/fixes/crc32-byte-order/test.py <engine root>

Uses the tree's own isql, embedded. libtomcrypt's crc32_finish writes the checksum as big-endian bytes
and Firebird read them as a native integer, so on little-endian machines the result was byte-swapped:
'Firebird' gave 0xD0383902 instead of 0x023938D0, and the check value of '123456789' was 0x2639F4CB
instead of 0xCBF43926. The result type stays INTEGER (signed). Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

INPUTS = [
    ("7898-firebird", "'Firebird'", b"Firebird"),
    ("check-value-123456789", "'123456789'", b"123456789"),
    ("empty", "''", b""),
    ("binary", "x'00FF7F80'", bytes([0x00, 0xFF, 0x7F, 0x80])),
    ("long-blob", "(select list('ab', '') from (select 1 x from rdb$types a, rdb$types b rows 35000))", (b"ab" * 35000)),
]


def signed(v):
    return v - 2 ** 32 if v >= 2 ** 31 else v


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=f"create database '{db}';\ncommit;\n", capture_output=True, text=True, env=ENV)
        for name, expr, data in INPUTS:
            out = subprocess.run([ISQL, "-q", "-user", "SYSDBA", str(db)], input=f"set list on;\nselect hash({expr} using crc32) h from rdb$database;\n",
                                 capture_output=True, text=True, env=ENV)
            m = re.search(r"^H\s+(-?\d+)", out.stdout, re.M)
            got = int(m.group(1)) if m else None
            want = signed(zlib.crc32(data))
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got} (zlib {want})" + ("" if m else " " + " ".join(out.stderr.split())[:80]))
    print(f"{len(INPUTS) - failed}/{len(INPUTS)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
