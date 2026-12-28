-- Expected: the first ALTER (20) survives the failed second one: 20 in the transaction, after COMMIT and in a new attachment.
set autoddl off;
set term ^;
create procedure p returns (r integer) as begin r = 18; suspend; end^
commit^
alter procedure p returns (r integer) as begin r = 20; suspend; end^
alter procedure p returns (r integer) as begin r = (select no_such_column from rdb$database); suspend; end^
select r as in_tx from p^
commit^
select r as after_commit from p^
connect '/tmp/red.fdb' user SYSDBA^
select r as new_attachment from p^
