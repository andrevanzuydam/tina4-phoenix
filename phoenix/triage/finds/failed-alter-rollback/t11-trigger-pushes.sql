-- Review's case. Expected: the second ALTER fails in its AFTER trigger, which first altered the domain of
-- f's parameter (a cache version of f stacked on the statement's own); the first ALTER (20) stands everywhere
-- and the parameter's domain is INTEGER again.
set autoddl off;
set term ^;
create domain d integer^
create function f(a d) returns integer as begin return 18; end^
create exception boom 'boom'^
create trigger trg after alter function as
begin
    if (rdb$get_context('USER_SESSION', 'BOOM') = '1') then
    begin
        execute statement 'alter domain d type bigint';
        exception boom;
    end
end^
commit^
alter function f(a d) returns integer as begin return 20; end^
select rdb$set_context('USER_SESSION', 'BOOM', '1') from rdb$database^
alter function f(a d) returns integer as begin return 21; end^
select f(1) as in_tx from rdb$database^
commit^
select f(1) as after_commit from rdb$database^
select rdb$field_type as d_type from rdb$fields where rdb$field_name = 'D'^
connect '/tmp/red.fdb' user SYSDBA^
select f(1) as new_attachment from rdb$database^
