-- Expected: the failed CREATE leaves nothing behind; the good CREATE that follows gives 5 in the transaction, after COMMIT and in a new attachment.
set autoddl off;
set term ^;
create function h returns integer as begin return (select no_such_column from rdb$database); end^
create function h returns integer as begin return 5; end^
select h() as in_tx from rdb$database^
commit^
select h() as after_commit from rdb$database^
connect '/tmp/red.fdb' user SYSDBA^
select h() as new_attachment from rdb$database^
