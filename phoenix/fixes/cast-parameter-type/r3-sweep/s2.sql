create domain dnn integer not null;
create table t (id integer, v varchar(20), w varchar(10) character set win1252, u varchar(10) character set utf8, k dnn, c char(3), dt date, n numeric(10,2));
insert into t values (1, 'abc', 'y', 'x', 5, 'ab', date '2026-12-09', 2.5);
commit;
set planonly;
set sqlda_display on;
select id from t where k = case when 1 = 1 then ? else ? end;
select id from t where k = cast(case when 1 = 1 then ? else ? end as dnn);
select id from t where k = cast(? as dnn);
select id from t where v = case when 1 = 1 then null else ? end;
select id from t where v = cast(case when 1 = 1 then null else ? end as varchar(20));
select id from t where v = cast(case when 1 = 1 then ? else null end as varchar(20));
select id from t where w = case when 1 = 1 then ? else ? end;
select id from t where w = cast(case when 1 = 1 then ? else ? end as varchar(10) character set win1252);
select id from t where w = cast(? as varchar(10) character set win1252);
select cast(? as varchar(10) character set win1252) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(10) character set win1252) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(10) character set utf8) from t;
select cast(? as varchar(10) character set utf8) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(10) character set octets) from t;
select cast(case when 1 = 1 then ? else ? end as blob sub_type text character set win1252) from t;
select cast(? as blob sub_type text character set win1252) from t;
select cast(case when 1 = 1 then ? else ? end as char(3)) from t;
select id from t where c = case when 1 = 1 then ? else ? end;
select id from t where c = cast(case when 1 = 1 then ? else ? end as char(3));
select cast(case when 1 = 1 then ? else ? end as varchar(10)) from t;
select cast(case when 1 = 1 then ? else ? end as integer) from t;
select cast(case when 1 = 1 then ? else ? end as numeric(10,2)) from t;
select cast(case when 1 = 1 then ? else ? end as bigint) from t;
select cast(case when 1 = 1 then ? else ? end as date) from t;
select cast(case when 1 = 1 then ? else ? end as timestamp) from t;
select cast(case when 1 = 1 then ? else ? end as double precision) from t;
select cast(? as numeric(10,2)) from t;
select cast(? as bigint) from t;
select cast(id as varchar(5)) from t where id = ?;
select cast(n as integer) from t where n = ?;
select cast(? as date) from t;
select id from t where cast(case when 1 = 1 then v else ? end as varchar(5)) = ?;
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as char(3)) || ''|'' from t') ('ab', 'c') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(10) character set win1252) from t') ('é', 'c') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as numeric(10,2)) from t') ('2.345', 1) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as dnn) from t') (null, 1) into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(3)) from t') ('abcd', 'c') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select id from t where k = cast(case when 1 = 1 then ? else ? end as dnn)') (5, 1) into r; suspend;
end^
set term ;^
