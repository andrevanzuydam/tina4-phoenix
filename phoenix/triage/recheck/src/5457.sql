-- Issue 5457 (CORE-5175): wrong flow when an exception raised in an inner WHEN handler is handled by an outer one.
-- The reporter's test case is an attached .7z (not downloaded); rebuilt from the description:
-- "execution is continued from inner handler block instead of end of outer block"; markers "-1" / "any-1" must not appear.
-- The trail is kept in a USER_TRANSACTION context variable, which the block savepoint undo does not roll back
-- (table inserts in the inner block and handler are undone when the outer WHEN handles the exception).
-- Log recorded: Looks fixed - start > inner > handler1 > outer > end, nothing after the raise runs.
-- Expected: both trails exactly start>inner>handler1>outer>end, no "-1" step.
create database '/tmp/triage-5457.fdb' user sysdba;
set list on;
create exception e1 'e1';
create exception e2 'e2';
commit;
set term ^;
create procedure tr (s varchar(40)) as
begin
  rdb$set_context('USER_TRANSACTION', 'TR',
    coalesce(rdb$get_context('USER_TRANSACTION', 'TR') || '>', '') || s);
end^
execute block as
begin
  execute procedure tr('start');
  begin
    begin
      execute procedure tr('inner');
      exception e1;
      execute procedure tr('-1 after e1');
    when any do
      begin
        execute procedure tr('handler1');
        exception e2;
        execute procedure tr('any-1 after e2');
      end
    end
    execute procedure tr('-1 after inner block');
  when any do
    begin
      execute procedure tr('outer');
    end
  end
  execute procedure tr('end');
end^
set term ;^
select rdb$get_context('USER_TRANSACTION', 'TR') as trail_block from rdb$database;
commit;
set term ^;
create procedure p as
begin
  execute procedure tr('start');
  begin
    begin
      begin
        execute procedure tr('inner');
        exception e1;
      when exception e1 do
        begin
          execute procedure tr('handler1');
          exception e2;
          execute procedure tr('any-1');
        end
      end
      execute procedure tr('-1 after level2');
    end
    execute procedure tr('-1 after level1');
  when exception e2 do
    execute procedure tr('outer');
  end
  execute procedure tr('end');
end^
set term ;^
commit;
execute procedure p;
select rdb$get_context('USER_TRANSACTION', 'TR') as trail_proc from rdb$database;
commit;
