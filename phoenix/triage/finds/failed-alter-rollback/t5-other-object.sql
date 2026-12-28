-- Control. Expected: a failed ALTER of g doesn't touch the earlier ALTER of f: f gives 20 everywhere.
set autoddl off;
set term ^;
create function f returns integer as begin return 18; end^
create function g returns integer as begin return 1; end^
commit^
alter function f returns integer as begin return 20; end^
alter function g returns integer as begin return (select no_such_column from rdb$database); end^
select f() as in_tx from rdb$database^
commit^
select f() as after_commit from rdb$database^
connect '/tmp/red.fdb' user SYSDBA^
select f() as new_attachment from rdb$database^
