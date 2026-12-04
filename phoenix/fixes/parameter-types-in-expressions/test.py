"""Tests for the parameter-types fix (#547, #5748, #6432).

Prepares each statement on a built Firebird tree's embedded engine, reads the
type the engine gives every `?`, and - where a case says so - executes it with
values and checks the first row. The exit code is the number of failed cases.

    uv run --project phoenix/bench python \
        phoenix/fixes/parameter-types-in-expressions/test.py <firebird root>

Brief: ../parameter-types-in-expressions.md
"""
import os
import sys
import tempfile
from decimal import Decimal
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else
            "/Users/mac/projects/tina4-phoenix-master/gen/Release/firebird").resolve()
os.environ["FIREBIRD"] = str(ROOT)  # config, plugins and messages come from the tree under test
os.environ.pop("FIREBIRD_BOOT_BUILD", None)

from firebird.driver import connect, create_database, driver_config  # noqa: E402

driver_config.fb_client_library.value = str(ROOT / "lib/libfbclient.dylib")
USER = "SYSDBA"  # embedded: no password is checked

SCHEMA = {
    3: ("create table t (id integer, bi bigint, n numeric(10,2), d double precision, "
        "df decfloat(34), i128 int128, dt date, s varchar(24), v varchar(100), "
        "b blob sub_type text)",
        "insert into t values (1, 10, 2.50, 1.5, 2, 100, date '2026-12-04', "
        "'abcdef', 'x', 'blob')"),
    # dialect 1 has no BIGINT, INT128 or DECFLOAT
    1: ("create table t (id integer, n numeric(10,2), s varchar(24), v varchar(100))",
        "insert into t values (1, 2.50, 'abcdef', 'x')"),
}

# Each case: (name, sql, expect, values, result)
#   expect - list of parameter types, "same as <case>", or "error: <text>"
#   values/result - optional: execute with these and compare the first column
#                   of the first row
FAILS_TODAY = [
    # #547 - arithmetic takes the type of a numeric sibling
    ("547-add", "select id + ? from t", ["LONG"], (2,), 3),
    ("547-add-left", "select ? + id from t", ["LONG"], (2,), 3),
    ("547-sub", "select id - ? from t", ["LONG"], (1,), 0),
    ("547-sub-left", "select ? - id from t", ["LONG"], (5,), 4),
    ("547-mul", "select id * ? from t", ["LONG"], (3,), 3),
    ("547-div", "select id / ? from t", ["LONG"], (1,), 1),
    ("547-numeric", "select n * ? from t", ["INT64 scale -2"], (Decimal("2"),), Decimal("5.0000")),
    ("547-double", "select d - ? from t", ["DOUBLE"], (0.5,), 1.0),
    ("547-bigint", "select bi + ? from t", ["INT64"], (5,), 15),
    ("547-int128", "select i128 + ? from t", ["INT128"], (5,), 105),
    ("547-decfloat", "select df * ? from t", ["DEC34"], (Decimal("3"),), Decimal("6")),
    ("547-coalesce", "select coalesce(id, 0) + ? from t", ["LONG"], (2,), 3),
    ("547-nested", "select id + ? * 2 from t", ["LONG"], (2,), 5),
    ("547-keeps-inner", "select (id + ?) * n from t", ["LONG"], (2,), Decimal("7.50")),
    ("547-in-cast", "select cast(? + 1 as varchar(10)) from t", ["LONG"], (2,), "3"),
    # #547 - what still can't be typed says so, in one message
    ("547-msg-add", "select ? + ? from t", "error: Data type unknown", None, None),
    ("547-msg-mul", "select ? * ? from t", "error: Data type unknown", None, None),
    ("547-msg-div", "select ? / ? from t", "error: Data type unknown", None, None),
    ("547-msg-date", "select dt + ? from t", "error: Data type unknown", None, None),
    # #5748 - CAST hands its type through what it wraps
    ("5748-case", "select id from t where v = cast(case when 1 = 1 then ? else ? end as varchar(255))",
     "same as c-cast-varchar-2", ("x", "y"), 1),
    ("5748-iif", "select cast(iif(id = 1, ?, ?) as integer) from t", ["LONG", "LONG"], (4, 5), 4),
    ("5748-coalesce", "select cast(coalesce(?, ?) as integer) from t", ["LONG", "LONG"], (None, 7), 7),
    # #6432 - COALESCE takes the type handed down from outside
    ("6432-coalesce", "select id from t where coalesce(right(s, 3), '') = coalesce(?, '')",
     "same as c-6432", ("def",), 1),
]

MUST_NOT_CHANGE = [
    ("c-set-add", "update t set id = id + ?", ["LONG"], None, None),
    ("c-where-add", "select id from t where id + ? > 5", ["LONG"], (5,), 1),
    ("c-outside-wins", "select id from t where n * ? > 5", ["LONG"], (3,), 1),
    ("c-cast-then-add", "select cast(? as integer) + id from t", ["LONG"], (2,), 3),
    ("c-set-nested", "update t set id = (? * ?) + ?", ["LONG", "LONG", "LONG"], None, None),
    ("c-2251", "update t set b = case when id in (1, 2) then ? else ? end", ["BLOB", "BLOB"], None, None),
    ("c-6432", "select id from t where coalesce(right(s, 3), '') = ?", "recorded", ("def",), 1),
    ("c-cast-varchar-2", "select id from t where v = cast(? as varchar(255)) or v = cast(? as varchar(255))",
     "recorded", ("x", "y"), 1),
    ("c-case-no-cast", "select id from t where v = case when 1 = 1 then ? else ? end",
     "recorded", ("x", "y"), 1),
    ("c-coalesce-set", "update t set bi = coalesce(id + ?, 0)", "recorded", None, None),
    ("c-coalesce-where", "select id from t where coalesce(id + ?, 0) > 1", "recorded", (5,), 1),
    # firebird-qa core_6108: the outside TIMESTAMP must not reach the ? through || and
    # COALESCE - the 1 beside it decides, as before
    ("c-core-6108", "select o_dts from test_proc('2019-' || coalesce(?, 1) || '-01')",
     ["LONG"], (3,), __import__("datetime").datetime(2019, 3, 1)),
    # Declared PSQL parameter types must not change: a NUMERIC(18,4) times an INTEGER
    ("c-psql-function", "select f_mult(?, ?) from t", ["INT64 scale -4", "LONG"],
     (Decimal("1.2345"), 2), Decimal("2.4690")),
    ("c-execute-block", "execute block (a numeric(18,4) = ?, b integer = ?) returns (r numeric(18,4)) "
     "as begin r = a * b; suspend; end", ["INT64 scale -4", "LONG"], (Decimal("1.2345"), 2), Decimal("2.4690")),
    ("c-select-param", "select ? from t", "error: Data type unknown", None, None),
    ("c-string-add", "select 'a' + 1 from t", "error: Strings cannot be added or subtracted", None, None),
]

# Dialect 1: arithmetic must behave exactly as before (recorded from master, see
# README.md). CAST and COALESCE have no dialect rules of their own, so their fix
# applies in dialect 1 as well - these two failed on master too.
DIALECT1 = [
    ("d1-add", "select id + ? from t", "recorded", None, None),
    ("d1-mul", "select id * ? from t", "recorded", None, None),
    ("d1-msg-add", "select ? + ? from t", "recorded", None, None),
    ("d1-cast-case", "select cast(case when 1 = 1 then ? else ? end as integer) from t",
     ["LONG", "LONG"], (4, 5), 4),
    ("d1-coalesce", "select id from t where coalesce(right(s, 3), '') = coalesce(?, '')",
     "same as d1-6432", ("def",), 1),
    ("d1-6432", "select id from t where coalesce(right(s, 3), '') = ?", "recorded", ("def",), 1),
]

RECORDED = Path(__file__).with_name("recorded.txt")


def type_of(meta, i):
    name = meta.get_type(i).name
    scale = meta.get_scale(i)
    text = name
    if name in ("TEXT", "VARYING"):
        text += f"({meta.get_length(i)})"
    if scale and name not in ("TEXT", "VARYING", "BLOB"):
        text += f" scale {scale}"
    return text


def one_line(exc):
    return " | ".join(line.strip() for line in str(exc).splitlines() if line.strip())


def run(con, sql, values):
    """Return (types, first value) or ('error: ...', None)."""
    cur = con.cursor()
    try:
        stmt = cur.prepare(sql)
    except Exception as e:  # the engine's message is the result
        return "error: " + one_line(e), None
    meta = stmt._in_meta
    types = [type_of(meta, i) for i in range(stmt._in_cnt)]
    first = None
    if values is not None:
        try:
            cur.execute(stmt, values)
            row = cur.fetchone()
            first = row[0] if row else None
        except Exception as e:  # a wrong type can prepare and then fail on the value
            first = "error: " + one_line(e)
        cur.close()
    stmt.free()
    if con.main_transaction.is_active():
        con.rollback()
    return types, first


def fresh(work, name, dialect):
    # the driver takes the dialect from its defaults, not from an argument
    driver_config.db_defaults.db_sql_dialect.value = dialect
    driver_config.db_defaults.sql_dialect.value = dialect
    path = Path(work) / f"{name}.fdb"
    con = create_database(str(path), user=USER, charset="UTF8")
    ddl, row = SCHEMA[dialect]
    con.cursor().execute(ddl)
    con.commit()
    if dialect == 3:
        # firebird-qa core_6108: a procedure parameter typed through || and COALESCE
        con.execute_immediate(
            "create procedure test_proc (a_dts timestamp) returns (o_dts timestamp) as "
            "begin o_dts = a_dts; suspend; end")
        con.execute_immediate(
            "create function f_mult (a numeric(18,4), b integer) returns numeric(18,4) as "
            "begin return a * b; end")
        con.commit()
    con.cursor().execute(row)
    con.commit()
    con.close()
    return connect(str(path), user=USER, charset="UTF8")


def main():
    recorded = {}
    if RECORDED.exists():
        for line in RECORDED.read_text().splitlines():
            if "\t" in line:
                k, v = line.split("\t", 1)
                recorded[k] = v
    record_mode = "--record" in sys.argv

    failed = 0
    seen = {}
    with tempfile.TemporaryDirectory() as work:
        d3 = fresh(work, "d3", 3)
        d1 = fresh(work, "d1", 1)
        print(f"-- {d3.info.firebird_version.splitlines()[0]}  ({ROOT})")
        groups = [("Fails today, passes after the fix (dialect 3)", FAILS_TODAY, d3),
                  ("Must not change (dialect 3)", MUST_NOT_CHANGE, d3),
                  ("Must not change (dialect 1)", DIALECT1, d1)]
        # controls first, so "same as" cases can refer to them
        results = {}
        for _, cases, con in groups[1:] + groups[:1]:
            for name, sql, expect, values, result in cases:
                results[name] = run(con, sql, values)
        new_records = {}
        for title, cases, _ in groups:
            print(f"== {title} ==")
            for name, sql, expect, values, result in cases:
                got_types, got_value = results[name]
                shown = got_types if isinstance(got_types, str) else ", ".join(got_types)
                if expect == "recorded":
                    new_records[name] = shown
                    want = recorded.get(name)
                    ok = record_mode or want == shown
                    expect_shown = want
                elif isinstance(expect, str) and expect.startswith("same as "):
                    other = results[expect[len("same as "):]][0]
                    ok = got_types == other
                    expect_shown = other if isinstance(other, str) else ", ".join(other)
                elif isinstance(expect, str):
                    ok = isinstance(got_types, str) and expect[len("error: "):] in got_types
                    expect_shown = expect
                else:
                    ok = got_types == expect
                    expect_shown = ", ".join(expect)
                if ok and values is not None and not isinstance(got_types, str):
                    ok = got_value == result
                    if not ok:
                        shown += f" -> {got_value!r}"
                        expect_shown += f" -> {result!r}"
                status = "PASS" if ok else "FAIL"
                failed += not ok
                line = f"{status}  {name:<20} {shown}"
                if not ok:
                    line += f"   (expected {expect_shown})"
                print(line)
        d3.close()
        d1.close()
    if record_mode:
        RECORDED.write_text("".join(f"{k}\t{v}\n" for k, v in new_records.items()))
        print(f"-- recorded {len(new_records)} control results in {RECORDED.name}")
    total = len(FAILS_TODAY) + len(MUST_NOT_CHANGE) + len(DIALECT1)
    print(f"{total - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
