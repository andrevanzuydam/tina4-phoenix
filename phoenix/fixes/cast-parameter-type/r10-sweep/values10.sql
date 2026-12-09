create domain dnn integer not null;
create domain dchk integer check (value > 0);
create domain dvu varchar(5) character set utf8 collate unicode_ci;
create table t (id integer, v varchar(20), u varchar(10) character set utf8, nn integer not null);
insert into t values (1, 'abc', 'Üb', 3);
commit;
set list on;
set term ^;
execute block returns (r varchar(40)) as
begin
  for execute statement ('select id from t where u = cast(case when 1 = 1 then ? else ? end as varchar(10) character set utf8) collate unicode_ci') ('üB', 'x') into r do suspend;
end^
execute block returns (r varchar(40)) as
begin
  for execute statement ('select id from t where u = cast(iif(1 = 1, ?, ?) as dvu)') ('ÜB', 'x') into r do suspend;
end^
execute block returns (r varchar(40)) as
begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as dchk) from t') (0, 1) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as dnn) from t') (null, 1) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as varchar(3)) from t') ('abcd', 'x') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
  execute statement ('update or insert into t (id, nn, v) values (?, ?, cast(iif(1 = 1, ?, ?) as varchar(5))) matching (id) returning v') (1, 3, 'zz', 'q') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
  execute statement ('merge into t using rdb$database on t.id = ? when matched then update set v = cast(iif(1 = 1, ?, ?) as varchar(5)) when not matched then insert (id, nn) values (?, cast(iif(1 = 1, ?, ?) as integer)) returning v') (1, 'mm', 'x', 9, 9, 9) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
  for execute statement ('with x as (select cast(iif(1 = 1, ?, ?) as integer) c from t) select a.c + b.c from x a, x b') ('20', 1) into r do suspend;
end^
execute block returns (r varchar(40)) as
begin
  for execute statement ('select cast(iif(1 = 1, ?, ?) as integer) from t union all select id from t') ('5', 1) into r do suspend;
end^
execute block returns (r varchar(40)) as
begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as timestamp with time zone) from t') ('2026-12-09 10:00 America/Sao_Paulo', null) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as decfloat(34)) from t') ('1.234567890123456789012345678901234', null) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as boolean) from t') ('true', null) into r; suspend;
end^
set term ;^
