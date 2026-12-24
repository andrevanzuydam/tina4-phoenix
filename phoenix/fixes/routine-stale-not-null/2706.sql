-- issue 2706 (CORE-2280): a procedure that inserts NULL, after the column becomes nullable, same connection.
-- Expected: after DROP NOT NULL and a commit the procedure inserts NULL. Prediction: works on all.
create table t (id int, v int not null); commit;
set term ^;
create procedure p as begin insert into t values (1, null); end^
set term ;^
commit;
execute procedure p;
rollback;
alter table t alter v drop not null; commit;
execute procedure p; commit;
select count(*) as nulls from t where v is null;
