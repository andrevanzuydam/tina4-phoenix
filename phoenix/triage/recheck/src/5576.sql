-- Issue 5576: altering a procedure while another connection runs it gives 'object PROCEDURE "" is in use' (empty name).
-- Our log: Gone - on 6.0 the ALTER succeeds while another attachment runs the procedure (versioned metadata cache).
-- Method: attachment 1 is fetching from P (FOR SELECT); inside the loop a second attachment (EXECUTE STATEMENT ON EXTERNAL
--   to the same database, autonomous transaction) runs ALTER PROCEDURE P and commits. Embedded, one process.
-- Expected now: no "in use" error, the block returns rows, and a fresh SELECT from P afterwards returns the new body (N = 3).
set list on;
set term ^;
create procedure p returns (n int) as begin n = 1; suspend; n = 2; suspend; end^
commit^
execute block returns (r varchar(200)) as
  declare n int;
  declare done int = 0;
begin
  for select n from p into :n do
  begin
    if (done = 0) then
    begin
      execute statement 'alter procedure p returns (n int) as begin n = 3; suspend; end'
        on external rdb$get_context('SYSTEM', 'DB_NAME') with autonomous transaction;
      done = 1;
      r = 'altered while fetching row n=' || n;
    end
    else
      r = 'fetched row n=' || n;
    suspend;
  end
end^
set term ;^
commit;
select n as after_alter from p;
select count(*) as attachments_seen from mon$attachments where mon$system_flag = 0;
