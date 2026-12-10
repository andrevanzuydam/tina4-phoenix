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
create table cb (n numeric(18,5), x computed by (iif(n < 99999999999999.99, 1, 0)));
create table uoi (id integer, m numeric(18,2));
create table c1 (v numeric(18,1));
create index c1_v on c1 (v);
create table bx (v bigint);
create index bx_v on bx (v);
create table nx (v numeric(18,2));
create index nx_v on nx (v);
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
insert into cb (n) values (1);
insert into uoi values (1, 99999999999999.99);
insert into c1 values (0);
insert into c1 values (1);
insert into bx values (-922337203685477581);
insert into bx values (5);
insert into bx values (-9223372036854775808);
insert into nx values (-1000000000000.00);
insert into nx values (0);
insert into nx values (1000000000000.00);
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
    # review r1: subqueries and outer joins that don't run through a hash table
    ("not-exists", "select count(*) from a where not exists (select * from b where b.m = a.n)", "0"),
    ("left-join", "select count(*) from b left join a on a.n = b.m", "3"),
    # review r2: more shapes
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
    # The hash-join keys are left as they are (review r6: widening them changed the plan of
    # three-way joins that work on master), so plans and key lengths are master's
    # (a plan check only: the statement itself overflows on both, LI holds 2147483647)
    ("three-way-plan", "set plan on^\nselect count(*) from li join j1 on li.i = j1.v join j2 on j1.v = j2.v",
     'contains: PLAN HASH ("PUBLIC"."LI" NATURAL, "PUBLIC"."J2" NATURAL, "PUBLIC"."J1" NATURAL)'),
    ("key-integer-vs-9-2", "set explain on^\nselect count(*) from li join ln on li.i = ln.i",
     "contains: total key length: 4)"),
    ("key-integer-vs-18-4", "set explain on^\nselect count(*) from i0 join b4 on i0.v = b4.v",
     "contains: total key length: 8)"),
    ("key-smallint-vs-9-2", "set explain on^\nselect count(*) from si join ln on si.s = ln.i",
     "contains: total key length: 4)"),
    ("key-smallint-vs-4-1", "set explain on^\nselect count(*) from si join s1 on si.s = s1.v",
     "contains: total key length: 2)"),
    ("key-18-5-vs-18-2", "set explain on^\nselect count(*) from a join b on a.n = b.m",
     "contains: total key length: 8)"),
    # review r1 of the split: more statements that compare, each red on master
    ("simple-case", "select case cast(1 as numeric(18,5)) when 99999999999999.99 then 'a' else 'b' end "
     "from rdb$database", "b"),
    ("decode", "select decode(cast(1 as numeric(18,5)), 99999999999999.99, 'big', 1, 'one') from rdb$database", "one"),
    ("nullif", "select nullif(cast(1 as numeric(18,5)), 99999999999999.99) from rdb$database", "1.00000"),
    ("is-distinct", "select count(*) from rdb$database where cast(1 as numeric(18,5)) is distinct from "
     "99999999999999.99", "1"),
    ("is-not-distinct", "select count(*) from rdb$database where cast(1 as numeric(18,5)) is not distinct from "
     "99999999999999.99", "0"),
    ("computed-by", "select x from cb", "1"),
    ("update-or-insert", "update or insert into uoi (id, m) values (7, cast(1 as numeric(18,5))) matching (m) "
     "returning id", "7"),
    ("int128-scale-54", "select 1 from rdb$database where cast(0.00000000000000001 as numeric(18,18)) "
     "* cast(0.00000000000000001 as numeric(18,18)) * cast(0.00000000000000001 as numeric(18,18)) < 1", "1"),
    # the comparison now has an answer, so a handler that caught its overflow doesn't run
    ("psql-when", "execute block returns (r varchar(20)) as declare x numeric(18,5) = 1; "
     "declare y numeric(18,2) = 99999999999999.99; begin r = 'not less'; if (x < y) then r = 'less'; suspend; "
     "when sqlcode -802 do begin r = 'caught -802'; suspend; end end", "less"),
    # review r2 of the split: the ends of both ranges against fractions, and a string
    # with more places than INT64 can hold, which goes through the 128-bit branch
    ("int128-min-vs-fraction", "select 1 from rdb$database where cast(-170141183460469231731687303715884105728 "
     "as numeric(38,0)) < cast(-0.5 as numeric(18,1))", "1"),
    ("bigint-vs-40-places", "select 1 from rdb$database where cast(1 as bigint) > "
     "'0.0000000000000000000000000000000000000001'", "1"),
    ("bigint-min-equal", "select count(*) from bmin where b = cast(-922337203685477580.8 as numeric(18,1))", "0"),
    # review r2: index lookups round the search value to the column's scale, an older bug,
    # FirebirdSQL/firebird#9438, fixed by #9439. These expect the right counts (the natural
    # plans'), so they pass only with #9439 under this change; the split alone gives 0, 1, 1.
    ("index-key-rounding", "select count(*) from c1 where v < 0.01 plan (c1 index (c1_v))", "1"),
    ("index-key-rounding-edge", "select count(*) from bx where v < cast(-922337203685477580.8 as numeric(18,1)) "
     "plan (bx index (bx_v))", "1"),
    # review r3: no plan hint and ordinary values - the optimizer's own index plan; natural gives 2
    ("index-key-rounding-default-plan", "select count(*) from nx where v < 0.0000001", "2"),
    ("index-key-rounding-plan", "set planonly^\nselect count(*) from nx where v < 0.0000001",
     'contains: PLAN ("PUBLIC"."NX" INDEX ("PUBLIC"."NX_V"))'),
    ("index-key-rounding-default-plan-gt", "select count(*) from nx where v > -0.0000001", "2"),
    ("index-key-rounding-default-plan-le", "select count(*) from nx where v <= 0.0000001", "2"),
    # controls - must not change
    # INTEGER against NUMERIC(9,x) never overflowed, and now goes through the rescale too
    ("integer-vs-9-2", "select count(*) from li where i > cast(1.5 as numeric(9,2))", "2"),
    ("integer-vs-9-9", "select count(*) from li where i > cast(0.000000002 as numeric(9,9))", "2"),
    ("smallint-branch", "select count(*) from rdb$database where cast(32767 as smallint) > "
     "cast(327.67 as numeric(4,2))", "1"),
    ("same-scale", "select 1 from rdb$database where cast(1 as numeric(18,2)) < 99999999999999.99", "1"),
    ("subtract-overflows", "select cast(99999999999999.99 as numeric(18,2)) - cast(1 as numeric(18,5)) from rdb$database",
     OVERFLOW),
    ("store-too-big", "insert into test_table values (99999999999999.99) returning test_col", OVERFLOW),
    ("same-scale-key", "set explain on^\nselect count(*) from i0 join li on i0.v = li.i",
     "contains: total key length: 4)"),
]

# Not covered by this fix, printed for the record and not counted. A hash join casts both
# keys to one common type before it compares anything, so an equality join without an index
# (and IN / EXISTS / ANY subqueries the optimizer turns into a hash join) still overflows as
# on master: INT64, INT128 and string keys alike. That's a separate change. An IN list's
# items are cast to one common type at prepare time, also unchanged.
# The full branch fix/numeric-compare-scale (d88e95a53c) widened the keys and passed the
# first thirteen; it changed three-way join plans, so it was split off.
NOT_COVERED = [
    ("hash-join", "select count(*) from a join b on a.n = b.m"),
    ("hash-join-distinct", "select count(*) from a join b on a.n is not distinct from b.m"),
    ("in-subquery", "select count(*) from a where a.n in (select m from b)"),
    ("exists", "select count(*) from a where exists (select * from b where b.m = a.n)"),
    ("any", "select count(*) from a where a.n = any (select m from b)"),
    ("hash-join-smallint", "select count(*) from si join sn on si.s = sn.s"),
    ("hash-join-integer", "select count(*) from li join ln on li.i = ln.i"),
    ("hash-join-plan", "select count(*) from a join b on a.n = b.m plan hash (a natural, b natural)"),
    ("hash-null-keys", "select count(*) from nk join mk on nk.n = mk.m"),
    ("hash-null-distinct", "select count(*) from nk join mk on nk.n is not distinct from mk.m"),
    ("edge-hash", "select count(*) from edge e1 join edge e2 on e1.b = e2.n"),
    ("integer-vs-9-9-hash", "select count(*) from li join i9 on li.i = i9.v"),
    ("18-0-vs-18-18-hash", "select count(*) from b0 join b18 on b0.v = b18.v"),
    ("int128-join", "select count(*) from h join hs on h.h = hs.h"),
    ("int128-join-38-vs-38", "select count(*) from h join h2 on h.h = h2.v"),
    ("string-hash-key", "select count(*) from a join vc on a.n = vc.v"),
    ("in-list-common-type", "select count(*) from li where i in (2, 99999999999999, 0.00001)"),
    # review r1 of the split: an index lookup rounds the search value to the column's scale
    # before it compares (FirebirdSQL/firebird#9438). Through the index master gives 0 and
    # overflows, the split alone 0 and 1, the split on #9439 1 and 2 (counted above), as these.
    ("index-key-rounding-natural-c1", "select count(*) from c1 where v < 0.01 plan (c1 natural)"),
    ("index-key-rounding-natural-nx", "select count(*) from nx where v < 0.0000001 plan (nx natural)"),
    ("index-key-rounding-natural", "select count(*) from bx where v < cast(-922337203685477580.8 as numeric(18,1)) "
     "plan (bx natural)"),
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
