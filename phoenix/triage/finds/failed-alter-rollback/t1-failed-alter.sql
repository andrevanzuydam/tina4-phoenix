-- Expected (written before running, 5.0 behaviour): the first ALTER (20) stays after a second ALTER of the same function fails: 20 in the transaction, after COMMIT and in a new attachment.
-- Theory for master (review of the DROP PACKAGE BODY fix): CreateAlterFunctionNode's catch rolls back every uncommitted cache version of the transaction, so the cache keeps 18 while RDB$FUNCTIONS holds 20.
set autoddl off;
set term ^;
create function f returns integer as begin return 18; end^
commit^
alter function f returns integer as begin return 20; end^
select f() as after_first from rdb$database^
alter function f returns integer as begin return (select no_such_column from rdb$database); end^
select f() as in_tx from rdb$database^
commit^
select f() as after_commit from rdb$database^
connect '/tmp/red.fdb' user SYSDBA^
select f() as new_attachment from rdb$database^
