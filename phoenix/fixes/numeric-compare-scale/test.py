"""Tests for comparing exact numerics of different scales (issue 567).

    python3 phoenix/fixes/numeric-compare-scale/test.py <engine root>

isql, embedded in the engine tree given (the reporter's path is plain SQL). One isql run
per case against a database set up once. The exit code is the number of failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if not k.startswith("FIREBIRD") and k != "ISC_PASSWORD"}
ENV.update(FIREBIRD=str(ROOT), ISC_USER="SYSDBA")
ISQL = str(ROOT / "bin/isql")
OVERFLOW = "error: numeric value is out of range"

SETUP = """
create domain invalid_domain as numeric(16,5) default 0
  check (value between -99999999999999.99 and +99999999999999.99);
create table test_table (test_col invalid_domain);
create table t (n numeric(16,5), m numeric(18,2));
create index t_n on t (n);
create table a (n numeric(18,5));
create table b (m numeric(18,2));
create table si (s smallint);
create table sn (s numeric(4,2));
create table li (i integer);
create table ln (i numeric(9,2));
create table i0 (v integer);
create table b4 (v numeric(18,4));
create table s1 (v numeric(4,1));
create table nk (id integer, n numeric(18,5));
create table mk (id integer, m numeric(18,2));
create table bmin (b bigint);
create table chk (n numeric(16,5) check (n < 99999999999999.99));
create table pix (n numeric(18,5));
create index pix_n on pix (n) where n < 99999999999999.99;
create domain d38 as numeric(38,5) check (value between -99999999999999999999999999999999999.99
  and 99999999999999999999999999999999999.99);
create table t38 (v d38);
create table edge (b bigint, n numeric(18,1));
create table i9 (v numeric(9,9));
create table b0 (v numeric(18,0));
create table b18 (v numeric(18,18));
create table e128 (b numeric(38,0), n numeric(38,1));
create table mt (id integer, n numeric(18,5));
create table vc (v varchar(30));
create table h2 (v numeric(38,2));
create table j1 (v numeric(9,2));
create table j2 (v numeric(9,2));
create table h (h numeric(38,0));
create table hs (h numeric(18,2));
commit;
insert into t values (1, 99999999999999.99);
insert into a values (1);
insert into a values (1.5);
insert into b values (99999999999999.99);
insert into b values (1);
insert into b values (1.50);
insert into si values (32767);
insert into si values (1);
insert into sn values (1.00);
insert into li values (2147483647);
insert into li values (2);
insert into ln values (2);
insert into i0 values (2);
insert into b4 values (2);
insert into s1 values (2);
insert into nk values (1, 1);
insert into nk values (2, null);
insert into mk values (1, 1);
insert into mk values (2, null);
insert into mk values (3, 99999999999999.99);
insert into bmin values (-9223372036854775808);
insert into bmin values (9223372036854775807);
insert into edge values (922337203685477580, 922337203685477580.0);
insert into edge values (922337203685477581, 922337203685477580.7);
insert into edge values (-922337203685477580, -922337203685477580.8);
insert into edge values (-922337203685477581, -922337203685477580.8);
insert into i9 values (0.000000002);
insert into b0 values (9223372036854775807);
insert into b0 values (0);
insert into b18 values (0);
insert into e128 values (17014118346046923173168730371588410572, 17014118346046923173168730371588410572.0);
insert into e128 values (17014118346046923173168730371588410573, 17014118346046923173168730371588410572.7);
insert into e128 values (-17014118346046923173168730371588410572, -17014118346046923173168730371588410572.0);
insert into e128 values (-17014118346046923173168730371588410573, -17014118346046923173168730371588410572.7);
insert into mt values (1, 1);
insert into vc values ('1');
insert into vc values ('99999999999999.99');
insert into h2 values (1);
insert into h values (10000000000000000000000000000000000000);
insert into hs values (1.5);
commit;
"""

# name, sql, expected first value (or "error: ...")
CASES = [
    # issue 567 itself
    ("567-insert", "insert into test_table values (1.00) returning test_col", "1.00000"),
    # the comparison behind it, both ways round and both signs
    ("between", "select 1 from rdb$database where cast(1 as numeric(16,5)) "
     "between -99999999999999.99 and 99999999999999.99", "1"),
    ("lt", "select 1 from rdb$database where cast(1 as numeric(16,5)) < 99999999999999.99", "1"),
    ("gt-flipped", "select 1 from rdb$database where 99999999999999.99 > cast(1 as numeric(16,5))", "1"),
    ("negative", "select 1 from rdb$database where cast(-1 as numeric(18,5)) > -99999999999999.99", "1"),
    ("not-lt", "select count(*) from rdb$database where cast(1 as numeric(16,5)) > 99999999999999.99", "0"),
    ("columns", "select 1 from rdb$database where cast(1 as numeric(18,5)) < cast(99999999999999.99 as numeric(18,2))", "1"),
    ("columns-flipped", "select 1 from rdb$database where cast(99999999999999.99 as numeric(18,2)) > cast(1 as numeric(18,5))", "1"),
    ("integer-vs-scaled", "select 1 from rdb$database where cast(9223372036854775807 as bigint) > cast(1.5 as numeric(18,4))", "1"),
    ("equal-across-scales", "select 1 from rdb$database where cast(2 as numeric(18,0)) = cast(2.00000 as numeric(18,5))", "1"),
    # stored columns, with and without an index on the left side
    ("table", "select m from t where n < m", "99999999999999.99"),
    ("indexed", "select n from t where n < 99999999999999.99", "1.00000"),
    ("nested-loop-join", "select count(*) from a join b on a.n < b.m", "3"),
    ("in-list", "select count(*) from a where a.n in (1, 99999999999999.99)", "1"),
    # review r1, should-fix 1: equi-joins become hash joins, whose keys are cast to a common type
    ("hash-join", "select count(*) from a join b on a.n = b.m", "2"),
    ("hash-join-distinct", "select count(*) from a join b on a.n is not distinct from b.m", "2"),
    ("in-subquery", "select count(*) from a where a.n in (select m from b)", "2"),
    ("exists", "select count(*) from a where exists (select * from b where b.m = a.n)", "2"),
    ("any", "select count(*) from a where a.n = any (select m from b)", "2"),
    ("not-exists", "select count(*) from a where not exists (select * from b where b.m = a.n)", "0"),
    ("left-join", "select count(*) from b left join a on a.n = b.m", "3"),
    ("hash-join-smallint", "select count(*) from si join sn on si.s = sn.s", "1"),
    ("hash-join-integer", "select count(*) from li join ln on li.i = ln.i", "1"),
    # review r2: the same paths, more shapes
    ("hash-join-plan", "select count(*) from a join b on a.n = b.m plan hash (a natural, b natural)", "2"),
    ("hash-null-keys", "select count(*) from nk join mk on nk.n = mk.m", "1"),
    ("hash-null-distinct", "select count(*) from nk join mk on nk.n is not distinct from mk.m", "2"),
    ("full-join-null", "select count(*) from nk full join mk on nk.n = mk.m", "4"),
    ("numeric-vs-string", "select 1 from rdb$database where cast(1 as numeric(18,5)) < '99999999999999.99'", "1"),
    ("bigint-max-vs-18-18", "select count(*) from bmin where b > cast(0.5 as numeric(18,18))", "1"),
    ("bigint-min-vs-18-18", "select count(*) from bmin where b < cast(-0.999999999999999999 as numeric(18,18))", "1"),
    ("bigint-vs-18-1", "select count(*) from bmin where b < cast(-1.5 as numeric(18,1))", "1"),
    ("psql-if", "execute block returns (r integer) as declare x numeric(18,5) = 1; "
     "declare y numeric(18,2) = 99999999999999.99; begin r = iif(x < y, 1, 0); suspend; end", "1"),
    ("table-check", "insert into chk values (1) returning n", "1.00000"),
    ("partial-index", "insert into pix values (2) returning n", "2.00000"),
    # review r3: the edges of the 64-bit range while rescaling, both signs, both orders
    ("edge-equal", "select count(*) from edge where b = n", "1"),
    ("edge-greater", "select count(*) from edge where b > n", "2"),
    ("edge-less", "select count(*) from edge where b < n", "1"),
    ("edge-flipped", "select count(*) from edge where n > b", "1"),
    ("edge-hash", "select count(*) from edge e1 join edge e2 on e1.b = e2.n", "1"),
    ("integer-vs-9-9-hash", "select count(*) from li join i9 on li.i = i9.v", "0"),
    ("18-0-vs-18-18-hash", "select count(*) from b0 join b18 on b0.v = b18.v", "1"),
    # review r3: INT128 has the same root cause in its own branch of the comparison
    ("int128-domain", "insert into t38 values (1) returning v", "1.00000"),
    ("int128-compare", "select count(*) from h where h < 0.15", "0"),
    ("int128-vs-int64", "select 1 from rdb$database where cast(1 as numeric(18,5)) < "
     "99999999999999999999999999999999999.99", "1"),
    ("int64-vs-int128-product", "select 1 from rdb$database where cast(9223372036854775807 as bigint) > "
     "cast(0.5 as numeric(18,18)) * cast(0.5 as numeric(18,18))", "1"),
    ("int128-negative", "select 1 from rdb$database where cast(-1e37 as numeric(38,0)) < cast(-0.5 as numeric(18,10))", "1"),
    # review r4: the edges of the 128-bit range, and statement types that compare
    ("int128-edge-equal", "select count(*) from e128 where b = n", "2"),
    ("int128-edge-greater", "select count(*) from e128 where b > n", "1"),
    ("int128-edge-less", "select count(*) from e128 where b < n", "1"),
    ("merge", "merge into mt t using (select m from mk where id = 3) s on t.n = s.m "
     "when not matched then insert values (20, 2) returning t.id", "20"),
    ("minvalue", "select minvalue(cast(1 as numeric(18,5)), cast(99999999999999.99 as numeric(18,2))) "
     "from rdb$database", "1.00000"),
    ("all-subquery", "select count(*) from a where a.n < all (select m from b where m > 1.5)", "2"),
    # review r5: a FOR range loop and text on the left compare the same way
    ("psql-for-range", "execute block returns (r integer) as declare i integer; declare n integer = 0; "
     "declare top numeric(18,2) = 3; begin for i = cast(1 as numeric(18,5)) to top do n = n + 1; r = n; suspend; end",
     "3"),
    ("text-on-left", "select 1 from rdb$database where '99999999999999.99' > cast(1 as numeric(18,5))", "1"),
    ("key-integer-vs-9-2", "set explain on^\nselect count(*) from li join ln on li.i = ln.i",
     "contains: total key length: 8)"),
    # review r6 (blocker): a three-way equi-join keeps master's single hash join
    ("three-way-plan", "set plan on^\nselect count(*) from li join j1 on li.i = j1.v join j2 on j1.v = j2.v",
     'contains: PLAN HASH ("PUBLIC"."LI" NATURAL, "PUBLIC"."J2" NATURAL, "PUBLIC"."J1" NATURAL)'),
    # review r2: a key that can't overflow keeps its size, so working joins explain the same
    ("key-integer-vs-18-4", "set explain on^\nselect count(*) from i0 join b4 on i0.v = b4.v",
     "contains: total key length: 8)"),
    ("key-smallint-vs-9-2", "set explain on^\nselect count(*) from si join ln on si.s = ln.i",
     "contains: total key length: 4)"),
    # ...and one that can overflow is widened: SMALLINT 32767 doesn't fit NUMERIC(4,1)
    ("key-smallint-vs-4-1", "set explain on^\nselect count(*) from si join s1 on si.s = s1.v",
     "contains: total key length: 4)"),
    ("key-18-5-vs-18-2", "set explain on^\nselect count(*) from a join b on a.n = b.m",
     "contains: total key length: 16)"),
    # controls - must not change
    ("same-scale", "select 1 from rdb$database where cast(1 as numeric(18,2)) < 99999999999999.99", "1"),
    ("subtract-overflows", "select cast(99999999999999.99 as numeric(18,2)) - cast(1 as numeric(18,5)) from rdb$database",
     OVERFLOW),
    ("store-too-big", "insert into test_table values (99999999999999.99) returning test_col", OVERFLOW),
    ("same-scale-key", "set explain on^\nselect count(*) from i0 join li on i0.v = li.i",
     "contains: total key length: 4)"),
]

# Not covered by this fix, printed for the record and not counted: an INT128 hash-join key
# can't be widened, a string hash key is cast to the number's type, and an IN list's items
# are cast to one common type at prepare time
NOT_COVERED = [
    ("int128-join", "select count(*) from h join hs on h.h = hs.h"),
    ("int128-join-38-vs-38", "select count(*) from h join h2 on h.h = h2.v"),
    ("string-hash-key", "select count(*) from a join vc on a.n = vc.v"),
    ("in-list-common-type", "select count(*) from li where i in (2, 99999999999999, 0.00001)"),
]


def isql(db, sql):
    r = subprocess.run([ISQL, "-q", "-m", db], input=sql, capture_output=True, text=True, env=ENV)
    return r.stdout + r.stderr


def first_value(out):
    for line in out.splitlines():
        line = line.strip()
        if line.startswith("-") and "out of range" in line:
            return "error: " + line.lstrip("-")
    if "Statement failed" in out:
        return "error: " + " | ".join(l.strip() for l in out.splitlines() if l.strip())
    for line in out.splitlines():
        parts = line.split()
        if len(parts) >= 2 and parts[0] not in ("SQL>", "CON>"):
            return parts[-1]
    return None


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = str(Path(work) / "n.fdb")
        isql("", f"create database '{db}';\n")
        out = isql(db, SETUP)
        if "failed" in out.lower():
            print(out)
            return 99
        for name, sql, want in CASES:
            out = isql(db, f"set list on;\nset term ^;\n{sql}^\nset term ;^\nrollback;\n")
            if want.startswith("contains: "):
                ok = want[len("contains: "):] in out
                got = next((l.strip() for l in out.splitlines() if "key length" in l), first_value(out))
            else:
                got = first_value(out)
                ok = got == want
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  {name:<24} {got!s:.90}" + ("" if ok else f"   (expected {want})"))
        for name, sql in NOT_COVERED:
            got = first_value(isql(db, "set list on;\n" + sql + ";\n"))
            print(f"INFO  {name:<24} {got!s:.90}")
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
