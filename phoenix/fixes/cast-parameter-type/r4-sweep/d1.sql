create table t (id integer, n numeric(10,2), v varchar(20), d date);
insert into t values (1, 2.5, 'abc', '2026-12-09');
commit;
set planonly;
set sqlda_display on;
select cast(? as date) from t;
select cast(case when 1 = 1 then ? else ? end as date) from t;
select cast(case when 1 = 1 then ? else ? end as numeric(15,2)) from t;
select cast(iif(id = 1, ?, ?) as integer) / 2 from t;
select id from t where d = cast(case when 1 = 1 then ? else ? end as date);
select id from t where v = cast(case when 1 = 1 then ? else ? end as varchar(5));
select cast(? + 1 as varchar(10)) from t;
select cast(case when 1 = 1 then ? else 1 end as varchar(10)) from t;
select cast(case when 1 = 1 then ? end as integer) from t;
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as begin execute statement ('select cast(case when 1 = 1 then ? else ? end as numeric(15,2)) from t') ('2.345', 1) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(case when 1 = 1 then ? else ? end as date) from t') ('2026-01-02', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(? + 1 as varchar(10)) from t') ('2') into r; suspend; end^
set term ;^
