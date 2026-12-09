create domain dnn integer not null;
create table t (id integer, v varchar(20), c char(3));
insert into t values (1, 'abc', 'ab');
insert into t values (2, 'abd', 'cd');
commit;
set list on;
set term ^;
execute block returns (r varchar(40)) as begin for execute statement ('select id from t where v like cast(case when 1 = 1 then ? else ? end as varchar(5))') ('ab%', 'x') into r do suspend; end^
execute block returns (r varchar(40)) as begin for execute statement ('update or insert into t (id, v) values (?, cast(case when 1 = 1 then ? else ? end as varchar(5))) matching (id) returning v') (2, 'zz', 'yy') into r do suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select ''['' || cast(iif(1 = 1, ?, ?) as char(3)) || '']'' from rdb$database') ('a', 'b') into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(? as dnn) from rdb$database') (null) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(iif(1 = 1, ?, ?) as dnn) from rdb$database') (null, 1) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(iif(1 = 1, ?, ?) as dnn) from rdb$database') ('5', 1) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(iif(1 = 1, ?, ?) as boolean) from rdb$database') ('true', false) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(iif(1 = 1, ?, ?) as timestamp with time zone) from rdb$database') ('2026-12-09 10:00 America/Sao_Paulo', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(iif(1 = 1, ?, ?) as int128) * 2 from rdb$database') ('170141183460469231731687303715884105727', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(iif(1 = 1, ?, ?) as int128) from rdb$database') ('170141183460469231731687303715884105727', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(case when 1 = 1 then upper(?) else ? end as varchar(5)) from rdb$database') ('abc', null) into r; suspend; end^
set term ;^
