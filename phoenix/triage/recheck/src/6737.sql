-- Issue 6737: CAST of a float to a short string gives string truncation; not the standard's shortest form.
-- Our log: the truncation error is gone: cast(0e0 as varchar(5)) gives 0.00. Still not the standard's shortest form (0E0).
-- Expected now: 0e0 -> '0.00' (not '0E0'), 1e0 -> a 5-char value, no truncation error; 10e0 as char(20) not '1.0E1'.
set list on;
select cast(0e0 as varchar(5)) z from rdb$database;
select cast(1e0 as varchar(5)) o from rdb$database;
select cast(10e0 as char(20)) t from rdb$database;
select cast(0e0 as varchar(30)) z30 from rdb$database;
