"""Index lookups whose key is a rounded search value: INT64/INT128 keys (NUMERIC(18,x), NUMERIC(38,x),
BIGINT) and double keys (SMALLINT, INTEGER, NUMERIC(<=9,x), DOUBLE PRECISION, FLOAT).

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
create table rdd (v double precision); create index rdd_v on rdd (v);
create table iw (v numeric(9,2)); create index iw_v on iw (v);
create table bo (b integer, a integer); create index bo_ba on bo (b, a);
create table cl (b integer, a numeric(18,1)); create index cl_ba on cl (b, a);
create table cd (b integer, a numeric(18,1)); create descending index cd_ba on cd (b, a);
create table ch (b integer, a numeric(38,1)); create index ch_ba on ch (b, a);
create table lj (x numeric(18,2), y numeric(18,2));
create table rds (v smallint); create index rds_v on rds (v);
create table s41 (v numeric(4,1)); create index s41_v on s41 (v);
create table ov (v numeric(18,1)); create index ov_v on ov (v);
create table cp2 (v numeric(18,1)); create index cp2_v on cp2 (v) where v > 0.05;
create table jx (s varchar(10), n numeric(18,3));
create table co (x numeric(18,4)); create table ct (v numeric(18,2)); create index ct_v on ct (v);
create table ra (v numeric(18,1)); create index ra_v on ra (v);
create table rad (v numeric(18,1)); create descending index rad_v on rad (v);
create table ra128 (v numeric(38,1)); create index ra128_v on ra128 (v);
create table rab (a numeric(18,1), b integer); create index rab_ab on rab (a, b);
create table lim (v numeric(18,1)); create index lim_v on lim (v);
create table emp (v numeric(18,1)); create index emp_v on emp (v);
create table empb (v bigint); create index empb_v on empb (v);
create table t4 (id integer, v numeric(18,1)); create index t4_v on t4 (v);
create table ic (a integer, v numeric(18,1)); create index ic_av on ic (a, v);
create table icl (b integer, a numeric(18,1)); create descending index icl_ba on icl (b, a);
create table icl128 (b integer, a numeric(38,1)); create descending index icl128_ba on icl128 (b, a);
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
insert into dbl values (0); insert into dbl values (1); insert into dbl values (0.1);
insert into jn values (0.01);
insert into ov values (922337203685477580.7); insert into ov values (-922337203685477580.8); insert into ov values (0);
insert into cp2 values (0); insert into cp2 values (0.1); insert into cp2 values (1);
insert into jx values ('0.01', 0.001);
insert into s41 values (0); insert into s41 values (1);
insert into iw values (0); insert into iw values (1); insert into iw values (0.001);
insert into cl values (1, 0.5); insert into cl values (2, 0.5); insert into cl values (1, 0.0);
insert into cd select b, a from cl; insert into ch select b, a from cl; insert into ch values (2, 0.0);
insert into lj values (0.96, 0.98); insert into lj values (0.01, 0.02); insert into lj values (0.96, 1.04);
insert into bo values (1, 1); insert into bo values (3, 1); insert into bo values (2, 1);
insert into ct values (0.10); insert into ct values (0.20); insert into ct values (0.30);
insert into co select v + 0.0001 from ct;
set term ^;
execute block as declare i integer = 0; begin
  insert into rdi values (0); insert into rdb values (0); insert into rdn values (0);
  insert into rdd values (0); insert into rds values (0);
  while (i < 100) do begin
    insert into rdi values (1); insert into rdb values (1); insert into rdn values (1);
    insert into rdd values (1); insert into rds values (1); i = i + 1;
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
insert into t4 values (1, 0); insert into t4 values (2, 1); insert into t4 values (3, 0.5); insert into t4 values (4, null);
insert into ic values (1, 0); insert into ic values (2, 0); insert into ic values (3, 0);
insert into icl values (3, 0); insert into icl values (3, 1);
insert into icl128 values (2, 0); insert into icl128 values (2, 1);
commit;
alter table iw alter v type numeric(18,2);
commit;
insert into lim values (922337203685.4); insert into lim values (922337203685.5); insert into lim values (0);
create table zb (v bigint); create index zb_v on zb (v);
create table zbd (v bigint); create descending index zbd_v on zbd (v);
create table z18 (v numeric(18,0)); create index z18_v on z18 (v);
create table zbc (b integer, v bigint); create index zbc_bv on zbc (b, v);
create table zb1 (v bigint); create index zb1_v on zb1 (v);
create table zs (v smallint); create index zs_v on zs (v);
create table zi (v integer); create descending index zi_v on zi (v);
create table z42 (v numeric(4,2)); create index z42_v on z42 (v);
create table z42d (v numeric(4,2)); create descending index z42d_v on z42d (v);
create table z92 (v numeric(9,2)); create index z92_v on z92 (v);
create table z38 (w numeric(38,38));
create table z380 (v numeric(38,0)); create index z380_v on z380 (v);
create table bl2 (v bigint); create index bl2_v on bl2 (v);
create table bk (v bigint); create index bk_v on bk (v);
create table bmin (v bigint); create index bmin_v on bmin (v);
commit;
insert into zb values (4); insert into zb values (5); insert into zb values (6);
insert into zbd select v from zb; insert into z18 select v from zb; insert into zs select v from zb; insert into zi select v from zb;
insert into zbc select 1, v from zb; insert into zbc select 2, v from zb;
insert into zb1 values (-1); insert into zb1 values (0); insert into zb1 values (1);
insert into z42 values (-0.08); insert into z42 values (-0.07); insert into z42 values (-0.06);
insert into z42d select v from z42; insert into z92 select v from z42;
insert into z38 values (0.5); insert into z38 values (-0.5);
insert into z380 values (-1); insert into z380 values (0); insert into z380 values (1);
insert into bl2 values (922337203685477580); insert into bl2 values (5);
insert into bmin values (0); insert into bmin values (-9223372036854775808);
insert into bk values (92233720368547757); insert into bk values (92233720368547758); insert into bk values (92233720368547759); insert into bk values (922337203685477580); insert into bk values (922337203685477581); insert into bk values (5); insert into bk values (-5); insert into bk values (9223372036854775807);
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
    ("double-decfloat-lt", "select count(*) from dbl where v < cast(1.0000000000000000000001 as decfloat(34))", "3"),
    ("double-decfloat-gt", "select count(*) from dbl where v > cast(0.9999999999999999999999 as decfloat(34))", "1"),
    # several outer rows rounding different ways in one join: the bounds are decided per lookup
    ("join-mixed-rounding", "select count(*) from (select cast(0.01 as numeric(18,2)) x from rdb$database union all select 0.06 from rdb$database union all select 1.00 from rdb$database union all select null from rdb$database) o join c1 on c1.v < o.x", "3"),
    ("value-left", "select count(*) from c1 where 0.01 > v", "1"),
    ("value-left-desc", "select count(*) from c2 where 0.999 < v", "1"),
    ("psql-double", "execute block returns (n integer) as declare x double precision = 0.01; begin select count(*) from c1 where v < :x into n; suspend; end", "1"),
    ("psql-numeric", "execute block returns (n integer) as declare x numeric(18,3) = 0.001; begin select count(*) from c1 where v < :x into n; suspend; end", "1"),
    ("psql-varchar", "execute block returns (n integer) as declare x varchar(10) = '0.96'; begin select count(*) from c1 where v > :x into n; suspend; end", "1"),
    ("or-ranges", "select count(*) from c1 where v < 0.01 or v > 0.96", "2"),
    ("join-numeric", "select count(*) from jn join c1 on c1.v < jn.x", "1"),
    # exact values at a finer scale: the key is the value, the bound stays exclusive
    ("exact-bound-lt", "select count(*) from c1 where v < 0.00", "0"),
    ("exact-bound-gt", "select count(*) from c1 where v > 1.00", "0"),
    ("exact-bound-desc", "select count(*) from c2 where v < 0.000", "0"),
    ("exact-bound-int128", "select count(*) from h1 where v > 1.00", "0"),
    # double keys: a value that converts exactly keeps its bound, the boolean has the last word
    ("double-key-text-filtered", "select count(*) from rdi where v < '1'", "1"),
    ("double-key-decfloat-filtered", "select count(*) from rdi where v > cast(1 as decfloat(16))", "0"),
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
    # near the INT64 limit the key is the value rounded up; whether it's inside the range can't
    # be compared without overflowing, so its rows are read and raise what the natural plan
    # raises (issue 567; master's index plan skipped them and gave 2, the right count, by luck)
    ("limit-rounded-away", "select count(*) from lim where v < 922337203685.4775807", "contains: numeric value is out of range"),
    # review r10: double keys are checked against the column value with that key too, so a
    # value that converts exactly keeps its bound excluded, one rounded onto 1 doesn't
    ("reads-integer-text", READS.format(t="rdi", w="v < '1'"), "1"),
    ("reads-integer-rounded", READS.format(t="rdi", w="v < 1.00000000000000000001"), "101"),
    ("reads-integer-decfloat-exact", READS.format(t="rdi", w="v < cast(1 as decfloat(16))"), "1"),
    # review r7: a finer value that converts exactly keeps its bound excluded
    ("reads-integer-numeric", READS.format(t="rdi", w="v < cast(1 as numeric(18,2))"), "1"),
    ("reads-integer-numeric-5", READS.format(t="rdi", w="v < cast(1 as numeric(18,5))"), "1"),
    ("reads-integer-numeric-6", READS.format(t="rdi", w="v < cast(1 as numeric(18,6))"), "1"),
    # review r11: a DOUBLE column's key is the column value - only a DECFLOAT value rounded
    # into the range includes it - and SMALLINT keys are checked like INTEGER ones
    ("reads-double-decfloat-exact", READS.format(t="rdd", w="v < cast(1 as decfloat(16))"), "1"),
    ("reads-double-decfloat-rounded", READS.format(t="rdd", w="v < cast(1.0000000000000000000001 as decfloat(34))"), "101"),
    ("reads-double-exact-finer", READS.format(t="rdd", w="v < 1.00000000000000000001"), "1"),
    ("reads-smallint-text", READS.format(t="rds", w="v < '1'"), "1"),
    ("reads-smallint-rounded", READS.format(t="rds", w="v < 1.00000000000000000001"), "101"),
    ("numeric-4-1-finer", "select count(*) from s41 where v > 0.9999999999999999999", "1"),
    ("smallint-finer", "select count(*) from rds where v < 1.00000000000000000001", "101"),
    # review r12: double keys under DECFLOAT traps and with an underflowing DECFLOAT, an index
    # on a column widened by ALTER, OR of equalities before a rounded INTEGER segment
    ("traps-integer-decfloat", "set decfloat traps to inexact^\nselect count(*) from ix where v < cast(1.0000000000000000000001 as decfloat(34))", "2"),
    ("traps-double-decfloat", "set decfloat traps to inexact^\nselect count(*) from dbl where v < cast(1.0000000000000000000001 as decfloat(34))", "3"),
    ("integer-decfloat-underflow", "select count(*) from ix where v > cast(-1e-400 as decfloat(34))", "2"),
    ("altered-column-lt", "select count(*) from iw where v < 0.001", "2"),
    ("altered-column-gt", "select count(*) from iw where v > 0.999", "1"),
    ("or-compound-double-key", "select count(*) from bo where a < 1.00000000000000000001 and (b = 1 or b = 3)", "2"),
    # review r13: strict bounds through an OR (the copied index scratch lost the column scale;
    # the copy keeps it now, so equalities through an OR find their rows too); a LEFT JOIN decides
    # NULL-extension on the rechecked rows; underflow under traps; a binary literal
    ("or-strict-text", "select count(*) from cl where a < '0.4' and (b = 1 or b = 2)", "1"),
    ("or-strict-double", "select count(*) from cl where a < cast(0.4 as double precision) and (b = 1 or b = 2)", "1"),
    ("or-equal-text", "select count(*) from cl where a = '0.5' and (b = 1 or b = 2)", "2"),
    ("or-equal-double", "select count(*) from cl where a = cast(0.5 as double precision) and (b = 1 or b = 2)", "2"),
    ("or-equal-swapped", "select count(*) from cl where a = '0.5' and (b = 2 or b = 1)", "2"),
    ("or-equal-desc", "select count(*) from cd where a = '0.5' and (b = 1 or b = 2)", "2"),
    ("or-int128-finer", "select count(*) from ch where a < 0.51 and (b = 1 or b = 2)", "4"),
    ("or-in-list", "select count(*) from cl where (b = 1 or b = 2) and a in (cast(0.5 as double precision), 0.7)", "2"),
    ("or-equal-in-control", "select count(*) from cl where a = '0.5' and b in (1, 2)", "2"),
    ("left-join-two-sided", "select count(c1.v) from lj left join c1 on c1.v > lj.x and c1.v < lj.y", "1"),
    ("left-join-upper", "select count(c1.v) from lj left join c1 on c1.v < lj.y", "4"),
    ("traps-underflow", "set decfloat traps to underflow^\nselect count(*) from c1 where v < cast(1e-6000 as decfloat(34))", "1"),
    ("binary-literal", "select count(*) from c1 where v < x'302E3031'", "1"),
    ("pk-double", "select count(*) from pk where id > cast(1.5 as double precision)", "1"),
    ("pk-double-lt", "select count(*) from pk where id < cast(1.5 as double precision)", "1"),
    ("sort-over-bitmap", "select first 1 v from c1 where v < 0.01 order by v desc", "0.0"),
    # review r5: a text value the key conversion takes but the comparison doesn't (hex),
    # on empty tables, as master answers; more paths master got wrong
    ("hex-text-gt", "select count(*) from emp where v > '0x10'", "0"),
    ("hex-text-lt", "select count(*) from empb where v < '0xFF'", "0"),
    ("min-max", "select max(v) from t4 where v < 0.51", "0.5"),
    ("exists-correlated", "select count(*) from t4 where exists (select * from t4 x where x.v < t4.v + 0.01 and x.id <> t4.id)", "2"),
    ("self-join", "select count(*) from t4 a join t4 b on b.v > a.v - 0.01 and b.v < a.v + 0.01", "3"),
    ("in-list-first-segment", "select count(*) from ic where a in (1, 2, 3) and v < 0.01", "3"),
    ("in-list-later-item", "select count(*) from icl where b in (1, 2, 3) and a < 0.01", "1"),
    ("decfloat-round-ceiling", "set decfloat round ceiling^\nselect count(*) from c1 where v > cast(0.96 as decfloat(16))", "1"),
    ("n92-decfloat", "select count(*) from n92 where v > cast(0.9999999999999999999999 as decfloat(34))", "1"),
    # review r6: two strict bounds rounded onto one key, one side included and one not;
    # a pure navigational plan; an INT128 range after an IN list on a descending index
    ("two-bounds-one-key-in", "select count(*) from c1 where v > 0.96 and v < 1.04", "1"),
    ("two-bounds-one-key-out", "select count(*) from c1 where v > 0.96 and v < 0.98", "0"),
    ("two-bounds-desc", "select count(*) from c2 where v > 0.996 and v < 1.004", "1"),
    ("navigational", "select v from c1 where v < 0.01 plan (c1 order c1_v) order by v", "0.0"),
    ("in-list-int128-desc", "select count(*) from icl128 where b in (1, 2) and a > 0.96", "1"),
    # review r9: text that stays text (PSQL variables) on INT128 keys - a text literal there
    # becomes a number at prepare - other text forms, a FLOAT value, DECFLOAT traps on text,
    # DECFLOAT specials, and a two-sided correlated EXISTS
    ("psql-text-int128", "execute block returns (n integer) as declare a varchar(20) = '0.01'; begin select count(*) from h1 where v < :a into n; suspend; end", "1"),
    ("psql-text-int128-desc", "execute block returns (n integer) as declare a varchar(20) = '0.999'; begin select count(*) from h2 where v > :a into n; suspend; end", "1"),
    ("psql-text-int128-0", "execute block returns (n integer) as declare a varchar(20) = '0.4'; begin select count(*) from h0 where v < :a into n; suspend; end", "1"),
    ("text-exponent", "select count(*) from c1 where v > '9.6e-1'", "1"),
    ("text-signed", "select count(*) from c1 where v > '+0.96'", "1"),
    ("text-utf8", "select count(*) from c1 where v < _utf8 '0.01'", "1"),
    ("text-octets", "select count(*) from c1 where v < cast('0.01' as varchar(10) character set octets)", "1"),
    ("float-value", "select count(*) from c1 where v > cast(0.96 as float)", "1"),
    ("int128-double", "select count(*) from h1 where v > cast(0.96 as double precision)", "1"),
    ("traps-all-text", "set decfloat traps to division_by_zero, inexact, invalid_operation, overflow, underflow^\nselect count(*) from c1 where v > '0.96'", "1"),
    ("decfloat-infinity", "select count(*) from c1 where v < cast('Infinity' as decfloat(16))", "2"),
    ("decfloat-minus-infinity", "select count(*) from c1 where v > cast('-Infinity' as decfloat(16))", "2"),
    ("exists-two-sided", "select count(*) from co where exists (select * from ct where ct.v < co.x and ct.v > co.x - 0.01)", "3"),
    # INT128 values finer than scale -18 against 64-bit keys of scale-0 columns (BIGINT,
    # NUMERIC(18,0)): the key was made at the value's scale and clamped to MIN/MAX
    ("int128-fine-bigint-eq", "select count(*) from zb where v = cast(5 as numeric(38,25))", "1"),
    ("int128-fine-bigint-lt", "select count(*) from zb where v < cast(5 as numeric(38,25))", "1"),
    ("int128-fine-bigint-le", "select count(*) from zb where v <= cast(5 as numeric(38,25))", "2"),
    ("int128-fine-bigint-ge", "select count(*) from zb where v >= cast(5 as numeric(38,25))", "2"),
    ("int128-fine-bigint-gt-rounded", "select count(*) from zb where v > cast(4.9999999999999999999999999 as numeric(38,25))", "2"),
    ("int128-fine-bigint-lt-rounded", "select count(*) from zb where v < cast(5.0000000000000000000000001 as numeric(38,25))", "2"),
    ("int128-fine-bigint-desc-le", "select count(*) from zbd where v <= cast(5 as numeric(38,25))", "2"),
    ("int128-fine-numeric18-0-eq", "select count(*) from z18 where v = cast(5 as numeric(38,25))", "1"),
    ("int128-fine-bigint-compound", "select count(*) from zbc where b = 1 and v <= cast(5 as numeric(38,25))", "2"),
    ("int128-fine-bigint-in", "select count(*) from zb where v in (cast(5 as numeric(38,25)), cast(6 as numeric(38,25)))", "2"),
    ("int128-38-38-bigint-eq", "select count(*) from zb1 where v = cast(1 as numeric(38,38))", "1"),
    ("int128-38-38-bigint-or", "select count(*) from zb1 where v < cast(-0.5 as numeric(38,38)) or v > cast(0.5 as numeric(38,38))", "2"),
    ("int128-38-38-bigint-join", "select count(*) from z38 join zb1 on zb1.v < z38.w", "3"),
    # INT128 values at a fine scale against double keys of exact columns: the value's double
    # wasn't the column value's double
    ("int128-fine-smallint-eq", "select count(*) from zs where v = cast(5 as numeric(38,25))", "1"),
    ("int128-fine-integer-desc-le", "select count(*) from zi where v <= cast(5 as numeric(38,25))", "2"),
    ("int128-38-38-numeric4-eq", "select count(*) from z42 where v = cast(-0.07 as numeric(38,38))", "1"),
    ("int128-38-38-numeric4-ge", "select count(*) from z42 where v >= cast(-0.07 as numeric(38,38))", "2"),
    ("int128-38-38-numeric4-le", "select count(*) from z42 where v <= cast(-0.07 as numeric(38,38))", "2"),
    ("int128-38-38-numeric4-desc-ge", "select count(*) from z42d where v >= cast(-0.07 as numeric(38,38))", "2"),
    ("int128-fine-numeric9-eq", "select count(*) from z92 where v = cast(-0.07 as numeric(38,25))", "1"),
    ("int128-fine-numeric9-gt-rounded", "select count(*) from z92 where v > cast(-0.0700000000000000000000001 as numeric(38,25))", "2"),
    ("int128-fine-numeric9-lt-rounded", "select count(*) from z92 where v < cast(-0.0699999999999999999999999 as numeric(38,25))", "2"),
    ("int128-38-38-numeric38-0-eq", "select count(*) from z380 where v = cast(1 as numeric(38,38))", "1"),
    ("int128-38-38-numeric38-0-lt", "select count(*) from z380 where v < cast(0.99999999999999999999999999999999999999 as numeric(38,38))", "2"),
    ("int128-38-digits-traps", "set decfloat traps to division_by_zero, inexact, invalid_operation, overflow, underflow^\nselect count(*) from z42 where v >= cast(-0.07000000000000000000000000000000000001 as numeric(38,38))", "2"),
    # a scale-0 column keys a finer value at the value's own scale while it fits, as master did:
    # an equality that can't match reads no key; only a value that overflows there goes to scale 0
    ("reads-bigint-half", READS.format(t="rdb", w="v = 0.5"), "0"),
    # too fine for a 64-bit key at its own scale: keyed at scale 0, so the rounded key's rows are
    # read and the boolean drops them (master clamped it to MAX_SINT64 and read none - and missed
    # "v = cast(1 as numeric(38,38))" that way)
    ("reads-bigint-int128-half", READS.format(t="rdb", w="v = cast(0.5 as numeric(38,20))"), "100"),
    ("int128-38-38-bigint-lt-half", "select count(*) from rdb where v < cast(0.5 as numeric(38,38))", "1"),
    ("int128-38-38-numeric38-0-gt-overflow", "select count(*) from z380 where v > cast(0.6 as numeric(38,38)) and v < 1", "0"),
    # review r19: past scale -18 an INT64 key is made at scale 0 (make_int64_key() can't
    # normalise it), and so is a whole number, which near the INT64 limit got another key
    ("int128-38-38-bigint-zero", "select count(*) from zb1 where v = cast(0 as numeric(38,38))", "1"),
    ("int128-38-19-bigint-ge-tiny", "select count(*) from zb1 where v >= cast(0.0000000000000000001 as numeric(38,19))", "1"),
    ("int128-38-38-bigint-lt-tiny", "select count(*) from zb1 where v < cast(-0.000000000000000000005 as numeric(38,38))", "1"),
    ("bigint-limit-whole-eq", "select count(*) from bl2 where v = 922337203685477580.0", "1"),
    ("bigint-limit-whole-between", "select count(*) from bl2 where v between 922337203685477580.0 and 922337203685477581.0", "1"),
    # review r20: a fraction whose integer at its own scale is in make_int64_key()'s top range
    # is keyed at scale 0 too, and a value beyond the key at any scale clamps at scale 0
    ("bigint-top-range-fraction", "select count(*) from bk where v > cast(92233720368547758.05 as numeric(38,2))", "4"),
    ("bigint-top-range-half", "select count(*) from bk where v > cast(922337203685477580.5 as numeric(38,1))", "2"),
    ("bigint-beyond-lt", "select count(*) from bk where v < cast(99999999999999999999.5 as numeric(38,1))", "8"),
    ("bigint-beyond-le", "select count(*) from bk where v <= cast(99999999999999999999.5 as numeric(38,1))", "8"),
    # review r21: an INT128 value at its minimum (only an expression reaches it) mustn't overflow
    ("bigint-int128-min", "select count(*) from bmin where v > cast(-8507059173023461586584365185794205286.4 as numeric(38,1)) * 2", "2"),
    # an INT128 value on a double-keyed column keeps its own double unless that crosses the
    # nearest column value's: an equality that can't match reads no key
    ("reads-integer-int128-half", READS.format(t="rdi", w="v = cast(0.5 as numeric(38,4))"), "0"),
    ("reads-integer-int128-fine", READS.format(t="rdi", w="v = cast(0.07 as numeric(38,38))"), "0"),
    # controls: NUMERIC(18,x) values and NUMERIC(38,10) were right already
    ("int64-value-bigint-eq", "select count(*) from zb where v = cast(5 as numeric(18,10))", "1"),
    ("int128-10-numeric4-ge", "select count(*) from z42 where v >= cast(-0.07 as numeric(38,10))", "2"),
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
