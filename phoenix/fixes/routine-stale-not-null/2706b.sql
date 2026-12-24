-- issue 2706, the cause: after DROP NOT NULL, which of these still refuse NULL in the same attachment?
-- Expected (no bug): all four insert. Prediction from 2706.sql: the procedure run before the ALTER refuses
-- (its compiled INSERT keeps the old NOT NULL check); a plain INSERT, a procedure first run after the ALTER,
-- and the old procedure in a new attachment insert.
create table t (id int, v int not null); create table t2 (id int, v int not null); commit;
set term ^;
create procedure p as begin insert into t values (1, null); end^
create procedure p2 as begin insert into t2 values (1, null); end^
set term ;^
commit;
execute procedure p;
rollback;
alter table t alter v drop not null; alter table t2 alter v drop not null; commit;
insert into t values (10, null);
execute procedure p;
execute procedure p2;
commit;
connect '/tmp/red.fdb' user sysdba;
execute procedure p;
commit;
select id, v from t order by id;
select id, v from t2;
