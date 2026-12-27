-- Issue 5252: deadlock / read conflicts on DDL in one attachment after SET AUTODDL OFF and a procedure writing a read-only view.
-- Our log: Fixed - the COMMIT now gives the real reason, "cannot update read-only view", no deadlock.
-- Expected now: "cannot update read-only view" errors, no "deadlock" / "read conflicts with concurrent update",
--   CREATE TRIGGER and SHOW PROCEDURE SP_DUMMY work.
create or alter procedure sp_update as begin end;
create or alter view v_test(pid, f01) as select 1 pid, 2 f01 from rdb$database;
commit;
recreate table test1(id int primary key);
recreate table test2(id int primary key, pid int, f01 numeric(12,2));
commit;
create or alter view v_test as
select a.id as pid, b.f01
from test1 a left join test2 b on a.id=b.pid;
commit;
set autoddl off;
set term ^;
create or alter procedure sp_dummy as
    declare c int;
begin
    select count(*) from rdb$types into c;
end
^
-- commit ^
create or alter procedure sp_update as
begin
   update v_test set f01 = 1 where pid = 0;
end
^
set term ;^
commit;
set autoddl on;
set term ^;
create trigger test1_bi for test1 active before insert position 0 as
begin
  if (new.id is null) then execute procedure sp_dummy;
end
^
set term ;^
commit;
set list on;
set blob all;
select rdb$procedure_name, rdb$procedure_source from rdb$procedures;
show procedure sp_dummy;
