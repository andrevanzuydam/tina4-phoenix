-- Issue 5121 (CORE-4824): result of MERGE depends on the plan when several source rows match one target.
-- Log recorded: Fixed - both plans raise "Multiple source records cannot match the same target".
-- Expected: hash plan and the forced JOIN/INDEX plan: the MERGE fails with that error; the rows stay as before (x = 1,0,1).
create database '/tmp/triage-5121.fdb' user sysdba;
set list off;
recreate table t(id int, x int, y int);
commit;
insert into t (id, x, y) values (1, 1, 1);
insert into t (id, x, y) values (3, 1, 0);
insert into t (id, x, y) values (2, 0, 2);
commit;
-- Test 1: without index
set plan on;
merge into t using t s on t.x=s.x when matched then update set t.x = t.x + s.y, t.y = t.y - s.x;
set plan off;
select 'after_merge_noidx' msg, t.* from t order by id;
rollback;
-- Test 2: with index t_x
create index t_x on t(x);
commit;
set plan on;
merge into t using t s on t.x=s.x when matched then update set t.x = t.x + s.y, t.y = t.y - s.x;
set plan off;
select 'after_merge_idx' msg, t.* from t order by id;
rollback;
-- Test 3: the reporter's JOIN (S NATURAL, T INDEX (T_X)) plan, forced (the optimizer now picks HASH on its own)
set plan on;
merge into t using t s on t.x=s.x when matched then update set t.x = t.x + s.y, t.y = t.y - s.x plan join (s natural, t index (t_x));
set plan off;
select 'after_merge_join' msg, t.* from t order by id;
rollback;
