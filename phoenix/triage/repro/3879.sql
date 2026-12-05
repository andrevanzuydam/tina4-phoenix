create database '/tmp/triage-3879.fdb' user sysdba;
set list on;
-- 3879
select 1 q1 from rdb$database where 'abc' similar to 'a%?';
select 1 q2 from rdb$database where 'abc' similar to 'a%*';
select 1 q3 from rdb$database where 'abc' similar to 'a%+';
select 1 q4 from rdb$database where 'abc' similar to 'a%{1,2}';
