create database '/tmp/triage-1509.fdb' user sysdba;
select 1 from rdb$database rows 0;
select 1 from rdb$database rows -1;
select 1 from rdb$database rows 2 to 1;
select 1 from rdb$database rows 0 to 5;
select 1 from rdb$database rows 1 to 0;
select 1 from rdb$database rows 5 to 5;
