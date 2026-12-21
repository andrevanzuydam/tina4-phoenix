create table t (a int, b varchar(5)); commit;
insert into t values (null, null); commit;
alter table t alter a set not null;
commit;
select * from t;
alter table t add c int not null; commit;
select * from t;
insert into t (b) values ('x');
