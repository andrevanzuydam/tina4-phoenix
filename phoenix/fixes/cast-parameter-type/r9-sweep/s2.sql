create domain d_nn integer not null;
create table t (id integer, v varchar(20));
insert into t values (1, 'a');
commit;
set list on;
set term ^;
execute block returns (r varchar(30)) as begin execute statement ('select cast(iif(1=1, ?, ?) as char(5)) || ''|'' from t') ('ab', 'x') into r; suspend; end^
execute block returns (r boolean) as begin execute statement ('select cast(iif(1=1, ?, ?) as boolean) from t') ('true', false) into r; suspend; end^
execute block returns (r varchar(60)) as begin execute statement ('select cast(cast(iif(1=1, ?, ?) as timestamp with time zone) as varchar(60)) from t') ('2020-01-02 10:00 America/Sao_Paulo', null) into r; suspend; end^
execute block returns (r int128) as begin execute statement ('select cast(iif(1=1, ?, ?) as int128) from t') ('170141183460469231731687303715884105727', 1) into r; suspend; end^
execute block returns (r decfloat(34)) as begin execute statement ('select cast(iif(1=1, ?, ?) as decfloat(34)) from t') ('1.234567890123456789012345678901234', 1) into r; suspend; end^
execute block returns (r numeric(10,2)) as begin execute statement ('select cast(case id when 1 then ? else ? end as numeric(10,2)) from t') (1.005, 2) into r; suspend; end^
execute block returns (r integer) as begin execute statement ('select cast(iif(1=1, ?, ?) as d_nn) from t') (null, 1) into r; suspend; end^
execute block returns (r integer) as begin execute statement ('select cast(? as d_nn) from t') (null) into r; suspend; end^
execute block returns (r varchar(20)) as begin execute statement ('select cast(iif(1=1, ?, ?) as varchar(5)) from t') ('toolongvalue', 'x') into r; suspend; end^
execute block returns (r varchar(20)) as begin execute statement ('select cast(? as varchar(5)) from t') ('toolongvalue') into r; suspend; end^
execute block returns (r integer) as begin execute statement ('select id from t where v = cast(case when 1 = 1 then ? else ? end as varchar(255))') ('a', 'b') into r; suspend; end^
execute block returns (r blob sub_type text) as begin execute statement ('select cast(iif(1=1, ?, ?) as blob sub_type text) from t') ('blobval', 'x') into r; suspend; end^
set term ;^
