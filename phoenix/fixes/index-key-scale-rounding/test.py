"""Index lookups on scaled INT64/INT128 columns that round the search value (index key).

    python3 phoenix/fixes/index-key-scale-rounding/test.py <engine root>

isql, embedded in the engine tree given. Every case is a count the natural plan gives; the
index plan has to give the same. One isql run per case against a database set up once.
The exit code is the number of failed cases.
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

SETUP = """
create table c1 (v numeric(18,1)); create index c1_v on c1 (v);
create table c2 (v numeric(18,2)); create descending index c2_v on c2 (v);
create table d4 (v decimal(18,4)); create index d4_v on d4 (v);
create table h1 (v numeric(38,1)); create index h1_v on h1 (v);
create table h2 (v numeric(38,2)); create descending index h2_v on h2 (v);
create table bg (v bigint); create index bg_v on bg (v);
create table h0 (v numeric(38,0)); create index h0_v on h0 (v);
create table ab (a numeric(18,1), b integer); create index ab_ab on ab (a, b);
create table ba (b integer, a numeric(18,1)); create index ba_ba on ba (b, a);
create table ix (v integer); create index ix_v on ix (v);
create table n92 (v numeric(9,2)); create index n92_v on n92 (v);
create table imax (v integer); create index imax_v on imax (v);
create table h0big (v numeric(38,0)); create index h0big_v on h0big (v);
create table pk (id bigint primary key);
create table src (c char(10), s varchar(10));
create table ce (v numeric(18,1)); create index ce_e on ce computed by (v * 1);
create table cp (v numeric(18,1)); create index cp_v on cp (v) where v >= 0;
create table bac (b integer, a numeric(18,1), c integer); create index bac_bac on bac (b, a, c);
create table dbl (v double precision); create index dbl_v on dbl (v);
create table jn (x numeric(18,4));
create table rdi (v integer); create index rdi_v on rdi (v);
create table rdb (v bigint); create index rdb_v on rdb (v);
create table rdn (v numeric(18,1)); create index rdn_v on rdn (v);
create table ov (v numeric(18,1)); create index ov_v on ov (v);
create table cp2 (v numeric(18,1)); create index cp2_v on cp2 (v) where v > 0.05;
create table jx (s varchar(10), n numeric(18,3));
create table ra (v numeric(18,1)); create index ra_v on ra (v);
create table rad (v numeric(18,1)); create descending index rad_v on rad (v);
create table ra128 (v numeric(38,1)); create index ra128_v on ra128 (v);
create table rab (a numeric(18,1), b integer); create index rab_ab on rab (a, b);
create table lim (v numeric(18,1)); create index lim_v on lim (v);
commit;
insert into c1 values (0); insert into c1 values (1);
insert into c2 values (0); insert into c2 values (1);
insert into d4 values (0); insert into d4 values (1);
insert into h1 values (0); insert into h1 values (1);
insert into h2 values (0); insert into h2 values (1);
insert into bg values (0); insert into bg values (1);
insert into h0 values (0); insert into h0 values (1);
insert into ab values (0, 1); insert into ab values (1, 1);
insert into ba values (1, 0); insert into ba values (1, 1);
insert into ix values (0); insert into ix values (1);
insert into n92 values (0); insert into n92 values (1);
insert into imax values (0); insert into imax values (2147483647);
insert into h0big values (0); insert into h0big values (12345678901234567890123456789012345678);
insert into pk values (1); insert into pk values (2);
insert into src values ('1', ' 1 ');
insert into ce values (0); insert into ce values (1);
insert into cp values (0); insert into cp values (1);
insert into bac values (1, 0, 1); insert into bac values (1, 1, 1);
insert into dbl values (0); insert into dbl values (1);
insert into jn values (0.01);
insert into ov values (922337203685477580.7); insert into ov values (-922337203685477580.8); insert into ov values (0);
insert into cp2 values (0); insert into cp2 values (0.1); insert into cp2 values (1);
insert into jx values ('0.01', 0.001);
set term ^;
execute block as declare i integer = 0; begin
  insert into rdi values (0); insert into rdb values (0); insert into rdn values (0);
  while (i < 100) do begin
    insert into rdi values (1); insert into rdb values (1); insert into rdn values (1); i = i + 1;
  end
  i = 0;
  while (i < 100) do begin
    insert into ra values (0.1); insert into ra values (0.9);
    insert into rad values (0.1); insert into rad values (0.9);
    insert into ra128 values (0.1); insert into ra128 values (0.9);
    insert into rab values (0.1, 5); i = i + 1;
  end
  insert into ra values (0); insert into ra values (1);
  insert into rad values (0); insert into rad values (1);
  insert into ra128 values (0); insert into ra128 values (1);
end^
set term ;^
insert into lim values (922337203685.4); insert into lim values (922337203685.5); insert into lim values (0);
commit;
"""

# index reads of one table in a fresh attachment, after one lookup
READS = ("execute block returns (n bigint) as declare c integer; begin n = 0; "
         "select count(*) from {t} where {w} into c; "
         "select r.mon$record_idx_reads from mon$table_stats t "
         "join mon$record_stats r on r.mon$stat_id = t.mon$record_stat_id "
         "where t.mon$stat_group = 1 and t.mon$table_name = upper('{t}') into n; suspend; end")

# name, sql, expected count (the natural plan's)
CASES = [
    # NUMERIC(18,1): 0.01 is keyed as 0.0, and "<" skips that key
    ("lt-finer", "select count(*) from c1 where v < 0.01", "1"),
    ("gt-finer", "select count(*) from c1 where v > 0.96", "1"),
    ("gt-negative", "select count(*) from c1 where v > -0.01", "2"),
    ("le-finer", "select count(*) from c1 where v <= 0.04", "1"),
    ("ge-finer", "select count(*) from c1 where v >= 0.96", "1"),
    ("eq-finer", "select count(*) from c1 where v = 0.04", "0"),
    ("between-finer", "select count(*) from c1 where v between 0.01 and 0.96", "0"),
    ("string", "select count(*) from c1 where v < '0.01'", "1"),
    ("double", "select count(*) from c1 where v < cast(0.01 as double precision)", "1"),
    ("decfloat", "select count(*) from c1 where v > cast(0.96 as decfloat(16))", "1"),
    ("plan-unchanged", "set plan on^\nselect count(*) from c1 where v < 0.01",
     'contains: PLAN ("PUBLIC"."C1" INDEX ("PUBLIC"."C1_V"))'),
    # descending, other scales, DECIMAL
    ("descending", "select count(*) from c2 where v < 0.001", "1"),
    ("descending-gt", "select count(*) from c2 where v > 0.999", "1"),
    ("decimal-18-4", "select count(*) from d4 where v < 0.00001", "1"),
    # INT128 keys
    ("int128-lt", "select count(*) from h1 where v < 0.01", "1"),
    ("int128-gt-desc", "select count(*) from h2 where v > 0.999", "1"),
    # scale 0: strings, doubles and DECFLOAT values are rounded to whole numbers
    ("bigint-string", "select count(*) from bg where v < '0.1'", "1"),
    ("bigint-double", "select count(*) from bg where v > cast(0.96 as double precision)", "1"),
    ("int128-0-decfloat", "select count(*) from h0 where v < cast(0.01 as decfloat(16))", "1"),
    # compound keys, the numeric first and last, and through an IN list
    ("compound-first", "select count(*) from ab where a < 0.01", "1"),
    ("compound-last", "select count(*) from ba where b = 1 and a < 0.01", "1"),
    ("compound-in-list", "select count(*) from ba where b in (1, 2) and a < 0.01", "1"),
    # more paths to the same bound: a middle segment, expression and partial indexes, a
    # two-sided range, ORDER with a bitmap, a join, an IN list on the rounded segment, DML
    ("compound-middle", "select count(*) from bac where b = 1 and a < 0.01", "1"),
    ("expression-index", "select count(*) from ce where v * 1 < 0.01", "1"),
    ("partial-index", "select count(*) from cp where v < 0.01 and v >= 0", "1"),
    ("two-sided", "select count(*) from c1 where v > -0.01 and v < 0.01", "1"),
    ("order-and-index", "select v from c1 where v > 0.96 plan (c1 order c1_v index (c1_v)) order by v", "1.0"),
    ("join-double", "select count(*) from c1 join (select cast(0.01 as double precision) x from rdb$database) j on c1.v < j.x", "1"),
    ("in-list-rounded", "select count(*) from ab where a in (0.04, 1) and b < 2", "1"),
    ("delete", "execute block returns (n integer) as begin delete from c1 where v < 0.01; n = row_count; suspend; end", "1"),
    # INTEGER and NUMERIC(9,2) are keyed as doubles, which round a value finer than a double holds
    ("integer-finer", "select count(*) from ix where v < cast(1.00000000000000001 as numeric(18,17))", "2"),
    ("integer-max-finer", "select count(*) from imax where v < 2147483647.0000000001", "2"),
    ("n92-finer-lt", "select count(*) from n92 where v < 1.0000000000000000000001", "2"),
    ("n92-finer-gt", "select count(*) from n92 where v > 0.9999999999999999999999", "1"),
    # review r1: lookups master answers that must keep answering - padded text and CHAR
    # values (text to DECFLOAT refuses blanks), and DECFLOAT traps on a 38-digit key
    ("char-eq", "select count(*) from c1 where v = cast('1' as char(10))", "1"),
    ("blank-string-lt", "select count(*) from c1 where v < ' 0.01 '", "1"),
    ("bigint-pk-blank", "select count(*) from pk where id = '1 '", "1"),
    ("char-join-pk", "select count(*) from src join pk on pk.id = src.c", "1"),
    ("varchar-join-pk", "select count(*) from src join pk on pk.id = src.s", "1"),
    ("traps-inexact-lt", "set decfloat traps to inexact^\nselect count(*) from h0big where v < 1.2345678901234567e37", "1"),
    ("traps-inexact-eq", "set decfloat traps to inexact^\nselect count(*) from h0big where v = 1.2345678901234567e37", "0"),
    # review r2: DOUBLE columns keyed from a DECFLOAT value, the value on the left, PSQL
    # variables, OR of two ranges, a join into a finer NUMERIC, and the included key filtered again
    ("double-decfloat-lt", "select count(*) from dbl where v < cast(1.0000000000000000000001 as decfloat(34))", "2"),
    ("double-decfloat-gt", "select count(*) from dbl where v > cast(0.9999999999999999999999 as decfloat(34))", "1"),
    ("value-left", "select count(*) from c1 where 0.01 > v", "1"),
    ("value-left-desc", "select count(*) from c2 where 0.999 < v", "1"),
    ("psql-double", "execute block returns (n integer) as declare x double precision = 0.01; begin select count(*) from c1 where v < :x into n; suspend; end", "1"),
    ("psql-numeric", "execute block returns (n integer) as declare x numeric(18,3) = 0.001; begin select count(*) from c1 where v < :x into n; suspend; end", "1"),
    ("psql-varchar", "execute block returns (n integer) as declare x varchar(10) = '0.96'; begin select count(*) from c1 where v > :x into n; suspend; end", "1"),
    ("or-ranges", "select count(*) from c1 where v < 0.01 or v > 0.96", "2"),
    ("join-numeric", "select count(*) from jn join c1 on c1.v < jn.x", "1"),
    ("bound-filtered-lt", "select count(*) from c1 where v < 0.00", "0"),
    ("bound-filtered-gt", "select count(*) from c1 where v > 1.00", "0"),
    ("bound-filtered-desc", "select count(*) from c2 where v < 0.000", "0"),
    ("bound-filtered-int128", "select count(*) from h1 where v > 1.00", "0"),
    # review r2: lookups that can't round keep excluding their bound - index reads, 101 rows
    # equal to the bound and one row below it
    ("reads-integer-double", READS.format(t="rdi", w="v < cast(1 as double precision)"), "1"),
    ("reads-integer-scaled", READS.format(t="rdi", w="v < 1.0"), "1"),
    ("reads-bigint-scaled", READS.format(t="rdb", w="v < 1.0"), "1"),
    ("reads-numeric-exact", READS.format(t="rdn", w="v < 1"), "1"),
    # review r3: rounding onto the INT64 limit without overflow, two strict bounds on one
    # segment, values whose type comes from an expression or a subquery
    ("limit-gt", "select count(*) from ov where v > 922337203685477580.65", "1"),
    ("limit-lt", "select count(*) from ov where v < -922337203685477580.75", "1"),
    ("partial-two-bounds", "select count(*) from cp2 where v > 0.05 and v > 0.06", "2"),
    ("iif-value", "select count(*) from c1 where v < iif(1 = 1, 0.01, 1)", "1"),
    ("coalesce-value", "select count(*) from c1 where v < coalesce(null, 0.01)", "1"),
    ("arith-value", "select count(*) from c1 where v < 0.001 * 10", "1"),
    ("subquery-varchar", "select count(*) from c1 where v < (select s from jx)", "1"),
    ("subquery-numeric", "select count(*) from c1 where v < (select n from jx)", "1"),
    # review r3: a value that converts exactly keeps excluding its bound on scaled keys
    ("reads-numeric-finer", READS.format(t="rdn", w="v < 1.00"), "1"),
    ("reads-numeric-text", READS.format(t="rdn", w="v < '1'"), "1"),
    ("reads-numeric-double", READS.format(t="rdn", w="v < cast(1 as double precision)"), "1"),
    ("reads-bigint-text", READS.format(t="rdb", w="v < '1'"), "1"),
    ("reads-bigint-double", READS.format(t="rdb", w="v < cast(1 as double precision)"), "1"),
    ("reads-bigint-decfloat", READS.format(t="rdb", w="v < cast(1 as decfloat(16))"), "1"),
    # review r4: a key rounded away from the range keeps its exclusion - 100 rows of 0.1 and 0.9
    # each, one of 0 and 1 - and so does a rounded equality on an earlier segment
    ("reads-away-lt", READS.format(t="ra", w="v < 0.06"), "1"),
    ("reads-away-gt", READS.format(t="ra", w="v > 0.94"), "1"),
    ("reads-away-desc", READS.format(t="rad", w="v < 0.06"), "1"),
    ("reads-away-int128", READS.format(t="ra128", w="v > 0.94"), "1"),
    ("reads-compound-equality", READS.format(t="rab", w="a = 0.05 and b < 5"), "0"),
    ("reads-toward-lt", READS.format(t="ra", w="v < 0.14"), "101"),
    # near the INT64 limit the value rounds up, away from "<": master's answer, no overflow
    ("limit-rounded-away", "select count(*) from lim where v < 922337203685.4775807", "2"),
    # double keys: text, DECFLOAT and finer BIGINT values are converted before the key exists,
    # so their bound is always included - the price of that, pinned
    ("reads-integer-text", READS.format(t="rdi", w="v < '1'"), "101"),
    ("reads-integer-numeric", READS.format(t="rdi", w="v < cast(1 as numeric(18,2))"), "101"),
    ("reads-integer-decfloat", READS.format(t="rdi", w="v < cast(1 as decfloat(16))"), "101"),
    # controls: values that convert exactly, and INTEGER keys (doubles)
    ("exact-lt", "select count(*) from c1 where v < 1", "1"),
    ("exact-gt", "select count(*) from c1 where v > 0.0", "1"),
    ("exact-finer-zeros", "select count(*) from c1 where v < 1.000", "1"),
    ("integer", "select count(*) from ix where v < 0.5", "1"),
]


def isql(db, sql):
    r = subprocess.run([ISQL, "-q", "-m", db], input=sql, capture_output=True, text=True, env=ENV)
    return r.stdout + r.stderr


def first_value(out):
    if "Statement failed" in out:
        return "error: " + " | ".join(l.strip() for l in out.splitlines() if l.strip())
    for line in out.splitlines():
        parts = line.split()
        if len(parts) >= 2 and parts[0] not in ("SQL>", "CON>", "PLAN"):
            return parts[-1]
    return None


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = str(Path(work) / "k.fdb")
        isql("", f"create database '{db}';\n")
        out = isql(db, SETUP)
        if "failed" in out.lower():
            print(out)
            return 99
        for name, sql, want in CASES:
            out = isql(db, f"set list on;\nset term ^;\n{sql}^\nset term ;^\nrollback;\n")
            if want.startswith("contains: "):
                ok = want[len("contains: "):] in out
                got = next((l.strip() for l in out.splitlines() if "PLAN" in l), first_value(out))
            else:
                got = first_value(out)
                ok = got == want
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  {name:<20} {got!s:.90}" + ("" if ok else f"   (expected {want})"))
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
