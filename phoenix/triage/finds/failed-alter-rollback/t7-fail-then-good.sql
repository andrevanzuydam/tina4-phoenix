-- Expected: the last good ALTER (21) wins: 21 in the transaction, after COMMIT and in a new attachment.
set autoddl off;
set term ^;
create function f returns integer as begin return 18; end^
commit^
alter function f returns integer as begin return 20; end^
alter function f returns integer as begin return (select no_such_column from rdb$database); end^
alter function f returns integer as begin return 21; end^
select f() as in_tx from rdb$database^
commit^
select f() as after_commit from rdb$database^
connect '/tmp/red.fdb' user SYSDBA^
select f() as new_attachment from rdb$database^
