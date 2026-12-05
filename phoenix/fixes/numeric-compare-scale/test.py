"""Tests for comparing exact numerics of different scales (#567).

    uv run --project phoenix/bench python phoenix/fixes/numeric-compare-scale/test.py <engine root>

Embedded engine of the tree given. The exit code is the number of failed cases.
"""
import os
import sys
import tempfile
from decimal import Decimal
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
os.environ["FIREBIRD"] = str(ROOT)
os.environ.pop("FIREBIRD_BOOT_BUILD", None)

from firebird.driver import create_database, driver_config  # noqa: E402

driver_config.fb_client_library.value = str(ROOT / "lib/libfbclient.dylib")
OVERFLOW = "numeric value is out of range"

SETUP = [
    "create domain invalid_domain as numeric(16,5) default 0 "
    "check (value between -99999999999999.99 and +99999999999999.99)",
    "create table test_table (test_col invalid_domain)",
    "create table t (n numeric(16,5), m numeric(18,2))",
    "create index t_n on t (n)",
    "insert into t values (1, 99999999999999.99)",
]

# name, sql, expected first value (or "error: ...")
CASES = [
    # #567 itself
    ("567-insert", "insert into test_table values (1.00) returning test_col", Decimal("1.00000")),
    # the comparison behind it, both ways round and both signs
    ("between", "select 1 from rdb$database where cast(1 as numeric(16,5)) "
     "between -99999999999999.99 and 99999999999999.99", 1),
    ("lt", "select 1 from rdb$database where cast(1 as numeric(16,5)) < 99999999999999.99", 1),
    ("gt-flipped", "select 1 from rdb$database where 99999999999999.99 > cast(1 as numeric(16,5))", 1),
    ("negative", "select 1 from rdb$database where cast(-1 as numeric(18,5)) > -99999999999999.99", 1),
    ("not-lt", "select count(*) from rdb$database where cast(1 as numeric(16,5)) > 99999999999999.99", 0),
    ("columns", "select 1 from rdb$database where cast(1 as numeric(18,5)) < cast(99999999999999.99 as numeric(18,2))", 1),
    ("columns-flipped", "select 1 from rdb$database where cast(99999999999999.99 as numeric(18,2)) > cast(1 as numeric(18,5))", 1),
    ("integer-vs-scaled", "select 1 from rdb$database where cast(9223372036854775807 as bigint) > cast(1.5 as numeric(18,4))", 1),
    ("equal-across-scales", "select 1 from rdb$database where cast(2 as numeric(18,0)) = cast(2.00000 as numeric(18,5))", 1),
    # stored columns, with and without an index on the left side
    ("table", "select m from t where n < m", Decimal("99999999999999.99")),
    ("indexed", "select n from t where n < 99999999999999.99", Decimal("1.00000")),
    # controls - must not change
    ("same-scale", "select 1 from rdb$database where cast(1 as numeric(18,2)) < 99999999999999.99", 1),
    ("subtract-overflows", "select cast(99999999999999.99 as numeric(18,2)) - cast(1 as numeric(18,5)) from rdb$database",
     "error: " + OVERFLOW),
    ("store-too-big", "insert into test_table values (99999999999999.99) returning test_col", "error: " + OVERFLOW),
]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        con = create_database(str(Path(work) / "n.fdb"), user="SYSDBA")
        for sql in SETUP:
            con.execute_immediate(sql)
            con.commit()
        for name, sql, want in CASES:
            cur = con.cursor()
            try:
                cur.execute(sql)
                row = cur.fetchone()
                got = row[0] if row else None
            except Exception as e:
                got = "error: " + " | ".join(line.strip() for line in str(e).splitlines() if line.strip())
            con.rollback()
            ok = (str(got).startswith("error:") and want[len("error: "):] in str(got)) if isinstance(want, str) else got == want
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  {name:<20} {got!s:.90}" + ("" if ok else f"   (expected {want})"))
        con.drop_database()
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
