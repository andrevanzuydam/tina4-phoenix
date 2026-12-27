-- Issue 5371: SELECT a.RECORDID FROM ARTRANS (246,000 rows, BLOB SUB_TYPE 0 of 20 bytes) takes ~20 s; with a VARCHAR column it is fast.
-- Our log: Fixed - 246,000 rows: 0.046 s with the blob, 0.051 s with VARCHAR.
-- Expected now (embedded, warm cache): count(*) and the RECORDID-only scan take well under 1 s on both tables, the blob table no slower
--   in any real sense than the VARCHAR one, also after first selecting the blob column (the reporter's later sequence).
create database '/tmp/triage-5371.fdb' user sysdba;
CREATE TABLE ARTRANS ( RECORDID Integer NOT NULL, DESCRIPTION Blob sub_type 0 );
CREATE TABLE ARTRANS_V ( RECORDID Integer NOT NULL, DESCRIPTION varchar(20) character set octets );
commit;
set term ^;
execute block as declare i int = 0; begin
  while (i < 246000) do begin
    insert into artrans values (:i, cast('01234567890123456789' as blob sub_type 0));
    insert into artrans_v values (:i, '01234567890123456789');
    i = i + 1;
  end
end^
set term ;^
commit;
CREATE UNIQUE INDEX IDX_ARTRANSRecID ON ARTRANS (RECORDID);
CREATE UNIQUE INDEX IDX_ARTRANSVRecID ON ARTRANS_V (RECORDID);
commit;
-- warm both tables once
select count(*) from artrans;
select count(*) from artrans_v;
set stats on;
set plan on;
select count(*) as blob_count from artrans a;
select count(*) as varchar_count from artrans_v a;
out /dev/null;
SELECT a.RECORDID FROM ARTRANS a;
out;
select 'above: recordid scan, blob table' as label from rdb$database;
out /dev/null;
SELECT a.RECORDID FROM ARTRANS_V a;
out;
select 'above: recordid scan, varchar table' as label from rdb$database;
-- reporter's later sequence: select the blob column first, then RECORDID only, same connection
out /dev/null;
SELECT a.RECORDID, a.DESCRIPTION FROM ARTRANS a;
SELECT a.RECORDID FROM ARTRANS a;
out;
select 'above: recordid scan after blob select' as label from rdb$database;
