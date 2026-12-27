-- Issue 6863: on a compound index (field1, field2), "field1 = 'X' and field2 = NULL" scans every row (10M fetches) while the single-column index does not.
-- Our log: Fixed - 1,000,000 rows: field1 = 'X' and field2 = null takes 12 fetches on the compound index, as the single-column one does.
-- Expected now (1,000,000 rows, not 10M): both selects return no rows, compound plan TESTT_F1F2_NDX, fetches about a dozen for each.
create database '/tmp/triage-6863.fdb' user sysdba;
CREATE TABLE TESTT ( FIELD1 VARCHAR(100), FIELD2 INTEGER );
COMMIT;
SET TERM ^ ;
EXECUTE BLOCK AS
DECLARE VARIABLE I INTEGER;
BEGIN
  I = 0;
  WHILE(I < 1000000) DO
  BEGIN
    INSERT INTO TESTT VALUES('QWERTYUIOP', NULL);
    I = I + 1;
  END
END ^
SET TERM ; ^
COMMIT;
CREATE INDEX TESTT_F1F2_NDX ON TESTT(FIELD1, FIELD2);
CREATE INDEX TESTT_F2_NDX ON TESTT(FIELD2);
COMMIT;
SET STATS ON;
SET PLAN ON;
SELECT * FROM TESTT WHERE FIELD1 = 'QWERTYUIOP' AND FIELD2 = NULL;
SELECT * FROM TESTT WHERE FIELD2 = NULL;
-- added after the first run (compound 17 fetches, single 12): repeat both warm, to see whether the 5 extra fetches are the first query's cold index-root reads
SELECT * FROM TESTT WHERE FIELD1 = 'QWERTYUIOP' AND FIELD2 = NULL;
SELECT * FROM TESTT WHERE FIELD2 = NULL;
SELECT * FROM TESTT WHERE FIELD1 = 'QWERTYUIOP' AND FIELD2 = NULL;
