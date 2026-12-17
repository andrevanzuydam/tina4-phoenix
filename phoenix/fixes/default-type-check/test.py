"""Tests for checking a constant DEFAULT against its column, domain or parameter type (#1497, #4455).

    uv run --project phoenix/bench python phoenix/fixes/default-type-check/test.py <engine root>

Embedded engine of the tree given. The exit code is the number of failed cases.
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
RANGE = "error: numeric value is out of range"
TRUNCATION = "error: string right truncation"

SETUP = [
    "create domain d_date date",
    "create domain d_small smallint",
    "create domain d_small2 smallint",
    "create table host (id int, d date, s smallint)",
    "create table host2 (id int, v varchar(1), w varchar(1))",
    "create table host3 (id int, w varchar(1), x varchar(1), y varchar(1), d date, s smallint, r varchar(1))",
]

# name, DDL, expected: "ok" or "error: <text the error must contain>"
DDL = [
    # #1497 and #4455 themselves
    ("1497-date-empty", "create table t1 (id int, fromdate date default '')", CONVERSION),
    ("4455-domain-smallint", "create domain d1 smallint default 'foo'", CONVERSION),
    # the other places a DEFAULT is written
    ("table-time", "create table t2 (t time default 'noon')", CONVERSION),
    ("table-int-string", "create table t3 (i int default 'abc')", CONVERSION),
    ("table-boolean", "create table t4 (b boolean default 'maybe')", CONVERSION),
    ("smallint-overflow", "create table t5 (s smallint default 99999)", RANGE),
    ("negative-overflow", "create table t6 (s smallint default -99999)", RANGE),
    ("varchar-too-long", "create table t7 (v varchar(3) default 'abcd')", TRUNCATION),
    ("char-too-long", "create table t8 (c char(2) default 'abc')", TRUNCATION),
    ("add-column", "alter table host add d2 date default 'x'", CONVERSION),
    ("alter-column", "alter table host alter d set default 'x'", CONVERSION),
    ("alter-column-range", "alter table host alter s set default 40000", RANGE),
    ("domain-column", "create table t9 (d d_date default 'x')", CONVERSION),
    ("alter-domain", "alter domain d_date set default 'x'", CONVERSION),
    ("alter-domain-small", "alter domain d_small set default 99999", RANGE),
    # the check uses the domain's type after the change, in a later statement or the same one
    ("alter-domain-widened", "alter domain d_small type int", "ok"),
    ("alter-domain-new-type", "alter domain d_small set default 99999", "ok"),
    ("alter-domain-same-stmt", "alter domain d_small2 set default 99999 type int", "ok"),
    ("procedure-param", "create procedure p1 (a date = 'x') as begin end", CONVERSION),
    ("function-param", "create function f1 (a int = 'x') returns int as begin return a; end", CONVERSION),
    ("package-param",
     "create package pk1 as begin procedure pp (a date = 'x'); end", CONVERSION),
    # controls - must stay accepted
    ("date-now", "create table c1 (d date default 'NOW')", "ok"),
    ("date-today", "create table c2 (d date default 'TODAY', ts timestamp default 'YESTERDAY')", "ok"),
    ("date-literal", "create table c3 (d date default '2020-01-31', dl date default date '2020-02-01')", "ok"),
    ("current-date", "create table c4 (d date default current_date, t timestamp default current_timestamp)", "ok"),
    ("null", "create table c5 (d date default null)", "ok"),
    ("smallint-min", "create table c6 (s smallint default -32768, m smallint default 32767)", "ok"),
    ("numeric-rounds", "create table c7 (n numeric(5,2) default 1.234)", "ok"),
    ("int-from-string", "create table c8 (i int default '12', b bigint default -9223372036854775808)", "ok"),
    ("char-fits", "create table c9 (v varchar(3) default 'ab', c char(3) default 'abc  ')", "ok"),
    ("blob", "create table c10 (b blob sub_type text default 'any length of text at all')", "ok"),
    ("user", "create table c11 (u varchar(63) default user, r varchar(63) default current_role)", "ok"),
    ("boolean", "create table c12 (b boolean default true, s boolean default 'true')", "ok"),
    ("decfloat-int128", "create table c13 (f decfloat(34) default -1.5e300, i int128 default -170141183460469231731687303715884105727)", "ok"),
    # numeric literals DSQL keeps as text until the engine converts them (core_6294, core_6342)
    ("int128-negative", "create domain c_i1 as numeric(20,2) default -9999999999999999991", "ok"),
    ("int128-positive", "create table c16 (x int128 default 9999999999999999991, y numeric(20,2) default 9999999999999999991.5)", "ok"),
    ("int128-domain-min", "create domain c_i2 as int128 default -9223372036854775807", "ok"),
    ("decimal-literal", "create table c17 (d decfloat(16) default 1234567890.123456789, n numeric(18,4) default -0.1234)", "ok"),
    ("int128-too-big", "create table t10 (x numeric(20,2) default 9999999999999999999999999999999999999)", RANGE),
    ("double-too-big-for-float", "create table t11 (f float default 1e300)", RANGE),
    ("double", "create table c14 (d double precision default -1.5e300, f float default 2.5)", "ok"),
    ("domain-ok", "create domain c_d date default 'TOMORROW'", "ok"),
    ("domain-column-ok", "create table c15 (d d_date default '2021-03-04')", "ok"),
    ("alter-column-ok", "alter table host alter d set default '2022-05-06'", "ok"),
    ("alter-domain-ok", "alter domain d_date set default 'NOW'", "ok"),
    ("procedure-param-ok", "create procedure c_p (a date = '2020-01-01', b int = -5) as begin end", "ok"),
    ("function-param-ok", "create function c_f (a int = '7') returns int as begin return a; end", "ok"),
    # review g1: literals DSQL holds as text are converted to a number first, as the engine does
    ("long-fraction", "create table c18 (n numeric(9,2) default 0.333333333333333333333, m numeric(9,2) default -0.333333333333333333333)", "ok"),
    ("long-fraction-int", "create table c19 (i int default 1.0000000000000000000001, j int default 1.00000000000000000000000001e0)", "ok"),
    ("mantissa-exponent", "create table c20 (b bigint default 12345678901234567890e-5)", "ok"),
    ("mantissa-exponent-param", "create procedure c_p2 (a bigint = 12345678901234567890e-5) returns (r bigint) as begin r = a; suspend; end", "ok"),
    # charset NONE: master's insert stores 1.50; with UTF8 it fails "expected length 5, actual 17",
    # and the check then refuses the DDL with that error (measured on Linux debug builds, 2026-12-17)
    ("double-into-varchar", "create table c21 (v varchar(5) default 1.5e0)", "ok"),
    # review g2/g3: ALTER TABLE checks a default after all its clauses, against the column's final type
    ("default-then-type", "alter table host2 alter v set default 'xx', alter v type varchar(2)", "ok"),
    ("default-alone-too-long", "alter table host2 alter w set default 'xx'", TRUNCATION),
    # review g3: ALTER TABLE checks each new default once all its clauses are done, on the final type
    ("add-then-type", "alter table host3 add c varchar(1) default 'xx', alter c type varchar(2)", "ok"),
    ("default-then-drop-column", "alter table host3 alter w set default 'xx', drop w", "ok"),
    ("default-replaced", "alter table host3 alter x set default 'xx', alter x set default 'x'", "ok"),
    ("default-then-drop-default", "alter table host3 alter y set default 'xx', alter y drop default", "ok"),
    ("default-then-type-date", "alter table host3 alter d set default '', alter d type date", CONVERSION),
    ("default-then-type-smallint", "alter table host3 alter s set default 99999, alter s type smallint", RANGE),
    ("default-then-rename", "alter table host3 alter r set default 'xx', alter r to r2", TRUNCATION),
    # review g4: an array column's default isn't checked against its element type (master's insert
    # fails "Unsupported conversion to target type ARRAY" for any default)
    ("array-create", "create table c22 (a int[3] default 'x', b varchar(1)[3] default 'xx')", "ok"),
    ("array-add", "alter table c22 add arr int[3] default 'x'", "ok"),
    # and the error is the one the insert raises
    ("int128-overflow", "create table t12 (x int128 default 170141183460469231731687303715884105728)", "error: Decimal float invalid operation"),
    ("hex-bigint-overflow", "create table t13 (x bigint default 0xFFFFFFFFFFFFFFFF)", "error: Integer overflow"),
    ("double-too-long", "create table t14 (x varchar(18) default 1.00000000000000000000e0)", "error: expected length 18, actual 22"),
]

# the defaults that were accepted must still work when used
USE = [
    ("use-defaults", "insert into c3 default values returning d", "2020-01-31"),
    ("use-numeric", "insert into c7 default values returning n", "1.23"),
    ("use-int", "insert into c8 default values returning i", "12"),
    ("use-char", "insert into c9 default values returning c", "abc"),
    ("use-smallint", "insert into c6 default values returning s", "-32768"),
    ("use-domain", "insert into c15 default values returning d", "2021-03-04"),
    ("use-procedure", "execute procedure c_p", None),
    ("use-function", "select c_f() from rdb$database", "7"),
    ("use-int128", "insert into c16 default values returning y", "9999999999999999991.50"),
    ("use-long-fraction", "insert into c18 default values returning n", "0.33"),
    ("use-long-fraction-neg", "insert into c18 default values returning m", "-0.33"),
    ("use-long-fraction-int", "insert into c19 default values returning i", "1"),
    ("use-mantissa-exponent", "insert into c20 default values returning b", "123456789012346"),
    ("use-mantissa-param", "select r from c_p2", "123456789012346"),
    ("use-default-then-type", "insert into host2 (id) values (1) returning v", "xx"),
    ("use-add-then-type", "insert into host3 (id) values (1) returning c", "xx"),
    ("use-default-replaced", "insert into host3 (id) values (2) returning x", "x"),
]


def run(con, sql):
    try:
        cur = con.cursor()
        cur.execute(sql)
        row = cur.fetchone() if cur.description else None
        con.commit()
        return "ok" if row is None else str(row[0]).strip()
    except Exception as e:
        con.rollback()
        return "error: " + " | ".join(line.strip() for line in str(e).splitlines() if line.strip())


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        con = create_database(str(Path(work) / "d.fdb"), user="SYSDBA")
        for sql in SETUP:
            con.execute_immediate(sql)
            con.commit()
        for name, sql, want in DDL + USE:
            got = run(con, sql)
            if want is None:
                ok = got == "ok"
            elif want.startswith("error:"):
                ok = got.startswith("error:") and want[len("error: "):] in got
            else:
                ok = got == want or (want == "ok" and not got.startswith("error:"))
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  {name:<22} {got:.100}" + ("" if ok else f"   (expected {want})"))
        con.drop_database()
    total = len(DDL) + len(USE)
    print(f"{total - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
