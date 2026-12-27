-- Issue 7754 "there is no index in table DOC with id 0" after DROP INDEX (expression index) in the same transaction.
-- Our log: Fixed - the SELECT after dropping the expression index works (count 1).
-- Expected: in a new connection, autoddl off, drop index then the select returns the one row; DML insert in the same
-- tx works too; no "no index ... with id 0".
create database '/tmp/r7754.fdb' user sysdba;
create table DOC(PAR_ID integer, EXC_ID integer, exe_name varchar(1000));
insert into DOC values(0, 1,'123r332');
commit;
CREATE INDEX DOC_INDEX ON DOC COMPUTED BY (upper(exe_name));
commit;
connect '/tmp/r7754.fdb';
set autoddl off;
drop index DOC_INDEX;
set list on;
select * from DOC where EXC_ID = 1;
select count(*) cnt from DOC where EXC_ID = 1;
insert into DOC values(5, 7,'1,h7j332');
commit;
select count(*) rows_after_commit, (select count(*) from rdb$indices where rdb$index_name = 'DOC_INDEX') doc_index_left from DOC;
