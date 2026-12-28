-- Expected: the first new body (20) survives a failed ALTER PACKAGE BODY: 20 in the transaction, after COMMIT and in a new attachment.
set autoddl off;
set term ^;
create package pk as begin function f returns integer; end^
create package body pk as begin function f returns integer as begin return 18; end end^
commit^
recreate package body pk as begin function f returns integer as begin return 20; end end^
recreate package body pk as begin function f returns integer as begin return (select no_such_column from rdb$database); end end^
select pk.f() as in_tx from rdb$database^
commit^
select pk.f() as after_commit from rdb$database^
connect '/tmp/red.fdb' user SYSDBA^
select pk.f() as new_attachment from rdb$database^
