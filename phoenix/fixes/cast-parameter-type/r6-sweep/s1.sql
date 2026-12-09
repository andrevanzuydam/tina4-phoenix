create domain dnn integer not null;
create domain dchk integer check (value > 0);
create domain dw varchar(8) character set win1252 collate win_ptbr;
create table t (id integer, bi bigint, n numeric(10,2), d double precision, v varchar(20),
  dt date, ts timestamp, tz time with time zone, b blob sub_type text, bo boolean,
  u varchar(10) character set utf8, w varchar(10) character set win1252, df decfloat(34), i128 int128,
  c char(5), ob blob sub_type binary);
insert into t values (1, 10, 2.50, 1.5, 'abc', date '2026-12-09', timestamp '2026-12-09 10:00:00',
  time '10:00:00 +02:00', 'blob', true, 'Ü', 'é', 1.25, 12345, 'ab', x'0102');
commit;
set term ^;
create procedure p (a integer) returns (r integer) as begin r = a * 2; suspend; end^
set term ;^
commit;

set planonly;
set sqlda_display on;
-- A. positions not in the author's sweep
select max(cast(case when 1 = 1 then ? else ? end as integer)) from t;
select count(*) over (partition by cast(iif(id = 1, ?, ?) as integer)) from t;
select list(cast(case when 1 = 1 then ? else ? end as varchar(5)), ',') from t;
select x from (select cast(case when 1 = 1 then ? else ? end as integer) x from t) q;
with c as (select cast(case when 1 = 1 then ? else ? end as integer) x from t) select x from c;
select cast(case when 1 = 1 then ? else ? end as integer) from t union all select id from t;
select id from t union all select cast(case when 1 = 1 then ? else ? end as integer) from t;
select r from p(cast(case when 1 = 1 then ? else ? end as integer));
insert into t (id) select cast(case when 1 = 1 then ? else ? end as integer) from rdb$database;
insert into t (id) values (1) returning cast(case when 1 = 1 then ? else ? end as varchar(5));
update or insert into t (id, v) values (?, cast(case when 1 = 1 then ? else ? end as varchar(5))) matching (id);
merge into t using rdb$database on t.id = ? when matched then update set v = cast(iif(1 = 1, ?, ?) as varchar(5)) when not matched then insert (id, v) values (?, cast(iif(1 = 1, ?, ?) as varchar(5)));
delete from t where id = cast(case when 1 = 1 then ? else ? end as integer);
select id from t where cast(case when 1 = 1 then ? else ? end as varchar(5)) like ?;
select id from t where cast(case when 1 = 1 then ? else ? end as varchar(5)) similar to ?;
select id from t where cast(case when 1 = 1 then ? else ? end as varchar(5)) containing ?;
select id from t where cast(case when 1 = 1 then ? else ? end as varchar(5)) starting with ?;
select id from t where cast(case when 1 = 1 then ? else ? end as integer) in (select id from t);
select id from t where exists (select cast(case when 1 = 1 then ? else ? end as integer) from rdb$database);
select extract(year from cast(case when 1 = 1 then ? else ? end as date)) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(5)) collate unicode from t;
select id from t where cast(case when 1 = 1 then ? else ? end as integer) is distinct from ?;
select id from t where cast(case when 1 = 1 then ? else ? end as boolean) is true;
select id from t where cast(case when 1 = 1 then ? else ? end as boolean);
-- B. condition / test parameters
select cast(case when ? then ? else ? end as integer) from t;
select cast(case ? when 1 then ? else ? end as varchar(5)) from t;
select cast(decode(?, 1, ?, ?) as varchar(5)) from t;
select cast(case ? when ? then ? else ? end as integer) from t;
select cast(iif(?, ?, ?) as integer) from t;
-- C. target types not in the author's sweep
select cast(case when 1 = 1 then ? else ? end as dchk) from t;
select cast(case when 1 = 1 then ? else ? end as dw) from t;
select cast(case when 1 = 1 then ? else ? end as type of dnn) from t;
select cast(case when 1 = 1 then ? else ? end as type of column t.w) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(10) character set win1252) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(10) character set octets) from t;
select cast(case when 1 = 1 then ? else ? end as char(10) character set utf8) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(8000) character set win1252) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(32765)) from t;
select cast(case when 1 = 1 then ? else ? end as blob sub_type binary) from t;
select cast(case when 1 = 1 then ? else ? end as blob sub_type text character set win1252) from t;
select cast(case when 1 = 1 then ? else ? end as time with time zone) from t;
select cast(case when 1 = 1 then ? else ? end as time) from t;
select cast(case when 1 = 1 then ? else ? end as decfloat(34)) from t;
select cast(case when 1 = 1 then ? else ? end as numeric(38,4)) from t;
select cast(case when 1 = 1 then ? else ? end as smallint) from t;
select cast(case when 1 = 1 then ? else ? end as float) from t;
select cast(case when 1 = 1 then ? else ? end as binary(4)) from t;
select cast(case when 1 = 1 then ? else ? end as varbinary(4)) from t;
-- D. controls that prepare on master: CAST of typed sources and direct parameters
select cast(? as varchar(10) character set win1252) from t;
select cast(? as varchar(8000) character set win1252) from t;
select cast(? as char(10) character set utf8) from t;
select cast(? as dw) from t;
select cast(? as blob sub_type text character set win1252) from t;
select cast(case when 1 = 1 then ? else w end as varchar(10)) from t;
select cast(case when 1 = 1 then ? else u end as varchar(10) character set win1252) from t;
select cast(case when 1 = 1 then ? else c end as varchar(10)) from t;
select cast(case when 1 = 1 then ? else tz end as varchar(30)) from t;
select cast(case when 1 = 1 then ? else b end as varchar(30)) from t;
select cast(case when 1 = 1 then ? else ob end as varchar(30)) from t;
select cast(case when 1 = 1 then ? else df end as integer) from t;
select cast(case when 1 = 1 then ? else i128 end as integer) from t;
select cast(case when 1 = 1 then ? else bo end as varchar(5)) from t;
select cast(case when ? = 1 then ? else id end as varchar(5)) from t;
select cast(case when 1 = 1 then ? else null end as varchar(5)) from t;
select cast(iif(1 = 1, null, ?) as integer) from t;
select cast(case when 1 = 1 then (case when 1 = 1 then ? else null end) else ? end as integer) from t;
select cast(case when 1 = 1 then ? else (case when 1 = 1 then ? else null end) end as integer) from t;
select cast(case when 1 = 1 then -? else ? end as integer) from t;
select cast(case when 1 = 1 then ? + 1 else ? end as varchar(10)) from t;
select cast(case when 1 = 1 then ? || 'x' else ? end as integer) from t;
select cast(case when 1 = 1 then coalesce(?, 2) else ? end as varchar(10)) from t;
select cast(case when 1 = 1 then (select ? from rdb$database) else ? end as integer) from t;
select cast(case when 1 = 1 then (select max(id) from t) else ? end as varchar(10)) from t;
select cast(case when 1 = 1 then ? else ? end as integer) = ? from t;
select v from t where v = cast(? as varchar(3)) and id = cast(case when 1 = 1 then ? else 2 end as integer);
select cast(cast(? as integer) as varchar(5)) from t;
select cast(cast(case when 1 = 1 then ? else ? end as varchar(3)) as integer) from t;
select cast(case when 1 = 1 then cast(case when 1 = 1 then ? else ? end as smallint) else ? end as varchar(10)) from t;
select cast(case when 1 = 1 then ? else ? end as varchar(5)) from t order by 1;
select cast(case when 1 = 1 then ? else ? end as integer) x from t group by 1;
select cast(case when 1 = 1 then ? else ? end as integer) x, count(*) from t group by x;
select distinct cast(case when 1 = 1 then ? else ? end as integer) from t;
select cast(iif(1 = 1, ?, ?) as integer) from t rows ?;
select cast(case when 1 = 1 then ? else ? end as integer) from t join t t2 on t2.id = cast(iif(1 = 1, ?, ?) as integer);
select cast(? as integer format '9') from t;
select cast(? as varchar(10)) from t where v = cast(case when id = 1 then ? else ? end as varchar(5)) and id = ?;
set sqlda_display off;
set planonly;
