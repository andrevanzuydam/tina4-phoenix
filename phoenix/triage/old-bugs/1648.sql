create table table1 (id int); create table table2 (id int); commit;
insert into table1 values (1); insert into table1 values (2); insert into table2 values (1); commit;
set term ^;
execute block as declare id int; begin
  for select t1.id from table1 t1 join table2 t2 on t2.id = t1.id into :id as cursor cur do delete from table1 where current of cur;
end^
execute block as declare id int; begin
  for select table1.id from table1 join table2 on table2.id = table1.id into :id as cursor cur do delete from table1 where current of cur;
end^
execute block as declare id int; begin
  for select t.id from table1 t into :id as cursor cur do delete from table1 where current of cur;
end^
set term ;^
select count(*) rows_left from table1;
rollback;
set term ^;
execute block as declare id int; declare cur cursor for (select table1.id from table1, table2 where table1.id = table2.id); begin
  open cur; while (1 = 1) do begin fetch cur into :id; delete from table1 where current of cur; end close cur;
end^
set term ;^
select 'survived' s, count(*) n from table1;
