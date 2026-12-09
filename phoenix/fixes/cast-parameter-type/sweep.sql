-- Sweep for the issue 5748 fix: every CAST shape with a parameter in its source we could
-- think of. Run on master and on the fix, then diff: statements that prepare on master must
-- describe the same parameters and columns on the fix and return the same values; only
-- statements that fail on master may change. isql prepares (planonly + sqlda_display);
-- values go through EXECUTE STATEMENT further down.
create domain dnn integer not null;
create domain dv varchar(7);
create table t (id integer, bi bigint, n numeric(10,2), d double precision, v varchar(20),
  dt date, ts timestamp, b blob sub_type text, bo boolean, u varchar(10) character set utf8);
insert into t values (1, 10, 2.50, 1.5, 'abc', date '2026-12-09', timestamp '2026-12-09 10:00:00',
  'blob', true, 'Ü');
set term ^;
create procedure q (a integer, b integer = 0) returns (r integer) as begin r = a + b; suspend; end^
set term ;^
commit;

set planonly;
set sqlda_display on;
-- 0. procedure calls (review r9)
execute procedure q(cast(iif(1 = 1, ?, ?) as integer));
execute procedure q(cast(? as integer), ?);
call q(cast(iif(1 = 1, ?, ?) as integer), ?);
select r from q(cast(case when 1 = 1 then ? else ? end as integer));
-- 1. the parameter is the CAST's own source (master already types it)
select cast(? as integer) from t;
select cast(? as varchar(10)) from t;
select cast(? as dnn) from t;
select cast(? as dv) from t;
select cast(? as type of column t.n) from t;
select cast(:p as integer), :p from t;
-- 2. CASE / IIF / DECODE whose result branches are all parameters (fail on master)
select cast(case when 1 = 1 then ? else ? end as varchar(255)) from t;
select cast(case when id = 1 then ? end as integer) from t;
select cast(case id when 1 then ? when 2 then ? else ? end as numeric(10,2)) from t;
select cast(iif(id = 1, ?, ?) as bigint) from t;
select cast(decode(id, 1, ?, ?) as date) from t;
select cast(case when 1 = 1 then ? else ? end as dnn) from t;
select cast(case when 1 = 1 then ? else ? end as dv) from t;
select cast(case when 1 = 1 then ? else ? end as type of column t.u) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(10) character set utf8 collate unicode_ci) from t;
select cast(case when 1 = 1 then ? else ? end as blob sub_type text) from t;
select cast(case when 1 = 1 then ? else ? end as boolean) from t;
select cast(case when 1 = 1 then ? else ? end as timestamp with time zone) from t;
select cast(case when 1 = 1 then ? else ? end as decfloat(16)) from t;
select cast(case when 1 = 1 then ? else ? end as int128) from t;
select cast(case when 1 = 1 then ? else ? end as char(3)) from t;
select cast(case when 1 = 1 then ? else ? end as double precision) from t;
select cast(case when 1 = 1 then case when 1 = 1 then ? else ? end else ? end as integer) from t;
select cast(cast(case when 1 = 1 then ? else ? end as integer) as varchar(10)) from t;
select cast(case when 1 = 1 then :a else :b end as integer), :a from t;
select cast(case when 1 = 1 then :a else :a end as integer) from t;
select cast(case when 1 = 1 then ? else null end as integer) from t;
select cast(case when 1 = 1 then null else ? end as integer) from t;
-- 3. other sources with no type of their own
select cast(coalesce(?, ?) as integer) from t;
select cast(nullif(?, ?) as integer) from t;
select cast(-? as integer) from t;
select cast(? + ? as integer) from t;
select cast(? || ? as varchar(10)) from t;
select cast(substring(? from 1 for 2) as varchar(10)) from t;
select cast(upper(?) as varchar(10)) from t;
select cast(trim(?) as varchar(10)) from t;
select cast((select ? from rdb$database) as integer) from t;
select cast(maxvalue(?, ?) as integer) from t;
select cast(abs(?) as integer) from t;
-- 4. sources with a type of their own: nothing is handed down. Several of these fail on master
--    and here alike, because the arithmetic or function fails on its own parameter first;
--    the ones that prepare must not change
select cast(id + 1 as varchar(10)) from t where id = ?;
select cast(n * 2 as integer) from t where n > ?;
select cast(v || 'x' as varchar(30)) from t where v = ?;
select cast(dt - 1 as varchar(20)) from t where dt = ?;
select cast(coalesce(v, 'x') as varchar(5)) from t where id = ?;
select cast(? + 1 as varchar(10)) from t;
select cast(id + ? as varchar(10)) from t;
select cast(n * ? as integer) from t;
select cast(coalesce(?, 1) as varchar(5)) from t;
select cast(coalesce(?, v) as integer) from t;
select cast(case when ? = 1 then 'a' else 'b' end as varchar(5)) from t;
select cast(case ? when 1 then 2 end as varchar(5)) from t;
select cast(case when 1 = 1 then ? else 1 end as varchar(5)) from t;
select cast(case when 1 = 1 then ? else v end as integer) from t;
select cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) from t;
select cast(iif(? = 1, 1, 2) as varchar(5)) from t;
select cast(iif(id = 1, ?, n) as integer) from t;
select cast(? || 'x' as varchar(10)) from t;
select cast(lpad(?, 5) as varchar(10)) from t;
select cast(dt - ? as integer) from t;
select cast(dateadd(? day to dt) as varchar(30)) from t;
-- 5. FORMAT: the source is a string, nothing is handed down
select cast(? as date format 'YYYY-MM-DD') from t;
select cast(case when 1 = 1 then ? else ? end as date format 'YYYY-MM-DD') from t;
select cast(case when 1 = 1 then ? else ? end as varchar(20) format 'YYYY') from t;
select cast(dt as varchar(20) format 'YYYY-MM-DD') from t where v = ?;
-- 6. the CAST inside a larger statement
select id from t where v = cast(case when 1 = 1 then ? else ? end as varchar(255));
select id from t where cast(case when 1 = 1 then ? else ? end as integer) = ?;
select id from t where ? = cast(case when 1 = 1 then ? else ? end as integer);
select id from t where id in (cast(case when 1 = 1 then ? else ? end as integer), ?);
select id from t where id between cast(iif(1 = 1, ?, ?) as integer) and ?;
select coalesce(cast(case when 1 = 1 then ? else ? end as integer), ?) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(10)) || ? from t;
select cast(case when 1 = 1 then ? else ? end as integer) + ? from t;
select case when 1 = 1 then cast(case when 1 = 1 then ? else ? end as integer) else ? end from t;
insert into t (id) values (cast(case when 1 = 1 then ? else ? end as integer));
insert into t (v) values (cast(case when 1 = 1 then ? else ? end as varchar(5)));
update t set n = cast(iif(id = 1, ?, ?) as numeric(5,1)) where id = ?;
update t set v = cast(? + 1 as varchar(10));
select id from t group by id having count(*) = cast(case when 1 = 1 then ? else ? end as integer);
select first cast(case when 1 = 1 then ? else ? end as integer) id from t;
select id from t order by cast(case when 1 = 1 then ? else ? end as integer);
select cast(? as integer) + cast(case when 1 = 1 then ? else ? end as integer) from t;
-- 8. named parameters used again after the CAST (review r1, finding 1): master types them
--    from the later use alone, so the CAST must not type them first
select id from t where cast(case when 1 = 1 then :a else :a end as varchar(10)) = 'x' and id = :a;
select id from t where cast(iif(1 = 1, :a, :a) as varchar(10)) = 'x' or n = :a;
select id from t where cast(upper(:a) as varchar(5)) = 'x' and id = :a;
select id from t where cast(case when 1 = 1 then :a else :a end as varchar(10)) = 'x' and dt = :a;
select id from t where cast(case when 1 = 1 then :a else :b end as integer) = 1 and v = :a and dt = :b;
select id from t where cast(case when 1 = 1 then :a else :a end as integer) = 1 and ts = :a;
select id from t where dt = :b and cast(case when 1 = 1 then :a else :b end as integer) = 1;
select cast(case when 1 = 1 then :a else :b end as integer) from t;
-- 9. a NULL branch (reviews r2 and r3): master describes the parameter as NULL (SQL_NULL),
--    so any value is lost or fails to convert; the CAST's type should reach it
select cast(case when id = 1 then ? end as integer) from t;
select cast(case when 1 = 1 then null else ? end as varchar(5)) from t;
select id from t where v = cast(case when 1 = 1 then null else ? end as varchar(20));
select cast(iif(id = 1, ?, null) as numeric(10,2)) from t;
select cast(decode(id, 2, null, ?) as date) from t;
select cast(case when 1 = 1 then null else null end as integer) from t;
select cast(null as integer) from t where id = ?;
set sqlda_display off;
set planonly;

-- 7. values, executed: the engine passes them in the described types
set list on;
set term ^;
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(255)) from t') ('abc', 'def') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(iif(id = 1, ?, ?) as bigint) from t') ('12345678901', 2) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case id when 1 then ? else ? end as numeric(10,2)) from t') ('2.345', 1) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(? + 1 as varchar(10)) from t') (2) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(id + ? as varchar(10)) from t') (2) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(n * ? as integer) from t') ('1.5') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(coalesce(?, 1) as varchar(5)) from t') (7) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else 1 end as varchar(5)) from t') ('3') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else v end as integer) from t') ('42') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(iif(id = 1, ?, n) as integer) from t') ('1.6') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(? || ''x'' as varchar(10)) from t') ('ab') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(dt - ? as integer) from t') (1) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(? as date format ''YYYY-MM-DD'') from t') ('2026-01-02') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select id from t where v = cast(case when 1 = 1 then ? else ? end as varchar(255))') ('abc', 'x') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select coalesce(cast(case when 1 = 1 then ? else ? end as integer), ?) from t') (null, null, 5) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(10)) || ? from t') ('a', 'b', 'c') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as integer) + ? from t') ('2', 3, '1.5') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as char(3)) from t') ('ab', 'c') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(3)) from t') ('abcd', 'c') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    for execute statement ('select id from t where cast(case when 1 = 1 then :a else :b end as integer) = 1 and v = :a and dt = :b') (a := '1', b := date '2026-12-09') into r do suspend;
end^
execute block returns (r varchar(40)) as
begin
    for execute statement ('select id from t where v = cast(case when 1 = 0 then null else ? end as varchar(20))') ('abc') into r do suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 0 then null else ? end as integer) from t') ('7') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when id = 1 then ? end as integer) from t') (5) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when id = 1 then ? end as integer) from t') (null) into r; suspend;
end^
set term ;^
