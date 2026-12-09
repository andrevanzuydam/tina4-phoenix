create table t (id integer, n numeric(10,2), v varchar(20), w varchar(10) character set win1252, dt date);
insert into t values (1, 2.50, 'abc', 'xyz', date '2026-12-09');
create table t2 (id integer primary key, v varchar(20));
insert into t2 values (1, 'one');
commit;
set list on;
set term ^;
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(decode(id, ?, ?, ''x'') as varchar(5)) from t') (1, 'ok') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(id = ?, ?, w) as varchar(20)) from t') (1, 'hit') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(1 = 1, ?, dt) as varchar(20)) from t') ('2026-01-02') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(coalesce(?, w) as varchar(20)) from t') (null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(id = 1, ?, null) as varchar(10)) from t') ('zz') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(id = 1, ?, null) as integer) from t') (5) into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select x from (select cast(iif(1 = 1, ?, v) as varchar(5)) x from t) where x = ?') ('abc', 'abc') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('update or insert into t2 (id, v) values (?, cast(iif(1 = 1, ?, ''q'') as varchar(5))) matching (id) returning old.v || ''>'' || new.v') (1, 'new') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(:p as integer) || :p from t') (p := '42') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(1 = 1, :a, :a) as integer) from t') (a := '7') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select id from t where cast(case when 1 = 1 then :a else :a end as varchar(10)) = ''1'' and id = :a') (a := 1) into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as varchar(3)) from t') ('abcdef', 'x') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(? as varchar(3)) from t') ('abcdef') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as numeric(10,2)) from t') (1.005, 2) into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(? as numeric(10,2)) from t') (1.005) into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case id when 1 then ? end as integer) from t') ('12') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(case when id = 1 then ? end as integer) from t') ('12') into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as date) from t') ('2026-12-31', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as boolean) from t') ('true', null) into r; suspend; end^
set term ;^
