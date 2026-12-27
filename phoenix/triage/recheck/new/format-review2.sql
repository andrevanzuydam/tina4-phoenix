-- Review 2 finding 1 (written first): a view's trigger must fire once per insert after the redo.
-- AUTODDL OFF: ALTER VIEW v; a CREATE PROCEDURE that inserts into v and then fails (unknown column later
-- in its body) scans v inside its savepoint; then insert into v and count the trigger's firings.
-- Expected on a correct engine: FIRED 1 for one insert, in the same transaction and after commit.
set autoddl off;
set list on;
create table t (id int, s varchar(10));
create view v as select id, s from t;
create sequence g;
set term ^;
create trigger v_bi for v before insert as
begin
  rdb$set_context('USER_SESSION', 'FIRED', coalesce(cast(rdb$get_context('USER_SESSION', 'FIRED') as int), 0) + 1);
  insert into t values (new.id, new.s);
end^
set term ;^
commit;
alter view v as select id, s from t where id > 0;
set term ^;
create procedure p as begin insert into v values (1, 'a'); select nosuch from t into :x; end^
set term ;^
insert into v values (2, 'b');
select rdb$get_context('USER_SESSION', 'FIRED') as fired_in_tx, (select count(*) from t) as rows_t from rdb$database;
commit;
select rdb$set_context('USER_SESSION', 'FIRED', 0) from rdb$database;
insert into v values (3, 'c');
select rdb$get_context('USER_SESSION', 'FIRED') as fired_after_commit, (select count(*) from t) as rows_t from rdb$database;
