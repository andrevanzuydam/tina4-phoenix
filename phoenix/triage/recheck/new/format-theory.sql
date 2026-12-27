-- Theory test (written first): a SELECT on T between the ALTER and the failing CREATE INDEX loads T outside any
-- statement savepoint, so the new format is made there and survives. Expected: T format 2 (T2 without the SELECT: 1).
set autoddl off;
set list on;
create table t (id int, s varchar(10));
create table t2 (id int, s varchar(10));
commit;
insert into t values (1, 'a'); insert into t values (2, 'a');
insert into t2 values (1, 'a'); insert into t2 values (2, 'a');
commit;
alter table t alter s type varchar(20);
alter table t2 alter s type varchar(20);
select count(*) as loads_t from t;
create unique index t_s on t (s);
create unique index t2_s on t2 (s);
commit;
select trim(rdb$relation_name) as tab, rdb$format from rdb$relations where rdb$relation_name in ('T','T2') order by 1;
