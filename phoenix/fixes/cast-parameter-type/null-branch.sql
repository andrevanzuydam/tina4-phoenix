create table t (id integer, v varchar(20));
insert into t values (1, 'abc');
commit;
set list on;
set term ^;
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case when 1 = 0 then null else ? end as varchar(20)) from t') ('abc') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case when 1 = 0 then ? else null end as varchar(20)) from t') ('abc') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  for execute statement ('select id from t where v = cast(case when 1 = 0 then null else ? end as varchar(20))') ('abc') into r do suspend; end^
execute block returns (r varchar(40)) as begin
  for execute statement ('select id from t where v = cast(case when 1 = 0 then ? else null end as varchar(20))') ('abc') into r do suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(1 = 0, null, ?) as varchar(20)) from t') ('abc') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case when 1 = 0 then null else ? end as integer) from t') ('77') into r; suspend; end^
set term ;^
set list off;
set planonly;
set sqlda_display on;
select cast(case when 1 = 0 then null else ? end as varchar(20)) from t;
select cast(case when 1 = 0 then ? else null end as varchar(20)) from t;
