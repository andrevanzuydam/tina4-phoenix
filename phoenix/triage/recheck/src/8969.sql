-- Issue 8969: a local temporary table can't be used in the transaction that created it ("table PUBLIC.T1 is not defined").
-- Our log: Fixed upstream (asfernandes: 263e09d6c0, in our base); the issue's script selects and inserts fine.
-- Expected now: COUNT from MON$LOCAL_TEMPORARY_TABLES = 1, SELECT * FROM T1 works (no rows), INSERT works, then 1 row.
SET AUTODDL OFF;
CREATE LOCAL TEMPORARY TABLE T1 (ID INT) ON COMMIT PRESERVE ROWS;
SELECT COUNT(*) FROM MON$LOCAL_TEMPORARY_TABLES;
SELECT * FROM T1;
INSERT INTO T1 VALUES (1);
SELECT * FROM T1;
COMMIT;
