-- Issue 6109 (CORE-5848): nested aggregation count(sum((select sum(...)))) is allowed.
-- Log recorded: Fixed - "Nested aggregate and window functions are not allowed".
-- Expected: the query fails with that error, no result row.
create database '/tmp/triage-6109.fdb' user sysdba;
set list on;
with
rf as (
    select 1 as p from rdb$database union all
    select 3 from rdb$database union all
    select 5 from rdb$database union all
    select 7 from rdb$database
)
,dual as (
    select 1 x from rdb$database
)
select
    count(
        sum (
            (select sum(rf.p) from rf)
        )
    )
from dual;
