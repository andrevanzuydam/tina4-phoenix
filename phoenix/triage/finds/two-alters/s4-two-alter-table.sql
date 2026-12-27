-- Expected (written before running): the same as master (lost-format notes: master makes one new format per ALTER): RDB$FORMAT 3, rows with C1 and C2, inserts in and after the transaction readable from a new attachment.
set autoddl off;
create table t (id int);
insert into t values (1);
commit;
alter table t add c1 int;
insert into t (id, c1) values (2, 20);
alter table t add c2 varchar(10);
insert into t (id, c1, c2) values (3, 30, 'x');
commit;
connect '/tmp/red.fdb' user SYSDBA;
select rdb$format from rdb$relations where rdb$relation_name = 'T';
select * from t order by id;
select count(*) as formats from rdb$formats f join rdb$relations r on r.rdb$relation_id = f.rdb$relation_id where r.rdb$relation_name = 'T';
