create domain dnn integer not null;
create table t (id integer, c dnn);
commit;
set planonly;
set sqlda_display on;
select cast(? as dnn) from t;
select cast(case when 1 = 1 then ? else ? end as dnn) from t;
select id from t where c = case when 1 = 1 then ? else ? end;
