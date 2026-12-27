-- Review 2 finding 2 (written first): ALTER TYPE, then an ALTER that adds a column, a CHECK and a UNIQUE
-- constraint and fails on duplicates. Expected: after it, in the same transaction and after COMMIT,
-- the table has columns ID and S only, no CHECK runs, S takes 15 characters; format 2.
set autoddl off;
set list on;
create table t (id int, s varchar(10));
commit;
insert into t values (1, 'a'); insert into t values (2, 'a');
commit;
alter table t alter s type varchar(20);
alter table t add c int, add constraint ck check (c > 0), add constraint uq unique (s);
insert into t (id, s) values (3, '123456789012345');
select count(*) as rows_in_tx from t;
commit;
connect '/tmp/red.fdb' user SYSDBA;
set list on;
select rdb$format as t_format, (select count(*) from rdb$relation_fields where rdb$relation_name = 'T') as t_fields, (select count(*) from rdb$relation_constraints where rdb$relation_name = 'T') as t_constraints from rdb$relations where rdb$relation_name = 'T';
insert into t (id, s) values (4, '123456789012345');
select * from t order by id;
