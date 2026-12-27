create database '/tmp/triage-2149.fdb' user sysdba;
create table t (id int not null primary key, v int);
create index t_v on t (v);
insert into t values (1, 10);
commit;
set term ^;
create procedure p returns (n int) as begin select count(*) from t where v = 10 plan (t index (t_v)) into :n; suspend; end^
create trigger t_bi for t before insert as declare n int; begin select count(*) from t where id = new.id plan (t index (rdb$primary1)) into :n; end^
set term ;^
commit;
select * from p;
