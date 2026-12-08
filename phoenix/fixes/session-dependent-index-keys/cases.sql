-- #9420: which index expressions and conditions CREATE INDEX refuses, and which it keeps.
create sequence s;
create table t (id integer, name varchar(20), txt varchar(30), ts timestamp with time zone,
  lts timestamp, d date, v decfloat(16), w decfloat(34), i64 bigint);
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
commit;
set echo off;
set list on;
select trim(rdb$index_name) as created from rdb$indices where rdb$relation_name = 'T' order by 1;
