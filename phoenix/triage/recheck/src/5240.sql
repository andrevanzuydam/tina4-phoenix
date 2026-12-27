-- Issue 5240 (CORE4949) Duplicates in RDB$FORMATS.
-- Our log: Fixed - the attached scripts, run three times with real type changes, leave formats 1 and 2 only.
-- Attachments not downloaded; rebuilt from the description: one transaction changes a column type, then a DDL
-- statement in it fails (3.0+ rejects the broken procedure at CREATE time, not in DFW), and the transaction is
-- rolled back; three times, each in a new connection; then one real committed type change.
-- Expected: after the three rolled-back rounds RDB$FORMATS holds format 1 only; after the good alter formats 1 and 2,
-- one row each, no duplicate format numbers.
-- Part B (added after a first run showed it): same, but the transaction is COMMITTED after the failed DDL.
-- Expected B: the committed type change gets format 2 (RDB$RELATIONS.RDB$FORMAT = 2) and a 15-char value fits.
create database '/tmp/r5240.fdb' user sysdba;
create table t (id int, s varchar(10), d int);
insert into t values (1, 'a', 7);
insert into t values (2, 'b', 7);
commit;
set autoddl off;
set term ^;
alter table t alter s type varchar(20)^
create procedure p_broken returns (x int) as begin select no_such_col from t into :x; suspend; end^
rollback^
connect '/tmp/r5240.fdb'^
set autoddl off^
alter table t alter s type varchar(30)^
create procedure p_broken returns (x int) as begin select no_such_col from t into :x; suspend; end^
rollback^
connect '/tmp/r5240.fdb'^
set autoddl off^
alter table t alter s type varchar(40)^
create procedure p_broken returns (x int) as begin select no_such_col from t into :x; suspend; end^
rollback^
set term ;^
connect '/tmp/r5240.fdb';
set list on;
select 'A: after 3 rolled-back rounds' tag, f.rdb$format, count(*) cnt from rdb$formats f join rdb$relations r on r.rdb$relation_id = f.rdb$relation_id where r.rdb$relation_name = 'T' group by f.rdb$format order by 2;
alter table t alter s type varchar(50);
commit;
select 'A: after a good alter' tag, f.rdb$format, count(*) cnt from rdb$formats f join rdb$relations r on r.rdb$relation_id = f.rdb$relation_id where r.rdb$relation_name = 'T' group by f.rdb$format order by 2;
-- Part B
create table t2 (id int, s varchar(10), d int);
insert into t2 values (1, 'a', 7);
insert into t2 values (2, 'b', 7);
commit;
set autoddl off;
alter table t2 alter s type varchar(20);
create unique index t2_d_unq on t2 (d);
commit;
connect '/tmp/r5240.fdb';
set list on;
select 'B: committed after failed DDL' tag, r.rdb$format cur_format, (select f.rdb$field_length from rdb$relation_fields rf join rdb$fields f on f.rdb$field_name = rf.rdb$field_source and f.rdb$schema_name = rf.rdb$field_source_schema_name where rf.rdb$relation_name = 'T2' and rf.rdb$field_name = 'S') s_len_in_rdb_fields from rdb$relations r where r.rdb$relation_name = 'T2';
insert into t2 values (3, 'aaaaaaaaaaaaaaa', 1);
commit;
select count(*) rows_t2 from t2;
