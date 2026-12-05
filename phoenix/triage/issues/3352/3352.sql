create database '/tmp/triage-3352.fdb' user sysdba;
set list on;
-- 3352
create table test (id varchar(100), longitude numeric(11,8), latitude numeric(10,8));
insert into test values ('IT', 14.528778, 41.218463);
select acos((sin(latitude*(0.0174532925)) * sin(0.71939789)) + (cos(latitude*(0.0174532925)) * cos(0.71939789) * cos(0.25357501 - (longitude*(0.0174532925))))) * 6371 as d_3352 from test;
commit;
select acos(1) a1, acos(-1) am1 from rdb$database;
