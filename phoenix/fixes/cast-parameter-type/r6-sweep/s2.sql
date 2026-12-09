create table t (id integer, v varchar(20), dt date, w varchar(10) character set win1252, u varchar(10) character set utf8);
insert into t values (1, 'abc', date '2026-12-09', 'é', 'Ü');
commit;
set list on;
set term ^;
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when ? then ? else ? end as integer) from t') (true, '7', 8) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case ? when 1 then ? else ? end as varchar(5)) from t') ('1', 12, 'x') into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then (case when 1 = 1 then ? else null end) else ? end as integer) from t') ('5', 6) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else (case when 1 = 1 then ? else null end) end as integer) from t') ('5', 6) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else (case when 1 = 1 then ? else null end) end as integer) from t') (null, null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(10) character set win1252) from t') ('é', 'x') into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(? as varchar(10) character set win1252) from t') ('é') into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select id from t where w = cast(case when 1 = 1 then ? else ? end as varchar(10) character set win1252)') ('é', 'x') into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select id from t where cast(case when 1 = 1 then ? else ? end as varchar(5)) like ?') ('abc', 'x', 'a%') into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else ? end as char(10) character set utf8) || ''|'' from t') ('Ü', 'x') into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else ? end as time with time zone) from t') ('10:00 +03:00', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else ? end as boolean) from t') ('true', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else ? end as decfloat(34)) from t') ('1.000000000000000000000000000001', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else ? end as int128) from t') ('170141183460469231731687303715884105727', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else ? end as numeric(18,4)) from t') (1.23456, null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else ? end as blob sub_type text) from t') ('hello', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else ? end as date) from t') ('2026-01-31', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select max(cast(case when 1 = 1 then ? else ? end as integer)) from t') (3, 4) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select x from (select cast(iif(id = 1, ?, ?) as integer) x from t) q') ('9', 1) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then :a else :a end as varchar(10)) || :a from t') (a := 5) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select id from t where cast(case when 1 = 1 then :a else :a end as varchar(10)) = ''1'' and id = :a') (a := 1) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(3)) from t') ('abcd', 'x') into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(? as varchar(3)) from t') ('abcd') into r; suspend; end^
set term ;^
