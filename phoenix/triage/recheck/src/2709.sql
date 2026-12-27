create database '/tmp/triage-2709.fdb' user sysdba;
-- 2709
set autoddl off;
create table test_cs__master (str_pk varchar(32) character set unicode_fss not null, primary key (str_pk));
create table test_cs__detail (str_pk varchar(32) character set win1251 not null, foreign key (str_pk) references test_cs__master (str_pk));
commit;
commit;
rollback;
set autoddl on;
select 'alive_2709' from rdb$database;
set list on;
select trim(rdb$constraint_name) c, trim(rdb$constraint_type) t, trim(rdb$relation_name) r from rdb$relation_constraints where rdb$relation_name starting 'TEST_CS';
