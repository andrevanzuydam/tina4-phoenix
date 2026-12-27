-- Issue 5434: cast of text with more than nine digits to INTEGER / DECIMAL(9,2) -> numeric value out of range.
-- Our log: Fixed - cast('25992.90000' as integer) gives 25993, and to DECIMAL(9,2) with 15 digits works.
-- Expected now: 25993, 25993, 25992.90, 1234567.12; no error.
set list on;
select cast('25992.90000' as integer) a from rdb$database;
select cast('25992.9000' as integer) b from rdb$database;
select cast('25992.9000000000' as decimal(9,2)) c from rdb$database;
select cast('1234567.12345678' as decimal(9,2)) d15 from rdb$database;
-- Added after the first run (d15 failed): probe which inputs overflow. Expected from the log's "Fixed": all succeed.
select cast('1234567.12' as decimal(9,2)) p1 from rdb$database;
select cast('1234567.1234' as decimal(9,2)) p2_11digits from rdb$database;
select cast('25992.900000000000' as decimal(9,2)) p3_zero_padded from rdb$database;
select cast('25992.90001' as integer) p4_10digits from rdb$database;
select cast('0.1234567891' as integer) p5_10digits from rdb$database;
select cast('1.1234567891' as integer) p6_11digits from rdb$database;
select cast('1234567.1234' as decimal(18,2)) p7_bigint_target from rdb$database;
