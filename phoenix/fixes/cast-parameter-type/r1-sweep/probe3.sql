create table t (id integer, v varchar(20), dt date, ts timestamp with time zone);
commit;
set planonly;
set sqlda_display on;
select id from t where cast(:b as integer) = 1 and dt = :b;
select id from t where cast(:a as integer) = 1 and ts = :a;
select id from t where cast(:a as varchar(10)) = 'x' and id = :a;
select id from t where dt = :b and cast(case when 1 = 1 then :b else :b end as integer) = 1;
