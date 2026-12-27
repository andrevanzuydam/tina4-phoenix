-- Found 2026-12-27 while rechecking 5240: ALTER COLUMN TYPE, then a failed DDL on the same table in that transaction, then COMMIT.
-- Expected (written first, the agent's measurement): master keeps RDB$FORMAT 1 and refuses a 15-character insert; a correct engine has format 2 and takes it.
set autoddl off;
create table t (id int, s varchar(10));
commit;
insert into t values (1, 'a');
insert into t values (2, 'a');
commit;
alter table t alter s type varchar(20);
create unique index t_s on t (s);
commit;
connect '/tmp/red.fdb' user SYSDBA;
set list on;
select rdb$format from rdb$relations where rdb$relation_name = 'T';
select f.rdb$field_length as field_length from rdb$relation_fields rf join rdb$fields f on f.rdb$field_name = rf.rdb$field_source where rf.rdb$relation_name = 'T' and rf.rdb$field_name = 'S';
insert into t values (3, '123456789012345');
select count(*) as rows_after from t;
select id, s from t order by id;
commit;
connect '/tmp/red.fdb' user SYSDBA;
select id, s as s_after_reconnect from t order by id;
