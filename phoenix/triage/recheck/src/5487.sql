-- Issue 5487: recursive CTE fails to compile when another part uses an alias equal to the recursive member name.
-- Our log: Fixed - the issue's query returns 1, 2, 3.
-- Expected now: three rows 1, 2, 3, no "Recursive CTE member (R) can refer itself only in FROM clause".
create database '/tmp/triage-5487.fdb' user sysdba;
with recursive
r as (
    select 1 as i from rdb$database
    union all
    select r.i+1 from r where r.i < 3
)
,g as (
  select r.i from r
)
, u as (
  select r.i from g as r
)
select * from u
;
