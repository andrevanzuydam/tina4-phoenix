create database '/tmp/triage-5011.fdb' user sysdba;
set list on;
-- 5011
with
x as (select 1 i from rdb$database),
y as (select i from x)
select * from y as x;
