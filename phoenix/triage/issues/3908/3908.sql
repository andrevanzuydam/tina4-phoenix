create database '/tmp/triage-3908.fdb' user sysdba;
set list on;
-- 3908
create table fu (fubar integer, keyname varchar(10));
insert into fu (keyname) values ('fuie');
update fu set fubar = fubar + 2;
select fubar f_3908 from fu;
