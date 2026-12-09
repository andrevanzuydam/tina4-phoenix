create domain dnn integer not null;
create domain dv varchar(7) character set win1252;
create domain dvnn varchar(7) not null;
create domain darr integer[3];
create table t (id integer, bi integer, n numeric(9,2), d double precision, v varchar(20),
  dt timestamp, ts timestamp, b blob sub_type text, bo boolean, u varchar(10) character set utf8,
  w varchar(10) character set win1252, tz timestamp with time zone, df decfloat(34), i8 integer, c3 char(3));
insert into t values (1, 10, 2.50, 1.5, 'abc', timestamp '2026-12-09', timestamp '2026-12-09 10:00:00',
  'blob', true, 'xy', 'ab', timestamp '2026-12-09 10:00:00 +02:00', 1.25, 7, 'ab');
create table t2 (id integer primary key, v varchar(10));
insert into t2 values (1, 'a');
commit;
set planonly;
set sqlda_display on;
-- A: typed sources, CAST nested everywhere (must not change)
select id from t where cast(v as integer) = ?;
select id from t where ? = cast(id as varchar(10));
select id from t where cast(id as varchar(10)) in (?, ?);
select id from t where ? between cast(n as integer) and cast(d as integer);
select id from t where cast(v as varchar(5)) like ?;
select id from t where cast(v as varchar(5)) similar to ?;
select id from t where cast(v as varchar(5)) starting with ?;
select id from t where cast(v as varchar(5)) containing ?;
select coalesce(cast(? as integer), id) from t;
select coalesce(?, cast(id as varchar(5))) from t;
select case when ? = 1 then cast(id as varchar(5)) else ? end from t;
select case cast(v as varchar(3)) when ? then 1 else 2 end from t;
select iif(cast(id as smallint) = ?, ?, cast(n as integer)) from t;
select cast(id as integer) + ? from t;
select ? * cast(n as numeric(5,1)) from t;
select cast(v as varchar(5)) || ? from t;
select cast(id + ? as varchar(10)) from t;
select cast(case when id = ? then v else ? end as varchar(30)) from t;
select cast(iif(id = ?, ?, v) as varchar(30)) from t;
select cast(decode(id, ?, ?, v) as varchar(30)) from t;
select cast(case when 1 = 1 then ? else null end as integer) from t;
select cast(case when 1 = 1 then null else ? end as integer) from t;
select cast(case id when ? then null end as integer) from t;
select cast(? as dnn), cast(? as dvnn), cast(? as dv) from t;
select cast(? as varchar(5) character set utf8), cast(? as varchar(5) character set win1252) from t;
select cast(? as char(3)), cast(? as type of column t.u), cast(? as type of column t.w) from t;
select cast(? as blob sub_type text), cast(? as boolean), cast(? as time with time zone) from t;
select cast(? as decfloat(16)), cast(? as integer), cast(? as numeric(38,4)) from t;
select cast(? as date format 'YYYY-MM-DD') from t;
select cast(case when 1 = 1 then v else ? end as date format 'YYYY-MM-DD') from t;
select cast(cast(? as integer) as varchar(10)) from t;
select cast((select max(id) from t2 where id = ?) as varchar(5)) from t;
select (select cast(v as integer) from t2 where id = ?) from t;
select x from (select cast(case when id = 1 then ? else v end as varchar(30)) x from t) where x = ?;
select x from (select cast(id as varchar(5)) x from t) where x = ?;
select cast(v as varchar(5)) from t order by cast(id as varchar(5));
select cast(id as varchar(5)), count(*) from t group by cast(id as varchar(5)) having cast(count(*) as varchar(5)) = ?;
select cast(? as integer) from t union all select id from t;
select cast(case when ? = 1 then 2 end as integer) from t union select cast(? as bigint) from t;
select id from t where exists (select 1 from t2 where cast(t2.id as varchar(5)) = ?);
select id from t where id = any (select cast(t2.v as integer) from t2 where t2.v = ?);
select cast(:p as integer), :p from t;
select cast(case when 1 = 1 then :a else :b end as integer), :a, :b from t;
select id from t where cast(case when 1 = 1 then :a else :a end as varchar(10)) = 'x' and id = :a;
select cast(case when :a = 1 then v else :b end as varchar(30)) from t where v = :b;
select cast(list(?) as varchar(10)) from t;
select cast(? as darr) from t;
select cast(dateadd(? day to dt) as varchar(30)) from t;
select cast(substring(v from ? for ?) as varchar(5)) from t;
select cast(position(? in v) as varchar(5)) from t;
select cast(? at time zone 'UTC' as varchar(40)) from t;
select cast(ts at time zone ? as varchar(40)) from t;
select cast(gen_id(rdb$backup_history, ?) as varchar(20)) from rdb$database;
select cast(row_number() over (order by id) + ? as varchar(10)) from t;
select cast(sum(id) + ? as varchar(10)) from t;
select cast(? as varchar(5)) from t where id = cast(? as integer);
insert into t2 (id, v) values (?, cast(? as varchar(3)));
insert into t2 (id, v) values (?, cast(iif(? = 1, 'a', 'b') as varchar(3))) returning cast(v as varchar(3));
update t2 set v = cast(? as varchar(5)) where id = cast(? as integer) returning cast(old.v as varchar(3)), new.v;
update or insert into t2 (id, v) values (?, cast(? as varchar(5))) matching (id) returning cast(v as integer);
merge into t2 using (select cast(? as integer) id, cast(? as varchar(5)) v from rdb$database) s on t2.id = s.id when matched then update set v = cast(s.v as varchar(4)) when not matched then insert values (s.id, s.v) returning cast(t2.v as varchar(2));
-- B: unknown sources (fail on master; check what the fix gives)
select id from t where v = cast(case when 1 = 1 then ? else ? end as varchar(255));
select cast(case when 1 = 1 then ? else ? end as varchar(10) character set utf8) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(10) character set win1252) from t;
select cast(case when 1 = 1 then ? else ? end as type of column t.w) from t;
select cast(case when 1 = 1 then ? else ? end as char(3)) from t;
select cast(case when 1 = 1 then ? else ? end as dnn) from t;
select cast(case when 1 = 1 then ? else ? end as dvnn) from t;
select cast(case when 1 = 1 then ? else ? end as darr) from t;
select cast(case when 1 = 1 then ? else ? end as blob sub_type text character set utf8) from t;
select cast(case when 1 = 1 then ? else ? end as varbinary(8)) from t;
select cast(case when 1 = 1 then ? else ? end as time with time zone) from t;
select cast(case when 1 = 1 then ? else ? end as numeric(38,4)) from t;
select cast(case ? when 1 then ? else ? end as integer) from t;
select cast(case ? when ? then ? else ? end as integer) from t;
select cast(decode(?, 1, ?, ?) as integer) from t;
select cast((select case when 1 = 1 then ? else ? end from rdb$database) as integer) from t;
select cast(case when 1 = 1 then (select ? from rdb$database) else ? end as integer) from t;
select x from (select cast(case when 1 = 1 then ? else ? end as integer) x from t) where x = 1;
select cast(case when 1 = 1 then ? else ? end as integer) from t where cast(case when 1 = 1 then ? else ? end as integer) = id;
select id from t where id in (cast(iif(1 = 1, ?, ?) as integer), 2);
select id from t where ? = cast(iif(1 = 1, ?, ?) as integer);
insert into t2 (id, v) values (?, cast(case when 1 = 1 then ? else ? end as varchar(3)));
update or insert into t2 (id, v) values (?, cast(case when 1 = 1 then ? else ? end as varchar(5))) matching (id);
merge into t2 using rdb$database on t2.id = 1 when matched then update set v = cast(iif(1 = 1, ?, ?) as varchar(4)) when not matched then insert values (2, cast(iif(1 = 1, ?, ?) as varchar(4)));
select cast(case when 1 = 1 then ? else ? end as integer) from t order by 1;
select id from t group by id having cast(iif(1 = 1, ?, ?) as integer) = id;
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as begin execute statement ('select cast(case when id = ? then v else ? end as varchar(30)) from t') (1, 'q') into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select x from (select cast(case when id = 1 then ? else v end as varchar(30)) x from t) where x = ?') ('zz', 'zz') into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(case when 1 = 1 then ? else null end as integer) from t') (null) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(10) character set utf8) from t') ('Üéü', 'x') into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(case when 1 = 1 then ? else ? end as char(3)) || ''|'' from t') ('ab', 'x') into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(case when 1 = 1 then ? else ? end as dnn) from t') (5, null) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(case when 1 = 0 then ? else ? end as dnn) from t') (5, null) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(case ? when ? then ? else ? end as integer) from t') (1, 1, 7, 8) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(case when 1 = 1 then ? else ? end as numeric(38,4)) from t') (12.34567, 1) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(case when 1 = 1 then ? else ? end as time with time zone) from t') ('10:00 Europe/Berlin', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(3)) from t') ('abcdef', 'x') into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select cast(? as varchar(3)) from t') ('abcdef') into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('update or insert into t2 (id, v) values (?, cast(case when 1 = 1 then ? else ? end as varchar(5))) matching (id) returning v') (3, 'hey', 'no') into r; suspend; end^
execute block returns (r varchar(40)) as begin execute statement ('select id from t where v = cast(case when 1 = 1 then ? else ? end as varchar(255))') ('abc', 'b') into r; suspend; end^
set term ;^
