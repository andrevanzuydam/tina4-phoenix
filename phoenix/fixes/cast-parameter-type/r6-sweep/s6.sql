create table t (id integer);
insert into t values (1);
commit;
set planonly;
set sqlda_display on;
select cast(? as date format 'YYYY-MM-DD') from t;
select cast(? as varchar(20) format 'YYYY') from t;
select cast(coalesce(?, ?) as integer) from t;
select cast((select max(?) from rdb$database) as integer) from t;
select id from t where id = coalesce(?, ?);
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(? as varchar(20) format ''YYYY'') from t') (timestamp '2026-01-02 00:00:00') into r; suspend; end^
set term ;^
