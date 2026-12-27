-- Issue 6022 (CORE5759) "context already in use" (BLR error) with a CTE and an IN subquery used twice.
-- Our log: Fixed - the issue's query and EXISTS/ANY variants work.
-- Expected: each query returns one row (1, 1, 0 / 1, 1, 0), no BLR error.
create database '/tmp/r6022.fdb' user sysdba;
set list on;
with info as (
    select iif(1 in (select 1 as x from rdb$database), 1, 0) as flag
    from rdb$database
)
select iif(info.flag > 0, 1, 1) as a, iif(info.flag > 0, 1, 1) as b, 0 as c from info;
with info as (
    select iif(1 in (select 1 as x from rdb$database), 1, 0) as flag
    from rdb$database
)
select info.flag as a, info.flag as b, 0 as c from info;
with info as (
    select iif(exists (select 1 as x from rdb$database), 1, 0) as flag from rdb$database
)
select info.flag as a, info.flag as b, 0 as c from info;
with info as (
    select iif(1 = any (select 1 as x from rdb$database), 1, 0) as flag from rdb$database
)
select info.flag as a, info.flag as b, 0 as c from info;
