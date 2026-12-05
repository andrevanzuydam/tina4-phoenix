-- #1249: ORDER BY / GROUP BY on a blob should be rejected when the statement is prepared
create table t (b blob sub_type text, i int);
insert into t values ('b', 1);
insert into t values ('a', 2);
commit;
select i from t order by b;
select b, count(*) from t group by b;
