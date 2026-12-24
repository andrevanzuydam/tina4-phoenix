-- a table created after the drops: which id does it get, and does it see any of the dropped table's rows?
-- Expected: a new id or a clean reuse, COUNT(*) = 0, an INSERT and a SELECT work, gfix clean apart from the leak.
create table k (i int); commit;
create table t1 (id int, pad varchar(200)); commit;
set term ^; execute block as declare i int = 0; begin while (i < 20000) do begin insert into t1 values (:i, lpad('', 200, 'x')); i = i + 1; end end^ set term ;^
commit;
drop table t1; commit;
create table t3 (id int, pad varchar(200)); commit;
select rdb$relation_id as t3_id from rdb$relations where rdb$relation_name = 'T3';
select count(*) as t3_rows from t3;
insert into t3 values (1, 'one'); commit;
select count(*) as t3_rows_after_insert from t3;
select p.rdb$relation_id, p.rdb$page_type, p.rdb$page_number from rdb$pages p where p.rdb$relation_id = (select rdb$relation_id from rdb$relations where rdb$relation_name = 'T3');
