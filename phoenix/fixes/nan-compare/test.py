"""Tests for comparing floating-point NaN (#2591).

    uv run --project phoenix/bench python phoenix/fixes/nan-compare/test.py <engine root>

Embedded engine of the tree given. NaN goes in through a parameter (a string can't be cast to it).
The rule tested: NaN equals NaN and is greater than every number - where ORDER BY and an index
already put it. Each query runs with and without an index and must give the same answer.
The exit code is the number of failed cases.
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
NAN, INF = float("nan"), float("inf")


def norm(v):
    return "NaN" if isinstance(v, float) and math.isnan(v) else v


# rows (in insert order), query, expected first value
CASES = [
    # #2591: MAX and MIN mustn't depend on where the NaN row is
    ("max-nan-first", [NAN, 5.0, 7.0], "select max(d) from t", "NaN"),
    ("max-nan-middle", [5.0, NAN, 7.0], "select max(d) from t", "NaN"),
    ("max-nan-last", [5.0, 7.0, NAN], "select max(d) from t", "NaN"),
    ("min-nan-first", [NAN, 5.0, 7.0], "select min(d) from t", 5.0),
    ("min-nan-middle", [5.0, NAN, 7.0], "select min(d) from t", 5.0),
    ("min-nan-last", [5.0, 7.0, NAN], "select min(d) from t", 5.0),
    ("max-min-together", [5.0, NAN, 7.0], "select max(d) || ' ' || min(d) from t", "NaN 5.000000000000000"),
    # comparisons agree with the order
    ("lt-one", [5.0, NAN, 0.5], "select count(*) from t where d < 1", 1),
    ("gt-one", [5.0, NAN, 0.5], "select count(*) from t where d > 1", 2),
    ("eq-nan", [5.0, NAN, 0.5], "select count(*) from t where d = cast(? as double precision)", 1),
    ("gt-inf", [INF, NAN, 1.0], "select count(*) from t where d > cast(? as double precision)", 1),
    ("between", [5.0, NAN, 0.5], "select count(*) from t where d between 0 and 10", 2),
    ("max-with-inf", [INF, NAN, 1.0], "select max(d) from t", "NaN"),
    ("min-with-inf", [INF, NAN, -INF], "select min(d) from t", -INF),
    ("distinct", [NAN, NAN, 1.0], "select count(distinct d) from t", 2),
    ("group-by", [NAN, NAN, 1.0], "select count(*) from (select d from t group by d)", 2),
    # NaN as text: printed as DECFLOAT prints it, not "an"
    ("text-cast", [NAN], "select cast(d as varchar(20)) from t", "NaN"),
    ("text-concat", [NAN], "select '[' || d || ']' from t", "[NaN]"),
    ("text-inf", [INF], "select cast(d as varchar(20)) from t", "inf"),
    ("text-neg-inf", [-INF], "select cast(d as varchar(20)) from t", "-inf"),
    # controls - no NaN, nothing changes
    ("plain-max", [5.0, 9.0, 7.0], "select max(d) from t", 9.0),
    ("plain-min", [5.0, -9.0, 7.0], "select min(d) from t", -9.0),
    ("plain-lt", [5.0, -9.0, 7.0], "select count(*) from t where d < 6", 2),
    ("inf-order", [INF, -INF, 0.0], "select max(d) from t", INF),
    ("null-ignored", [None, 5.0, NAN], "select count(d) from t where d >= 5", 2),
]


PARAMS = {"eq-nan": (NAN,), "gt-inf": (INF,)}


def run(con, rows, sql, typ, index, params):
    con.execute_immediate(f"recreate table t (id int, d {typ})")
    con.commit()
    if index:
        con.execute_immediate("create index t_d on t (d)")
        con.commit()
    cur = con.cursor()
    for i, v in enumerate(rows):
        cur.execute("insert into t values (?, ?)", (i, v))
    con.commit()
    try:
        cur = con.cursor()
        cur.execute(sql, params)
        return norm(cur.fetchone()[0])
    except Exception as e:
        return "error: " + str(e).splitlines()[0]


def main():
    failed = total = 0
    with tempfile.TemporaryDirectory() as work:
        con = create_database(str(Path(work) / "n.fdb"), user="SYSDBA")
        for typ in ("double precision", "float"):
            for name, rows, sql, want in CASES:
                got = [run(con, rows, sql, typ, ix, PARAMS.get(name, ())) for ix in (False, True)]
                if typ == "float":
                    sql_want = want if not isinstance(want, str) or want == "NaN" else want.replace("5.000000000000000", "5.0000000")
                else:
                    sql_want = want
                ok = got[0] == sql_want and got[1] == sql_want
                total += 1
                failed += not ok
                label = f"{name} ({typ.split()[0]})"
                print(f"{'PASS' if ok else 'FAIL'}  {label:<30} no index {got[0]!s:<22} index {got[1]!s:<22}" + ("" if ok else f"(expected {sql_want})"))
        con.drop_database()
    print(f"{total - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
