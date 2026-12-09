create table t (id integer, v varchar(20));
set term ^;
create procedure p (x integer) returns (y integer) as begin y = x; suspend; end^
create procedure q (x integer) returns (y integer) as begin y = x; end^
set term ;^
commit;
set planonly;
set sqlda_display on;
execute procedure q(cast(iif(1=1, ?, ?) as integer));
select * from p(cast(iif(1=1, ?, ?) as integer));
call q(cast(iif(1=1, ?, ?) as integer), ?);
select * from t where id = any (select cast(iif(1=1, ?, ?) as integer) from rdb$database);
select * from t cross join lateral (select cast(iif(t.id = 1, ?, ?) as integer) x from rdb$database) d;
select row_number() over (partition by cast(iif(1=1, ?, ?) as integer) order by id) from t;
update t set id = cast(iif(1=1, ?, ?) as integer), v = cast(? as varchar(5));
delete from t where id = cast(iif(1=1, ?, ?) as integer) returning cast(iif(1=1, ?, ?) as varchar(3));
select cast(iif(1=1, cast(iif(1=1, ?, ?) as smallint), ?) as integer) from t;
select cast(iif(1=1, ?, ?) as integer) from t where id = cast(iif(1=1, ?, ?) as bigint) or id in (select cast(iif(1=1, ?, ?) as smallint) from rdb$database);
select first cast(iif(1=1, ?, ?) as integer) * from t;
select * from t rows cast(iif(1=1, ?, ?) as integer);
select * from t offset cast(iif(1=1, ?, ?) as integer) rows;
select cast(iif(1=1, ?, ?) as integer) from t where id = ? or v = ?;
select * from t where id = ? or v = cast(iif(1=1, ?, ?) as varchar(5));
select iif(cast(iif(1=1, ?, ?) as boolean), 1, 0) from t;
select * from t where cast(iif(1=1, ?, ?) as boolean);
select * from t where cast(iif(1=1, ?, ?) as boolean) is true;
