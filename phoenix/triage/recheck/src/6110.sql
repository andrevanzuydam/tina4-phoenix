-- Issue 6110: after ALTER FUNCTION FUN2 changes its result type (CHAR(2) -> CHAR(50)), calling dependent FUN1 crashes the server (UTF8, 16K page).
-- Our log: Fixed - no crash; the old connection gets "Statement format outdated", a new one recompiles and reports the real truncation (58 into CHAR(26)).
-- Expected now: first select: truncation "expected length 2, actual 4" in FUN2; after the ALTER, same connection: "Statement format outdated" (or similar, no crash);
--   after reconnect: string truncation "expected length 26, actual 58" at FUN1; isql keeps running.
create database '/tmp/triage-6110.fdb' user sysdba page_size 16384 default character set utf8;
SET TERM ^ ;
CREATE FUNCTION FUN2(A CHAR(8), B CHAR(4), C CHAR(12)) RETURNS CHAR(2)
AS
DECLARE VARIABLE VAR_RESULT VARCHAR(50);
BEGIN
  VAR_RESULT = A || B || C;
  IF (char_length(VAR_RESULT)=20) then
    VAR_RESULT = '21312321';
  RETURN VAR_RESULT;
END^
SET TERM ; ^
SET TERM ^ ;
CREATE FUNCTION FUN1(A CHAR(8), B CHAR(4), C CHAR(12)) RETURNS CHAR(26)
AS
BEGIN
  RETURN FUN2(A, B, C) || A;
END^
SET TERM ; ^
commit;
SELECT FUN1('1020', '2080', '000625180347'), FUN2('1020', '2080', '000625180347') FROM RDB$DATABASE;
commit;
SET TERM ^ ;
ALTER FUNCTION FUN2(A CHAR(8), B CHAR(4), C CHAR(12)) RETURNS CHAR(50)
AS
DECLARE VARIABLE VAR_RESULT VARCHAR(50);
BEGIN
  VAR_RESULT = '1020208000062518034721312321';
  RETURN VAR_RESULT;
END^
SET TERM ; ^
commit;
SELECT FUN1('1020', '2080', '000625180347') FROM RDB$DATABASE;
commit;
connect '/tmp/triage-6110.fdb' user sysdba;
SELECT FUN1('1020', '2080', '000625180347') FROM RDB$DATABASE;
select 'alive' as status from rdb$database;
