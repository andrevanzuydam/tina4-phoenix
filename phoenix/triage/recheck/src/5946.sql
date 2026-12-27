-- Issue 5946: recreating master/detail tables whose PK/FK columns differ in charset (UTF8 vs WIN1251) under autoddl off crashes on commit (partner index description not found, bugcheck).
-- Our log: Fixed - no crash, the commit goes through.
-- Expected now: commit and rollback give no I/O error or bugcheck; the FK exists afterwards; a later statement still works.
create database '/tmp/triage-5946.fdb' user sysdba;
recreate table test_cs__detail(x int);
recreate table test_cs__master(x int);
commit;
set autoddl off;
recreate table test_cs__master (
    str_pk varchar(32) character set UTF8 not null,
    primary key (str_pk) using index test_s_master_pk
);
recreate table test_cs__detail (
    str_pk varchar(32) character set WIN1251 not null,
    foreign key (str_pk) references test_cs__master (str_pk)
);
set echo on;
commit;
rollback;
set echo off;
set list on;
select rdb$relation_name, rdb$constraint_type from rdb$relation_constraints where rdb$relation_name starting with 'TEST_CS' order by 1, 2;
select 'alive' as status from rdb$database;
