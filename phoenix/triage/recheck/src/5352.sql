-- Issue 5352 (CORE5065) Altering a procedure called by another procedure doesn't recompile parent.
-- Our log: Fixed - with an attachment holding a transaction open, every attachment sees TEST CHANGED right after the commit.
-- Embedded Super mode allows one process per database, so the second attachment is EXECUTE STATEMENT ... ON EXTERNAL
-- (its transaction stays open as long as the isql transaction); the ALTER runs and commits in an autonomous transaction
-- while both stay open.
-- Expected: before: 'TEST INIT' in both; after the committed alter: 'TEST CHANGED' in the local attachment, in the
-- second attachment still inside its open transaction, and in a fresh connection.
create database '/tmp/r5352.fdb' user sysdba;
set term ^;
create procedure PR_TEST_CHILD returns (RESULT varchar(20)) as
begin
  result = 'TEST INIT';
  suspend;
end^
create procedure PR_TEST_PARENT returns (RESULT varchar(20)) as
begin
  select result from pr_test_child into :result;
  suspend;
end^
commit^
set term ;^
set list on;
select 'local before' tag, result from pr_test_parent;
set term ^;
execute block returns (tag varchar(40), result varchar(20), att int) as
begin
  tag = 'second att, tx stays open';
  execute statement 'select result, current_connection from pr_test_parent' on external '/tmp/r5352.fdb' as user 'SYSDBA' into :result, :att;
  suspend;
end^
execute block as
begin
  in autonomous transaction do
    execute statement 'create or alter procedure PR_TEST_CHILD returns (RESULT varchar(20)) as begin result = ''TEST CHANGED''; suspend; end';
end^
execute block returns (tag varchar(40), result varchar(20), att int) as
begin
  tag = 'second att, same open tx';
  execute statement 'select result, current_connection from pr_test_parent' on external '/tmp/r5352.fdb' as user 'SYSDBA' into :result, :att;
  suspend;
end^
set term ;^
select 'local, same tx as before' tag, result from pr_test_parent;
commit;
select 'local, new tx' tag, result from pr_test_parent;
connect '/tmp/r5352.fdb';
select 'new connection' tag, result from pr_test_parent;
