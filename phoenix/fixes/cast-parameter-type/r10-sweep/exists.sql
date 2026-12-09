create table t (id integer);
select id from t where exists (select 1 from rdb$database where 1 = t.id);
