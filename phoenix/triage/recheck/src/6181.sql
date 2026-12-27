-- Issue 6181: CREATE OR ALTER FUNCTION over a legacy (external UDF) function keeps RDB$LEGACY_FLAG = 1.
-- Our log: Fixed - the flag is 0 afterwards and the function runs.
-- Expected now: flag 1 after DECLARE EXTERNAL FUNCTION, 0 after CREATE OR ALTER FUNCTION as PSQL; the function returns 42.
create database '/tmp/triage-6181.fdb' user sysdba;
declare external function f6181 integer returns integer by value entry_point 'IB_UDF_abs' module_name 'ib_udf';
commit;
set list on;
select rdb$function_name, rdb$legacy_flag, rdb$module_name from rdb$functions where rdb$function_name = 'F6181';
set term ^;
create or alter function f6181 (x integer) returns integer as begin return x; end^
set term ;^
commit;
select rdb$function_name, rdb$legacy_flag, rdb$module_name from rdb$functions where rdb$function_name = 'F6181';
select f6181(42) as result from rdb$database;
