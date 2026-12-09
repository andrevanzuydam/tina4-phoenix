create table t (id integer, v varchar(20), n numeric(10,2), dt date, ts timestamp with time zone);
insert into t values (1, 'abc', 2.5, date '2026-12-09', timestamp '2026-12-09 10:00:00 UTC');
commit;
set list on;
set term ^;
execute block returns (r integer) as begin for execute statement ('select id from t where cast(case when 1 = 1 then :a else :a end as varchar(10)) = ''1'' and id = :a') (a := 1) into r do suspend; end^
execute block returns (r integer) as begin for execute statement ('select id from t where cast(case when 1 = 1 then :a else :b end as integer) = 1 and v = :a and dt = :b') (a := '1', b := date '2026-12-09') into r do suspend; end^
execute block returns (r integer) as begin for execute statement ('select id from t where cast(iif(1 = 1, :a, :a) as varchar(10)) = ''x'' or n = :a') (a := 2.5) into r do suspend; end^
set term ;^
