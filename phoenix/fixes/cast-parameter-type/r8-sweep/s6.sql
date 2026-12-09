create table t (id integer, v varchar(20));
insert into t values (1, 'abc');
commit;
set list on;
set term ^;
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(iif(1 = 1, :a, :b) as integer) from t') (a := '5', b := 2) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  for execute statement ('select id from t where cast(iif(1 = 1, :a, :a) as varchar(10)) = ''1'' and id = :a') (a := 1) into r do suspend; end^
execute block returns (r varchar(60)) as begin
  for execute statement ('select id from t where id = :a and cast(iif(1 = 1, :a, :a) as varchar(10)) = ''1''') (a := 1) into r do suspend; end^
set term ;^
