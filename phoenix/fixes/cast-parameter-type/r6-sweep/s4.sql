create table t (id integer, v varchar(20));
commit;
set planonly;
set sqlda_display on;
select v from t where id = upper(iif(1 = 1, ?, ?));
select v from t where id = upper(?);
select cast(upper(?) as integer) from t;
select v from t where id = trim(iif(1 = 1, ?, ?));
