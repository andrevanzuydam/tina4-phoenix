create table t (id integer, v varchar(20));
insert into t values (1, 'a');
insert into t values (2, 'b');
commit;
set planonly;
set sqlda_display on;
select case when id = 1 then ? end from t;
select cast(case when 1 = 1 then case when id = 1 then ? end else ? end as integer) from t;
select cast(case when id < 5 then case when id = 1 then ? end else ? end as varchar(5)) || 'x' from t;
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as
begin
  for execute statement ('select cast(case when 1 = 1 then case when id = 1 then ? end else ? end as integer) from t order by id') ('5', 6) into r do suspend;
end^
execute block returns (r varchar(40)) as
begin
  for execute statement ('select cast(case when id < 5 then case when id = 1 then ? end else ? end as varchar(5)) || ''x'' from t order by id') ('abc', 'zz') into r do suspend;
end^
set term ;^
