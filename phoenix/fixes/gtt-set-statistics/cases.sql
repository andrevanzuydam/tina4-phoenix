-- Issue 9507: SET STATISTICS on a global temporary table (GTT).
-- 1. PRESERVE ROWS with 100,000 rows in this connection: IB gets 1e-05, plan uses IB alone.
-- 2. DELETE ROWS, rows inserted in the same transaction as SET STATISTICS: -1 stays (5.0 doesn't measure it either).
-- 3. PRESERVE ROWS with no rows in this connection: -1 stays, no error.
-- 4. Permanent table control: 1e-05, plan uses PB alone.
create global temporary table t (a integer, b integer) on commit preserve rows;
create index ia on t (a);
create index ib on t (b);
create global temporary table d (a integer, b integer) on commit delete rows;
create index db on d (b);
create global temporary table e (b integer) on commit preserve rows;
create index eb on e (b);
create table p (a integer, b integer);
create index pa on p (a);
create index pb on p (b);
commit;
set term ^;
execute block as declare i integer = 0; begin while (i < 100000) do begin insert into t (a, b) values (mod(:i, 2), :i); insert into p (a, b) values (mod(:i, 2), :i); i = i + 1; end end^
set term ;^
commit;
set term ^;
execute block as declare i integer = 0; begin while (i < 1000) do begin insert into d (a, b) values (mod(:i, 2), :i); i = i + 1; end end^
set term ;^
set statistics index db;
set statistics index ib;
set statistics index eb;
set statistics index pb;
commit;
select trim(rdb$index_name) as idx, cast(rdb$statistics as numeric(18,8)) as stat from rdb$indices where rdb$index_name in ('IB', 'DB', 'EB', 'PB') order by 1;
set plan on;
select count(*) as gtt_count from t where a = 1 and b = 503;
select count(*) as perm_count from p where a = 1 and b = 503;
