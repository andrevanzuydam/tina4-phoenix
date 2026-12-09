create table t (id integer, v varchar(20));
insert into t values (1, 'abc');
commit;
set list on;
set term ^;
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case when 1 = 0 then ? else case when 1 = 0 then null else ? end end as varchar(20)) from t') ('x', 'abc') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(1 = 0, ?, iif(1 = 0, null, ?)) as varchar(20)) from t') ('x', 'abc') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case when 1 = 0 then null when 1 = 0 then ? else ? end as varchar(20)) from t') ('x', 'abc') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(20)) from t') ('abc', 'x') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case when 1 = 0 then ? else (case when 1 = 1 then ? else ? end) end as integer) from t') ('1', '22', '3') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(decode(id, 2, ?, 3, null, ?) as varchar(20)) from t') ('x', 'abc') into r; suspend; end^
set term ;^
set list off;
set planonly;
set sqlda_display on;
select cast(case when 1 = 0 then ? else case when 1 = 0 then null else ? end end as varchar(20)) from t;
select cast(iif(1 = 0, ?, iif(1 = 0, null, ?)) as varchar(20)) from t;
select cast(case when 1 = 0 then null when 1 = 0 then ? else ? end as varchar(20)) from t;
select cast(decode(id, 2, ?, 3, null, ?) as varchar(20)) from t;
