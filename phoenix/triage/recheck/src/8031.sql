-- Issue 8031: ALTER DOMAIN to a wider VARCHAR succeeds but the expression index on it then raises string truncation.
-- Log recorded: Fixed - after varchar(5) -> varchar(20), the update works and the expression index finds the row,
-- in the same and a new connection.
-- Expected: UPDATE changes 2 rows with no error; plan uses IXAE_REGION__NAME and finds '1234567890' (1 row) before and after reconnect.
create database '/tmp/triage-8031.fdb' user sysdba;
CREATE DOMAIN DOMAIN_REGION VARCHAR(5);
CREATE TABLE REGION (NAME DOMAIN_REGION);
CREATE INDEX IXAE_REGION__NAME ON REGION COMPUTED BY(UPPER(NAME));
commit;
INSERT INTO REGION(NAME) VALUES('12345');
INSERT INTO REGION(NAME) VALUES('abcde');
commit;
ALTER DOMAIN DOMAIN_REGION TYPE VARCHAR(20);
commit;
set count on;
UPDATE REGION SET NAME = NAME || '67890';
commit;
set count off;
set plan on;
select name as same_conn from region where upper(name) = '1234567890';
select name as same_conn2 from region where upper(name) = 'ABCDE67890';
set plan off;
connect '/tmp/triage-8031.fdb' user sysdba;
set plan on;
select name as new_conn from region where upper(name) = '1234567890';
set plan off;
insert into region values ('x2345678901234567890');
commit;
set plan on;
select name as new_conn_long from region where upper(name) = 'X2345678901234567890';
