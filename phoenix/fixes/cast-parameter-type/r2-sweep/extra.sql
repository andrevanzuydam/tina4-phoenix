create domain dnn integer not null;
create table t (id integer, n numeric(10,2), v varchar(20), dt date, ts timestamp);
insert into t values (1, 2.50, 'abc', date '2026-12-09', timestamp '2026-12-09 10:00:00');
commit;
set planonly;
set sqlda_display on;
-- reference shapes without CAST
select id from t where id = case when id = 1 then ? end;
select id from t where id = lower(?);
select id from t where id = case when 1 = 1 then :a else :b end;
-- siblings
select cast(case when id = 1 then ? end as integer) from t;
select cast(case when 1 = 1 then ? else null end as varchar(5)) from t;
select cast(case when 1 = 1 then :a else :b end as integer) from t;
select cast(case when 1 = 1 then ? else ? end as date format 'YYYY-MM-DD') from t;
select cast(coalesce(?, ?) as integer) from t;
select cast(nullif(?, ?) as integer) from t;
select cast(? || ? as varchar(10)) from t;
select cast(-? as integer) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(5)) || ? from t;
select id from t where v = (case when 1 = 1 then ? else ? end);
select id from t where v similar to cast(case when 1 = 1 then ? else ? end as varchar(5));
select id from t where v containing cast(case when 1 = 1 then ? else ? end as varchar(5));
select id from t where v like cast(case when 1 = 1 then ? else ? end as varchar(5)) escape ?;
-- unions/derived with unknown sources
select c from (select case when 1 = 1 then ? else ? end c from t union all select 1 from t) where c = 1;
select c from (select cast(case when 1 = 1 then ? else ? end as integer) c from t union all select 1.5 from t) where c = ?;
select cast(case when 1 = 1 then ? else ? end as integer) from t union all select n from t;
select c from (select cast(case when 1 = 1 then ? else ? end as varchar(5)) c from t) where c = ?;
select id from t where id in (cast(case when 1 = 1 then ? else ? end as smallint), 1.5);
select id from t where cast(case when 1 = 1 then ? else ? end as integer) in (1.5, ?);
-- not-null domain
select cast(case when 1 = 1 then ? else ? end as dnn) from t;
select cast(? as dnn) from t;
-- RETURNING / update or insert
update or insert into t (id, v) values (?, cast(iif(1 = 1, ?, ?) as varchar(5))) matching (id) returning v;
merge into t using (select cast(case when 1 = 1 then ? else ? end as integer) x from rdb$database) s on t.id = s.x when matched then update set v = 'm';
-- window / aggregate
select sum(cast(case when 1 = 1 then ? else ? end as integer)) over () from t;
select count(*) from t group by cast(case when 1 = 1 then ? else ? end as integer);
select id from t where id = any (select cast(case when 1 = 1 then ? else ? end as integer) from rdb$database);
select cast(case when 1 = 1 then ? else ? end as varchar(5)) from t where v like ?;
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(3)) from t') ('abcd', 'c') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(lower(?) as integer) from t') ('12') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when id = 1 then ? end as integer) from t') (5) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as dnn) from t') (null, 1) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as numeric(5,1)) from t') (2.36, 1) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as timestamp with time zone) from t') ('2026-12-09 10:00:00 Africa/Johannesburg', null) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as boolean) from t') ('true', null) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as blob sub_type text) from t') ('blobval', null) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as int128) from t') ('170141183460469231731687303715884105727', null) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as decfloat(16)) from t') ('1.234567890123456789', null) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('update or insert into t (id, v) values (?, cast(iif(1 = 1, ?, ?) as varchar(5))) matching (id) returning v') (1, 'xy', 'z') into r; suspend;
end^
set term ;^
