-- issue draft "DROP TABLE leaks pages" (master), the cause.
-- Expected if the theory holds: marker rows for the dropped tables stay in RDB$PAGES, or their pages are
-- never freed after the markers go. Prediction: RDB$PAGES keeps rows for relation ids that no longer exist.
create table k (i int); commit;
create table t1 (id int, pad varchar(200)); commit;
set term ^; execute block as declare i int = 0; begin while (i < 20000) do begin insert into t1 values (:i, lpad('', 200, 'x')); i = i + 1; end end^ set term ;^
commit;
select rdb$relation_id as t1_id from rdb$relations where rdb$relation_name = 'T1';
drop table t1; commit;
create table t2 (id int, pad varchar(200)); commit;
set term ^; execute block as declare i int = 0; begin while (i < 20000) do begin insert into t2 values (:i, lpad('', 200, 'x')); i = i + 1; end end^ set term ;^
commit;
drop table t2; commit;
select p.rdb$relation_id, p.rdb$page_type, p.rdb$page_sequence, p.rdb$page_number, p.rdb$tablespace_id
from rdb$pages p where not exists (select * from rdb$relations r where r.rdb$relation_id = p.rdb$relation_id);
select mon$pages as pages from mon$database;
