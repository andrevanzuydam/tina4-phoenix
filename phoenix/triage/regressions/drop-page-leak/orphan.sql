-- control: a DROP TABLE with no other attachment, then gfix. Expected: no orphan pages anywhere.
create table t (id int, pad varchar(200)); commit;
set term ^; execute block as declare i int = 0; begin while (i < 20000) do begin insert into t values (:i, lpad('', 200, 'x')); i = i + 1; end end^ set term ;^
commit;
drop table t; commit;
