-- Issues 5955 (CORE5689) / 5956 (CORE5690) crash on a table "renamed" by UPDATE RDB$RELATIONS.
-- Our log: Can't happen any more - UPDATE of RDB$RELATIONS is refused since 3.0.
-- Expected: the UPDATE fails (no permission to update system table / read-only); STEPONE still there; CRASH unknown;
-- no crash of isql or the engine on select distinct * / select *.
create database '/tmp/r5955.fdb' user sysdba;
create table stepone (dummy integer);
commit;
update rdb$relations set rdb$relation_name = 'CRASH' where rdb$relation_name = 'STEPONE';
commit;
select distinct * from crash;
select * from crash;
set list on;
select count(*) stepone_rows_in_rdb_relations from rdb$relations where rdb$relation_name = 'STEPONE';
select distinct * from stepone;
select 'isql still alive' alive from rdb$database;
