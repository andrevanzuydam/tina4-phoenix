-- Issue 5918 (CORE-5652): a function/procedure created then rolled back stays cached; re-creating it runs the old body.
-- Reporter used FlameRobin (DDL not committed); hvlad reproduced in isql with AUTODDL OFF.
-- Log recorded: Fixed - the re-created function returns 2.
-- Expected: function 1, rollback, re-create returns 2 (and no "already exists"); procedure 1 then 2;
-- after rollback the function is not usable ("Function unknown").
create database '/tmp/triage-5918.fdb' user sysdba;
set autoddl off;
set term ^;
create function fnTest () returns integer as begin return 1; end^
set term ;^
select fnTest() as fn_first from rdb$database;
rollback;
select fnTest() as fn_after_rollback from rdb$database;
rollback;
set term ^;
create function fnTest () returns integer as begin return 2; end^
set term ;^
select fnTest() as fn_recreated from rdb$database;
rollback;
set term ^;
create or alter procedure spTest returns (Result integer) as begin :Result = 1; suspend; end^
set term ;^
select result as sp_first from spTest;
rollback;
set term ^;
create or alter procedure spTest returns (Result integer) as begin :Result = 2; suspend; end^
set term ;^
select result as sp_recreated from spTest;
rollback;
