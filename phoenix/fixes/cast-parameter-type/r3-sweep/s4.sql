create table t (id integer, v varchar(20));
insert into t values (1, 'abc');
commit;
set planonly;
set sqlda_display on;
select cast(case when 1 = 1 then :a else :b end as integer) from t;
select cast(iif(1 = 1, :a, :b) as varchar(5)) from t;
select id from t where v = cast(case when 1 = 1 then ? else null end as varchar(20));
select cast(coalesce(?, null) as integer) from t;
select cast(? as integer) from t where id = cast(case when 1 = 1 then null else ? end as integer);
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then null else ? end as integer) from t') ('7') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 0 then null else ? end as integer) from t') ('7') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select id from t where v = cast(case when 1 = 0 then null else ? end as varchar(20))') ('abc') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select id from t where v = case when 1 = 0 then null else ? end') ('abc') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then :a else :b end as integer) from t') (a := 1, b := 2) into r; suspend;
end^
set term ;^
