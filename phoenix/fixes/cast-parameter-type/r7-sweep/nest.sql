create table t (id integer);
insert into t values (1);
commit;
set planonly;
set sqlda_display on;
select cast(case when id = 1 then (case when id = 1 then ? else null end) else ? end as integer) from t;
select cast(case when id = 1 then (case when id = 1 then ? end) else ? end as integer) from t;
select cast(iif(id = 1, iif(id = 1, ?, null), ?) as integer) from t;
select cast(case id when 1 then ? else null end as integer) from t;
select cast(case when id = 1 then (case id when 1 then ? else null end) else ? end as varchar(10)) from t;
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case when id = 1 then (case when id = 1 then ? else null end) else ? end as integer) from t') (12, 3) into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case when id = 1 then (case when id = 1 then ? end) else ? end as integer) from t') (12, 3) into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(id = 1, iif(id = 1, ?, null), ?) as integer) from t') (12, 3) into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(id = 1, iif(id = 1, ?, null), ?) as varchar(10)) from t') ('hello', 'x') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case id when 1 then ? else null end as integer) from t') (12) into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case when id = 1 then (case id when 1 then ? else null end) else ? end as varchar(10)) from t') ('hello', 'x') into r; suspend; end^
set term ;^
