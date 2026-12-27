-- Review finding 1 (written first): AUTODDL OFF, ALTER t, a view that loads t, ALTER t again, ROLLBACK.
-- Expected on a correct engine: everything rolled back - no view V, no dependency rows for V, t still format 1
-- with columns ID and S only, no extra RDB$FORMATS row; a later ALTER + COMMIT works and gives format 2.
set autoddl off;
set list on;
create table t (id int, s varchar(10));
commit;
insert into t values (1, 'a');
commit;
alter table t add x int;
create view v as select s from t;
alter table t add y int;
rollback;
select count(*) as views_v from rdb$relations where rdb$relation_name = 'V';
select count(*) as deps_v from rdb$dependencies where rdb$dependent_name = 'V';
select rdb$format as t_format from rdb$relations where rdb$relation_name = 'T';
select count(*) as t_formats from rdb$formats f join rdb$relations r on r.rdb$relation_id = f.rdb$relation_id where r.rdb$relation_name = 'T';
select count(*) as t_fields from rdb$relation_fields where rdb$relation_name = 'T';
alter table t add z int;
commit;
connect '/tmp/red.fdb' user SYSDBA;
set list on;
select rdb$format as t_format_after from rdb$relations where rdb$relation_name = 'T';
select * from t;
