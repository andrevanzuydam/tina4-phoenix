create table t (id integer, v varchar(10), dt date);
insert into t values (12, 'abc', date '2026-12-09');
commit;
set planonly;
set sqlda_display on;
select cast(substring(iif(1 = 1, ?, ?) from 1 for 2) as integer) from t;
select id from t where id = substring(iif(1 = 1, ?, ?) from 1 for 2);
select cast(-iif(1 = 1, ?, ?) as varchar(5)) from t;
select cast(upper(iif(1 = 1, ?, ?)) as date) from t;
select id from t where dt = upper(iif(1 = 1, ?, ?));
select cast(iif(1 = 1, ?, ?) as date) - dt from t;
select cast(iif(1 = 1, ?, ?) as varchar(5)) from t where id = ?;
select cast(iif(1 = 1, ?, ?) as integer) from t where v = cast(iif(1 = 1, ?, ?) as varchar(5));
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(substring(iif(1 = 1, ?, ?) from 1 for 2) as integer) from t') (12345, 0) into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(upper(iif(1 = 1, ?, ?)) as date) from t') ('2026-12-31', null) into r; suspend; end^
set term ;^
