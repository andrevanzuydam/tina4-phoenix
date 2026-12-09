create table t (id integer, v varchar(20), n numeric(10,2), dt date);
insert into t values (1, 'abc', 2.5, '2026-12-09');
commit;
set planonly;
set sqlda_display on;
select cast(case when 1 = 1 then ? else ? end as varchar(10)) from t;
select cast(case when 1 = 1 then ? else ? end as numeric(10,2)) from t;
select cast(case when 1 = 1 then ? else ? end as numeric(15,2)) from t;
select cast(case when 1 = 1 then ? else ? end as date) from t;
select cast(case when 1 = 1 then ? else ? end as timestamp) from t;
select cast(case when 1 = 1 then ? else ? end as bigint) from t;
select cast(? as numeric(15,2)) from t;
select cast(? as date) from t;
select id from t where n = cast(case when 1 = 1 then ? else ? end as numeric(15,2));
select cast(id as varchar(5)) from t where id = ?;
select cast(? + 1 as varchar(10)) from t;
select cast(n * ? as integer) from t;
select cast(case when 1 = 1 then ? else 1 end as varchar(5)) from t;
select cast(dt - ? as integer) from t;
select cast(case when 1 = 1 then null else ? end as integer) from t;
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as numeric(15,2)) from t') ('2.345', 1) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as date) from t') ('2026-01-02', null) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(n * ? as integer) from t') ('1.5') into r; suspend;
end^
set term ;^
