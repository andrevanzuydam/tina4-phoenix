-- #9280, Vlad's question: does a second attachment with another time zone break an
-- expression index, with no parallel workers at all? One row is stored by each attachment.
set time zone 'UTC';
create table t (id integer, ts timestamp with time zone);
create index t_local on t computed by (cast(ts as timestamp));
commit;
insert into t values (1, timestamp '2026-01-01 12:00:00 UTC');
commit;

-- a second attachment, another time zone, inserts the same instant
connect '/tmp/red.fdb' user SYSDBA;
set time zone '+02:00';
insert into t values (2, timestamp '2026-01-01 12:00:00 UTC');
commit;

-- a third attachment, back in UTC, asks for both rows
connect '/tmp/red.fdb' user SYSDBA;
set time zone 'UTC';
set plan on;
select count(*) as through_index from t where cast(ts as timestamp) = timestamp '2026-01-01 12:00:00';
select count(*) as natural_scan from t where cast(ts as timestamp) = timestamp '2026-01-01 12:00:00' plan (t natural);
set plan off;
