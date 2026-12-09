create table t (id integer, v varchar(20));
insert into t values (1, 'a');
insert into t values (2, 'b');
commit;
set planonly;
set sqlda_display on;
select cast(case when 1 = 1 then case when id = 1 then ? end + 1 else ? end as integer) from t;
select cast(case when 1 = 1 then case when id = 1 then ? end || 'x' else ? end as varchar(10)) from t;
select cast(iif(id = 1, nullif(?, null), ?) as integer) from t;
select cast(iif(id = 1, coalesce(null, ?), ?) as integer) from t;
select cast(iif(id = 1, upper(case when id = 1 then ? end), ?) as varchar(5)) from t;
select cast(iif(id = 1, (select case when 1 = 0 then ? end from rdb$database), ?) as integer) from t;
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as
begin
  for execute statement ('select cast(iif(id = 1, upper(case when id = 1 then ? end), ?) as varchar(5)) from t order by id') ('abc', 'zz') into r do suspend;
end^
execute block returns (r varchar(40)) as
begin
  for execute statement ('select cast(iif(id = 1, (select case when 1 = 1 then ? end from rdb$database), ?) as integer) from t order by id') ('7', 8) into r do suspend;
end^
set term ;^
