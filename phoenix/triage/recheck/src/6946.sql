-- Issue 6946 Failed ALTER TABLE ADD <C> NOT NULL leads to a wrong error (on missing column C) in later DML.
-- Our log: Fixed - after the failed `add y int not null` and rollback, the INSERT reports the TEST_PK violation, and a
-- valid INSERT works, no reconnect.
-- Expected: ALTER fails "Cannot make field Y ... NOT NULL because there are NULLs present"; INSERT (1,1) fails with
-- violation of PRIMARY or UNIQUE KEY constraint "TEST_PK"; INSERT (2,2) succeeds; count = 2. No "validation error ... Y".
create database '/tmp/r6946.fdb' user sysdba;
recreate table test(id int, x int, constraint test_pk primary key(id) );
insert into test(id, x) values(1, 1);
commit;
set echo on;
alter table test add y int not null;
rollback;
insert into test(id, x) values(1, 1);
commit;
insert into test(id, x) values(2, 2);
commit;
set echo off;
set list on;
select count(*) rows_in_test from test;
select count(*) y_columns from rdb$relation_fields where rdb$relation_name = 'TEST' and rdb$field_name = 'Y';
