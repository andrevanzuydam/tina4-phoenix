-- issue 9391: IN list of fractional numeric strings against an INTEGER column
create table t (n integer);
commit;
insert into t values (1); insert into t values (2); insert into t values (3);
commit;
set list off;
select 'IN' as q, n from t where n in ('1.5', '2.5') order by n;
select 'OR' as q, n from t where n = '1.5' or n = '2.5' order by n;
select 'IN1' as q, n from t where n in ('1.5') order by n;
