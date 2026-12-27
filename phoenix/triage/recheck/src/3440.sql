create database '/tmp/triage-3440.fdb' user sysdba;
-- 3440
set autoddl off;
create table test_table (id integer);
create view test_view (t) as select id from test_table;
create view test2_view (t2) as select t from test_view;
commit;
alter view test2_view (t2) as select cast(null as integer) from rdb$database;
alter view test_view (t) as select cast(null as integer) from rdb$database;
commit;
select 'ok_3440' from rdb$database;
set list on;
select trim(rdb$relation_name) v, cast(rdb$view_source as varchar(80)) src from rdb$relations where rdb$relation_name in ('TEST_VIEW','TEST2_VIEW') order by 1;
