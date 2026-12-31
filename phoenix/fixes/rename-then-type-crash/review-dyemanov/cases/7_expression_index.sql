-- 7_expression_index.sql: finding 8. Expected: the INSERT works and each pair of counts matches
create database 'r.fdb' default character set utf8;
create table t (id int, v varchar(20) character set win1250);
create index t_x on t computed by (upper(v));
commit;
insert into t values (1, 'žába');
commit;
alter table t alter v type varchar(20) character set utf8;
commit;
insert into t values (2, 'Привет');
commit;
select count(*) from t where upper(v) = 'ŽÁBA' plan (t index (t_x));
select count(*) from t where upper(v) = 'ŽÁBA' plan (t natural);
select count(*) from t where upper(v) = 'ПРИВЕТ' plan (t index (t_x));
select count(*) from t where upper(v) = 'ПРИВЕТ' plan (t natural);
