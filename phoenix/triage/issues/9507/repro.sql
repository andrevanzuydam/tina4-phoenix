set list on;
create global temporary table t (a integer, b integer) on commit preserve rows;
create index ia on t (a);
create index ib on t (b);
create table p (a integer, b integer);
create index pa on p (a);
create index pb on p (b);
commit;
set term ^;
execute block as declare i integer = 0; begin while (i < 100000) do begin insert into t (a, b) values (mod(:i, 2), :i); insert into p (a, b) values (mod(:i, 2), :i); i = i + 1; end end^
set term ;^
commit;
set statistics index ib;
set statistics index pb;
commit;
select trim(rdb$index_name) as idx, rdb$statistics from rdb$indices where rdb$index_name in ('IB', 'PB') order by 1;
set plan on;
select count(*) as gtt_count from t where a = 1 and b = 503;
select count(*) as perm_count from p where a = 1 and b = 503;
