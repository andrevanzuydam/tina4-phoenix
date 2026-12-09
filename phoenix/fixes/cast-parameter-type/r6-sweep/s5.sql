create table t (id integer, v varchar(20), dt date, n numeric(15,2));
insert into t values (1, 'abc', '2026-12-09', 2.5);
commit;
set planonly;
set sqlda_display on;
select cast(case when 1 = 1 then ? else ? end as date) from t;
select cast(case when 1 = 1 then ? else ? end as numeric(15,2)) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(5)) from t;
select cast(iif(id = 1, ?, ?) as double precision) from t;
select cast(case when 1 = 1 then ? else n end as varchar(20)) from t;
select cast(case when 1 = 1 then ? else dt end as varchar(30)) from t;
select cast(? as date) from t;
select cast(id / ? as varchar(20)) from t;
select cast(n * ? as integer) from t;
select id from t where dt = cast(case when 1 = 1 then ? else ? end as date);
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else ? end as date) from t') ('2026-01-02', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else ? end as numeric(15,2)) from t') ('1.005', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(id / ? as varchar(20)) from t') (3) into r; suspend; end^
set term ;^
