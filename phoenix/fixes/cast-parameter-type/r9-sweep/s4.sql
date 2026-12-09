create table t (id integer, v varchar(20));
commit;
set planonly;
set sqlda_display on;
select cast(? as varchar(10000) character set win1252) from t;
select cast(iif(1=1, ?, ?) as varchar(10000) character set win1252) from t;
select * from t where cast(v as varchar(10000) character set win1252) = case when 1=1 then ? else ? end;
