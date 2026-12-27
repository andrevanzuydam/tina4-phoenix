-- Issue 5626 (CORE-5353): exception parameter shows the value complemented to 65536 after a numeric overflow.
-- Log recorded: Fixed - the failed assignment leaves the old value (33), no -32536.
-- Expected: block 1 "*** null ***"; blocks 2 and 3 "Invalid value detected: 33"; no -32536 anywhere.
create database '/tmp/triage-5626.fdb' user sysdba;
recreate exception foo 'Invalid value detected: @1';
commit;
set list on;
set term ^;
execute block as
    declare x smallint;
begin
    x = 33000;
    when any do
        begin
            exception foo using(:x);
        end
end
^
execute block as
    declare x smallint = 33;
begin
    x = 33000;
    when any do
        begin
            exception foo using(:x);
        end
end
^
execute block as
    declare x smallint = 33;
begin
    x = x * 1000;
    when any do
        begin
            exception foo using(:x);
        end
end
^
set term ;^
select 33000 - 65536 from rdb$database;
