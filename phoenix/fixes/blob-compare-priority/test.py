"""Tests for comparing a blob with a non-string value (#3646).

    uv run --project phoenix/bench python phoenix/fixes/blob-compare-priority/test.py <engine root>

Embedded engine of the tree given. A text blob compared with a number, date, time, timestamp or boolean
must give the same answer as the same text in a VARCHAR (booleans excepted, see core_5167). Exit code = failed cases.
"""
import os
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
os.environ["FIREBIRD"] = str(ROOT)
os.environ.pop("FIREBIRD_BOOT_BUILD", None)
from firebird.driver import create_database, driver_config  # noqa: E402

driver_config.fb_client_library.value = str(ROOT / "lib/libfbclient.dylib")
CONVERSION = "error: conversion error from string"

# name, text, operator and the other side; for each, VARCHAR and BLOB must agree (expected given)
CASES = [
    # #3646 itself
    ("3646-number", "'01'", "= 1", 1),
    ("3646-date", "'01.01.0001'", "= date '01-JAN-0001'", 1),
    # more types and operators, both sides
    ("number-reversed", "'01'", "= 1", 1),
    ("scaled", "'1.50'", "= 1.5", 1),
    ("greater", "'10'", "> 9", 1),
    ("less-numeric-not-text", "'10'", "< 9", 0),
    ("bigint", "'9223372036854775807'", "= 9223372036854775807", 1),
    ("double", "'2.5e0'", "= 2.5e0", 1),
    ("timestamp", "'2020-01-02 03:04:05'", "= timestamp '2020-01-02 03:04:05'", 1),
    ("time", "'03:04:05'", "= time '03:04:05'", 1),
    # a blob against a boolean stays an error, as firebird-qa core_5167 (CORE-5167) expects
    ("boolean-unchanged", "'true'", "= true", "boolean"),
    ("not-a-number", "'abc'", "= 1", CONVERSION),
    # controls - against strings and blobs, comparison stays textual
    ("string", "'01'", "= '1'", 0),
    ("string-equal", "'abc'", "= 'abc'", 1),
    ("blob-blob", "'abc'", "= cast('abc' as blob sub_type text)", 1),
    ("null", "null", "= 1", 0),
]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        con = create_database(str(Path(work) / "b.fdb"), user="SYSDBA")
        con.execute_immediate("create table t (b blob sub_type text, v varchar(100))")
        con.commit()
        for name, text, rest, want in CASES:
            got = {}
            for kind, expr in (("varchar", f"cast({text} as varchar(100))"), ("blob", f"cast({text} as blob sub_type text)")):
                sql = f"select count(*) from rdb$database where {expr} {rest}"
                if name == "number-reversed":
                    sql = f"select count(*) from rdb$database where 1 = {expr}"
                cur = con.cursor()
                try:
                    cur.execute(sql)
                    got[kind] = cur.fetchone()[0]
                except Exception as e:
                    got[kind] = "error: " + " | ".join(l.strip() for l in str(e).splitlines() if l.strip())
                con.rollback()
            if want == "boolean":
                ok = got["varchar"] == 1 and isinstance(got["blob"], str) and "conversion error" in got["blob"]
            elif isinstance(want, str):
                ok = all(isinstance(g, str) and want[len("error: "):] in g for g in got.values())
            else:
                ok = got["varchar"] == want and got["blob"] == want
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  {name:<22} varchar {str(got['varchar'])[:40]:<40} blob {str(got['blob'])[:40]}")
        # a stored blob column, also through a WHERE on the table
        con.execute_immediate("insert into t values ('42', '42')")
        con.commit()
        cur = con.cursor()
        cur.execute("select count(*) from t where b = 42")
        n = cur.fetchone()[0]
        ok = n == 1
        failed += not ok
        print(f"{'PASS' if ok else 'FAIL'}  {'column':<22} blob column = 42 -> {n}")
        con.drop_database()
    print(f"{len(CASES) + 1 - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
