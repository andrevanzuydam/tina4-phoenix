create table t (id integer, v varchar(20));
commit;
set planonly;
set sqlda_display on;
select * from t where id = upper(iif(1 = 1, ?, ?));
select cast(? as varchar(20) format 'YYYY') from t;
select cast(trim(? from iif(1=1, ?, ?)) as varchar(10)) from t;
select cast(iif(1=1, ?, ?) as varchar(10)) from t where v = :x;
