-- #9420: which index expressions and conditions CREATE INDEX refuses, and which it keeps.
create sequence s;
create table u (k integer, dd date, lts timestamp, uv decfloat(34));
set term ^;
create procedure p (x date) returns (y date) as begin y = x; suspend; end ^
create function fd (x date) returns int deterministic as begin return extract(day from x); end ^
create function fz (a timestamp with time zone, b timestamp) returns int deterministic as begin return 1; end ^
set term ;^
create table t (id integer, name varchar(20), txt varchar(30), ts timestamp with time zone,
  lts timestamp, d date, v decfloat(16), w decfloat(34), i64 bigint, dbl double precision,
  b blob sub_type text, tm time, ttz time with time zone, c_loc computed by (cast(ts as timestamp)));
commit;
set echo on;

-- refused: each one depends on the session
create index r01 on t computed by (cast(ts as timestamp));
create index r02 on t computed by (cast(ts as date));
create index r03 on t computed by (cast(lts as timestamp with time zone));
create index r04 on t computed by (cast(txt as timestamp with time zone));
create index r05 on t computed by (cast(v as integer));
create index r06 on t computed by (round(v));
create index r07 on t (d) where d <= current_date;
create index r08 on t (lts) where lts > localtimestamp;
create index r09 on t computed by (current_user || name);
create index r10 on t computed by (rdb$get_context('USER_SESSION', 'X'));
create index r11 on t computed by (gen_uuid());
create index r12 on t (ts) where ts > timestamp '2026-01-01 00:00:00';
create index r13 on t (ts) where ts > '2026-01-01 00:00:00';
create index r14 on t computed by (cast(w as decfloat(16)));
create index r15 on t computed by (cast(i64 as decfloat(16)));
-- found in review r1
create index r16 on t computed by (c_loc);
create index r17 on t computed by (extract(hour from ts at local));
create index r18 on t computed by (quantize(v, 1));
create index r19 on t (ts) where ts in ('2026-01-01 12:00:00', '2026-01-02 12:00:00');
create index r20 on t computed by (lts at time zone 'UTC');
create index r21 on t computed by (i64 + v);
create index r22 on t (v) where v = i64;
-- found in review r2
create index r23 on t computed by (v + 1);
create index r24 on t computed by (v / 3);
create index r25 on t computed by (sqrt(v));
create index r26 on t (id) where exists (select 1 from u where u.dd = current_date);
create index r27 on t (id) where d > (select max(cast(ts as date)) from u);
create index r28 on t computed by (decode(ts, '2026-01-01 12:00:00', 1, 0));
create index r29 on t computed by (case ts when '2026-01-01 12:00:00' then 1 else 0 end);
create index r30 on t computed by (maxvalue(ts, '2026-01-01 13:00:00'));
create index r31 on t computed by (cast(b as timestamp with time zone));
create index r32 on t (id) where ts in (select u.lts from u);
create index r33 on t computed by (upper(name)) where d <= current_date;
-- found in review r3
create index r34 on t (id) where id in (select row_number() over () from u where dd = current_date);
create index r35 on t (id) where d in (select y from p(current_date));
create index r36 on t (id) where name in (select x from unlist(current_user) as l(x));
create index r37 on t (id) where w = (select avg(uv) from u);
create index r38 on t computed by (greatest(ts, '2026-01-01 13:00:00'));
create index r39 on t computed by (decode(v, i64, 1, 0));
create index r40 on t computed by (mod(v, w));
create index r41 on t computed by (d + v);
create index r42 on t computed by (normalize_decfloat(i64));
-- a double has 17 digits: rounded into DECFLOAT(16), exact in DECFLOAT(34)
create index r43 on t (dbl) where dbl = v;
-- found in review r4
create index r44 on t computed by (extract(timezone_hour from lts));
create index r45 on t (id) where extract(timezone_minute from lts) = 0;
-- a TIME turned into a TIMESTAMP takes today's date
create index r46 on t computed by (cast(tm as timestamp));
create index r47 on t computed by (cast(ttz as timestamp with time zone));
-- a DECFLOAT used as a length, position or scale is rounded
create index r48 on t computed by (ascii_char(v));
create index r49 on t computed by (right(name, v));
create index r50 on t computed by (trunc(dbl, v));
create index r51 on t (id) where w = (select stddev_pop(uv) from u);
create index r52 on t (id) where w = (select percentile_cont(0.5) within group (order by uv) from u);
create index r53 on t (id) where id in (select sum(k) over (order by k
    rows between extract(day from current_date) preceding and current row) from u);
-- random padding, though flagged deterministic
create index r54 on t computed by (rsa_encrypt(name key txt));
-- a zone, or a missing year, in a literal compared with a type without a zone
create index r55 on t (lts) where lts > '2026-01-01 00:00:00 UTC';
-- (DSQL turns the literal into a fixed DATE at CREATE time - measured - so this one is kept as k30)
-- arguments converted to a routine's parameter type
create index r57 on t (id) where d in (select y from p(t.ts));
create index r58 on t computed by (fd(ts));
-- found in review r5
create index r59 on t (id) where id in (select lag(x.id, 1, x.v) over (order by x.id) from t x where x.v is null);
create index r60 on t (id) where id in (select lag(k, uv) over (order by k) from u);
create index r61 on t (id) where id in (select nth_value(k, uv) over (order by k) from u);
create index r62 on t (id) where id in (select count(*) over (order by uv range between 1 preceding and current row) from u);
-- a TIME compared with a TIMESTAMP becomes today's timestamp (measured)
create index r63 on t (id) where tm < lts;
create index r64 on t computed by (decode(tm, lts, 1, 0));
create index r65 on t (id) where id in (select lag(x.ts, 1, x.lts) over (order by x.id) from t x);
-- found in review r6: a DECFLOAT frame offset is rounded into a count or a number of days
create index r66 on t (id) where id in (select count(*) over (order by dd range between cast(1.5 as decfloat(16)) preceding and current row) from u);
create index r67 on t (id) where id in (select count(*) over (order by k rows between cast(1.5 as decfloat(16)) preceding and current row) from u);
-- found in review r7: a DECFLOAT row count, and UNLIST converting its text in the session
create index r68 on t (id) where id in (select first (cast(1.5 as decfloat(16))) k from u order by k);
create index r69 on t (id) where id in (select skip (cast(1.5 as decfloat(16))) k from u order by k);
create index r70 on t (ts) where ts in (select x from unlist('2026-01-01 10:00', ',' returning timestamp with time zone) as l(x));
create index r71 on t (v) where v in (select x from unlist('1.23456789012345678', ',' returning decfloat(16)) as l(x));
-- found in review r8: UNLIST reads any input as text
create index r72 on t (ts) where ts in (select x from unlist(cast('2026-01-01 10:00' as blob sub_type binary), ',' returning timestamp with time zone) as l(x));

-- kept: none of these depends on the session
create index k01 on t computed by (upper(name));
create index k02 on t computed by (extract(hour from ts));
create index k03 on t computed by (datediff(second from timestamp '1970-01-01 00:00:00 UTC' to ts));
create index k04 on t computed by (trunc(v));
create index k05 on t computed by (cast(ts as varchar(60)));
create index k06 on t computed by (ts + 1);
create index k07 on t (ts) where ts > timestamp '2026-01-01 00:00:00 UTC';
create index k08 on t computed by (cast(v as decfloat(34)));
create index k09 on t computed by (cast(d as timestamp));
create index k10 on t (name) where name starting with 'A';
create index k11 on t (ts) where ts like '2026%';
create index k12 on t computed by (extract(hour from ts at time zone 'UTC'));
create index k13 on t computed by (abs(v));
-- COALESCE of a zoned value and text returns VARCHAR, the same in every zone (measured)
create index k14 on t computed by (coalesce(ts, '2026-01-01 00:00:00'));
create index k15 on t computed by (ts || lts);
create index k16 on t computed by (trunc(w, 2));
create index k17 on t computed by (i64 + 1);
-- a subquery is allowed when nothing inside it depends on the session (as firebird-qa's test_all_cases_basic does)
create index k18 on t computed by (i64 * 2) where d = (select max(dd) from u);
create index k19 on t computed by (greatest(v, 1));
create index k20 on t (id) where id in (select row_number() over () from u where dd = date '2026-01-01');
create index k21 on t (id) where d in (select y from p(date '2026-01-01'));
create index k22 on t (dbl) where dbl = w;
create index k23 on t (i64) where i64 = w;
-- found in review r4
create index k24 on t computed by (extract(timezone_hour from ts));
create index k25 on t computed by (cast(v as varchar(50)));
create index k26 on t computed by (trunc(dbl, 2));
create index k27 on t (lts) where lts > '2026-01-01 00:00:00';
create index k28 on t (id) where w = (select max(uv) from u);
create index k29 on t (id) where d in (select y from p(t.d));
create index k30 on t (d) where d >= '1.1';
create index k31 on t computed by (fd(d));
-- found in review r5
create index k32 on t computed by (fz(ts, lts));
create index k33 on t computed by (cast(v as blob sub_type text));
create index k34 on t (id) where id in (select lag(k, 1, 0) over (order by k) from u);
create index k35 on t (id) where id in (select count(*) over (order by k range between 1 preceding and current row) from u);
-- found in review r6: with text in the list the result is text, no date is taken
create index k36 on t computed by (coalesce(tm, lts, ''));
-- found in review r7
create index k37 on t (id) where id in (select first 2 k from u order by k);
create index k38 on t (lts) where lts in (select x from unlist('2026-01-01 10:00', ',' returning timestamp) as l(x));
create index k39 on t (id) where id in (select x from unlist(cast(v as varchar(40)), ',' returning integer) as l(x));
commit;
set echo off;
set list on;
select trim(rdb$index_name) as created from rdb$indices where rdb$relation_name = 'T' order by 1;
set list off;
set echo on;

-- found in review r4: ALTER COLUMN and ALTER DOMAIN rebuild an index on a new meaning
create domain dm as integer;
create table t4 (id integer, n integer, n2 integer, m dm, ts timestamp with time zone, c computed by (extract(hour from ts)));
commit;
create index a1 on t4 computed by (n / 3);
create index a2 on t4 computed by (c);
create index a3 on t4 computed by (m / 3);
create index a4 on t4 computed by (n2 / 3);
commit;
-- each ALTER is refused
alter table t4 alter n type decfloat(16);
alter table t4 alter c computed by (extract(hour from cast(ts as timestamp)));
alter domain dm type decfloat(16);
commit;
-- kept: the meaning stays session-independent
alter table t4 alter n2 type bigint;
commit;
set echo off;
set list on;
select trim(rf.rdb$field_name) || ' ' || f.rdb$field_type as altered from rdb$relation_fields rf
  join rdb$fields f on f.rdb$field_name = rf.rdb$field_source
  where rf.rdb$relation_name = 'T4' and rf.rdb$field_name in ('N', 'N2', 'M') order by 1;
select trim(rf.rdb$field_name) || ' ' || cast(f.rdb$computed_source as varchar(80)) as computed from rdb$relation_fields rf
  join rdb$fields f on f.rdb$field_name = rf.rdb$field_source where rf.rdb$relation_name = 'T4' and rf.rdb$field_name = 'C';
