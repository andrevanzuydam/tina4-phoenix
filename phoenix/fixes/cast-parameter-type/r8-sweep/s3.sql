create table t (id integer, v varchar(20), dt date, n numeric(10,2));
create table t2 (id integer primary key, v varchar(20), n numeric(10,2));
insert into t values (1, 'abc', date '2026-12-09', 2.5);
insert into t2 values (1, 'a', 1);
commit;
set list on;
set term ^;
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as int128) from t') ('170141183460469231731687303715884105727', 0) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as decfloat(34)) from t') ('1.234567890123456789012345678901234', 0) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(iif(1 = 0, ?, ?) as boolean) from t') (true, false) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as timestamp with time zone) from t') ('2026-12-09 10:00:00 America/Sao_Paulo', null) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as blob sub_type text) from t') ('blobval', 'x') into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as varchar(10) character set octets) from t') ('ab', 'c') into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as numeric(5,2)) from t') ('1.005', 1) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as date) from t') ('2026-01-02', null) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(lower(iif(1 = 1, ?, ?)) as date) from t') ('2026-01-02', null) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select c from (select cast(iif(1 = 1, ?, ?) as integer) c from t) where c = ?') ('7', 0, 7) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  for execute statement ('select id from t rows cast(iif(1 = 1, ?, ?) as integer)') (1, 2) into r do suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('update or insert into t2 (id, v) values (?, cast(iif(1 = 1, ?, ?) as varchar(5))) matching (id) returning v') (1, 'upd', 'x') into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('update or insert into t2 (id, v, n) values (cast(iif(1 = 1, ?, ?) as integer), ?, ?) matching (id) returning cast(iif(1 = 1, ?, ?) as integer)') (5, 0, 'n', 1.5, 9, 0) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('merge into t2 using rdb$database on t2.id = ? when matched then update set n = cast(iif(1 = 1, ?, ?) as numeric(5,1)) returning n') (1, '3.14', 0) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as varchar(3)) from t') ('abcd', 'x') into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as integer) from t') ('abc', 1) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(case ? when 1 then ? else ? end as integer) from t') ('1', '10', 20) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  for execute statement ('select id from t where cast(iif(1 = 1, ?, ?) as varchar(10)) like ?') ('ab%', 'x', 'ab\%') into r do suspend; end^
set term ;^
