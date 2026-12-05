create database '/tmp/triage-1496.fdb' user sysdba;
create table t1 (f1 integer, f2 integer default 1);
set term ^;
create procedure p1 as begin insert into t1(f1) values (0); end^
set term ;^
commit;
execute procedure p1;
alter table t1 alter f2 set default 2;
commit;
insert into t1(f1) values (1);
execute procedure p1;
commit;
select * from t1;
