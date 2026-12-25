-- A CREATE TABLE AS SELECT ... WITH DATA that fails while filling: the catch block in
-- CreateRelationNode frees the new table's pages with DPM_delete_relation().
create table src (id int);
commit;
set term ^;
execute block as declare i int = 0; begin
  while (i < 20000) do begin insert into src values (:i); i = i + 1; end
end^
set term ;^
insert into src values (-1);
commit;
create table bad as select id, lpad('', 200, 'x') pad, 1 / (id + 1) q from src with data;
commit;
select 'rows', rdb$relation_id, rdb$page_type, count(*) from rdb$pages where rdb$relation_id > (select max(rdb$relation_id) from rdb$relations) group by 2, 3;
