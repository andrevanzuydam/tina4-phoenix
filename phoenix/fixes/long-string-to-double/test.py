"""Tests for converting a long numeric string to DOUBLE PRECISION and FLOAT (#3242).

    uv run --project phoenix/bench python phoenix/fixes/long-string-to-double/test.py <engine root>

Embedded engine of the tree given. Each string is cast with CAST(? AS DOUBLE PRECISION), and also stored
into a DOUBLE PRECISION column from a VARCHAR(2000) column; the answer must match Python's correctly
rounded float() to 1e-15 relative, or raise the error given. Exit code = failed cases.
"""
import math
import os
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
os.environ["FIREBIRD"] = str(ROOT)
os.environ.pop("FIREBIRD_BOOT_BUILD", None)

from firebird.driver import create_database, driver_config  # noqa: E402

driver_config.fb_client_library.value = str(ROOT / "lib/libfbclient.dylib")
RANGE = "error: numeric value is out of range"
CONVERSION = "error: conversion error from string"

Z = "0"
CASES = [
    # #3242 itself: trailing zeros past 128 characters
    ("3242-trailing-zeros", "1." + Z * 300, None),
    ("3242-leading-zeros", "0." + Z * 290 + "1", None),
    ("long-fraction", "123.456" + Z * 500, None),
    ("negative", "-0.5" + Z * 600, None),
    ("many-digits", "0." + "123456789" * 40, None),
    ("long-integer-part", "1" + Z * 200, None),
    ("long-mantissa-exponent", "2.5" + Z * 200 + "e3", None),
    ("trailing-zeros-integer", "25" + Z * 10 + ".0", None),
    ("zeros-between", "1." + Z * 150 + "5", None),
    ("leading-spaces", " " * 150 + "7.25", None),
    ("integer-too-big", "1" + Z * 400, RANGE),
    ("fraction-too-small", "0." + Z * 400 + "1", RANGE),
    ("bad-char-late", "1." + Z * 200 + "x", CONVERSION),
    # controls - short strings, as before
    ("plain", "1.5", None),
    ("exponent", "6.02214076e23", None),
    ("tiny", "1e-300", None),
    ("max", "1.7976931348623157e308", None),
    ("overflow", "1e309", RANGE),
    ("seventeen-digits", "0.30000000000000004", None),
    ("bad", "abc", CONVERSION),
    ("blank", "   ", CONVERSION),
]


# strings whose value a double holds exactly, or that short ones already convert exactly: no tolerance
EXACT = {"3242-trailing-zeros", "long-fraction", "negative", "long-mantissa-exponent", "leading-spaces",
         "plain", "exponent", "tiny", "max", "seventeen-digits", "trailing-zeros-integer", "zeros-between"}


def check(name, got, text, want):
    if want is not None:
        return isinstance(got, str) and want[len("error: "):] in got
    if isinstance(got, str):
        return False
    expected = float(text)
    if name in EXACT:
        return got == expected
    return math.isclose(got, expected, rel_tol=1e-15, abs_tol=0.0)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        con = create_database(str(Path(work) / "d.fdb"), user="SYSDBA")
        con.execute_immediate("create table s (txt varchar(2000), d double precision)")
        con.commit()
        for name, text, want in CASES:
            results = []
            for how in ("cast", "column"):
                cur = con.cursor()
                try:
                    if how == "cast":
                        cur.execute("select cast(cast(? as varchar(2000)) as double precision) from rdb$database", (text,))
                        got = cur.fetchone()[0]
                    else:
                        cur.execute("insert into s (txt) values (?)", (text,))
                        cur.execute("update s set d = txt returning d")
                        got = cur.fetchone()[0]
                except Exception as e:
                    got = "error: " + " | ".join(line.strip() for line in str(e).splitlines() if line.strip())
                con.rollback()
                results.append(got)
            ok = all(check(name, g, text, want) for g in results)
            failed += not ok
            shown = " / ".join(str(g)[:50] for g in results)
            print(f"{'PASS' if ok else 'FAIL'}  {name:<24} {shown}" + ("" if ok else f"   (expected {want or float(text)})"))
        con.drop_database()
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
