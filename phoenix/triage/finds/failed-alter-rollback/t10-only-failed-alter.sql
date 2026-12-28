-- Expected: a failed ALTER with no earlier one keeps the committed body, 18, everywhere (as on master).
set autoddl off;
set term ^;
create function f returns integer as begin return 18; end^
commit^
alter function f returns integer as begin return (select no_such_column from rdb$database); end^
select f() as in_tx from rdb$database^
commit^
select f() as after_commit from rdb$database^
connect '/tmp/red.fdb' user SYSDBA^
select f() as new_attachment from rdb$database^
