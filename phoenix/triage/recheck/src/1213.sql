create database '/tmp/triage-1213.fdb' user sysdba;
set list on;
-- 1213
select count(*) as c_1213 from rdb$database where bin_and(2, 2 + 4) <> 0;
