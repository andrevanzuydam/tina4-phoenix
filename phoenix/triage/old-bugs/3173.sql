-- issue 3173 (CORE-2782): NUMERIC(10,0) takes a 19-digit value. Known design limit.
-- Expected by the declaration: refused. Prediction: accepted on all four.
create table t (n numeric(10,0)); commit;
insert into t values (1234567890123456789);
select n from t;
