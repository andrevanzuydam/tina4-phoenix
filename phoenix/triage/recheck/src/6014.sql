-- Issue 6014: isql CONNECT (and CREATE DATABASE) followed by an inline '--' comment gives "Command error".
-- Our log: Fixed - CONNECT and CREATE DATABASE with -- or /* */ work (new FrontendParser).
-- Expected now: no "Command error"; each CONNECT reports the attachment works (select returns a row), final drop works.
set list on;
set echo on;
create database '/tmp/triage-6014.fdb' user 'SYSDBA' password 'masterkey'
;
drop database;
commit;
create database '/tmp/triage-6014.fdb' user 'SYSDBA' password 'masterkey' --
;
select 'after create --' as step from rdb$database;
commit;
connect '/tmp/triage-6014.fdb' user 'SYSDBA' password 'masterkey' --
;
select 'after connect --' as step from rdb$database;
commit;
connect '/tmp/triage-6014.fdb' user 'SYSDBA' password 'masterkey' /* block comment */
;
select 'after connect /* */' as step from rdb$database;
commit;
connect '/tmp/triage-6014.fdb' user 'SYSDBA' password 'masterkey'
;
drop database;
commit;
