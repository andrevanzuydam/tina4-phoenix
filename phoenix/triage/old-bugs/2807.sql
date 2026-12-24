-- issue 2807 (CORE-2385): UPDATE that shifts primary key values. Known design limit (checks per row).
-- Expected by the SQL standard: no error. Prediction: violation on all four; ORDER BY DESC works.
create table t2 (i integer primary key); commit;
insert into t2 values (1); insert into t2 values (2); commit;
update t2 set i = i + 1;
update t2 set i = i + 1 order by i desc;
select i from t2 order by i;
