-- lost-format: where does the format change go? Expected (theory): RDB$FORMAT moves only at COMMIT; a failed
-- CREATE INDEX in between makes the COMMIT skip the format change; a successful one doesn't.
set autoddl off;
set list on;
create table t (id int, s varchar(10));
create table u (id int, s varchar(10));
create table v (id int, s varchar(10));
commit;
insert into t values (1, 'a'); insert into t values (2, 'a');
insert into u values (1, 'a'); insert into u values (2, 'a');
insert into v values (1, 'a'); insert into v values (2, 'a');
commit;
-- T: alter, then a failing unique index
alter table t alter s type varchar(20);
select 'T after alter' as step, rdb$format from rdb$relations where rdb$relation_name = 'T';
create unique index t_s on t (s);
select 'T after failed index' as step, rdb$format from rdb$relations where rdb$relation_name = 'T';
-- U: alter, then a working index
alter table u alter s type varchar(20);
create index u_s on u (s);
-- V: alter, then a failing DDL on another table
alter table v alter s type varchar(20);
create unique index u_s2 on u (s);
commit;
select trim(rdb$relation_name) as tab, rdb$format from rdb$relations where rdb$relation_name in ('T','U','V') order by 1;
select trim(rdb$relation_name) as tab, count(*) as formats from rdb$formats f join rdb$relations r on r.rdb$relation_id = f.rdb$relation_id where rdb$relation_name in ('T','U','V') group by 1 order by 1;
