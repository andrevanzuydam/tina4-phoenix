-- issue 9390: expression index on numeric/DATE expression used for STARTING WITH
set list off;
create table t_num (n integer);
create table t_date (d date);
commit;
insert into t_num values (1); insert into t_num values (10); insert into t_num values (12); insert into t_num values (2);
insert into t_date values (date '2025-01-15');
commit;
select 'natural' as q, n from t_num where (n + 0) starting with '1' order by n;
select 'natural' as q, d from t_date where (d + 0) starting with '2025';
create index idx_num on t_num computed by (n + 0);
create index idx_date on t_date computed by (d + 0);
commit;
set plan on;
select 'indexed' as q, n from t_num where (n + 0) starting with '1' order by n;
select 'indexed' as q, d from t_date where (d + 0) starting with '2025';
