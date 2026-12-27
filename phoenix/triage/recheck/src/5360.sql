-- Issue 5360: RPAD and LPAD with computed length in one statement -> "block size exceeds implementation restriction".
-- Our log: Fixed - no "block size exceeds implementation restriction" (6.0's longer strings).
-- Expected now: one row, RPAD = 'hola-------', LPAD = ';;;;;hola', no error.
set list on;
SELECT  RPAD('hola',CHAR_LENGTH('hola')+7,'-') as rpad,
        LPAD('hola',CHAR_LENGTH('hola')+5,';') as lpad
FROM rdb$database;
