-- Issue 8692: "<Missing arg #1 - possibly status vector overflow>" from an exception re-raised (WHEN ANY ... EXCEPTION)
-- inside a procedure run through EXECUTE STATEMENT ... ON EXTERNAL.
-- Reporter used ON EXTERNAL 'localhost:'||DB_NAME (a server); here embedded, ON EXTERNAL to the plain DB_NAME path
-- (EDS Firebird provider, embedded attachment) - no TCP leg.
-- Log recorded: Fixed - master prints the exception chain cleanly (exception, message, both procedure lines).
-- Expected: variant 1 (no WHEN, no ON EXTERNAL) and variant 2 (both uncommented) both list exception 1, "EXC_TEST",
-- "### bar ###", the SP_TEST line, and no "Missing arg". Variants 3/4 are extra, to see which half matters.
create database '/tmp/triage-8692.fdb' user sysdba;
create exception exc_test '... foo ...';
set term ^;
create or alter procedure sp_test as
begin
    exception exc_test '### bar ###';
end
^
create or alter procedure sp_caller as
begin
     execute statement ( 'execute procedure sp_test' );
end
^
set term ;^
commit;
-- variant 1: reporter's script as given
execute procedure sp_caller;
set term ^;
create or alter procedure sp_test as
begin
    exception exc_test '### bar ###';
when any do
    begin
        exception;
    end
end
^
create or alter procedure sp_caller as
begin
     execute statement ( 'execute procedure sp_test' )
        on external rdb$get_context('SYSTEM', 'DB_NAME') as user 'SYSDBA' password 'masterkey';
end
^
set term ;^
commit;
-- variant 2: WHEN ANY + ON EXTERNAL uncommented
execute procedure sp_caller;
-- variant 3 (extra, to place it): ON EXTERNAL without WHEN ANY
set term ^;
create or alter procedure sp_test as
begin
    exception exc_test '### bar ###';
end
^
set term ;^
commit;
execute procedure sp_caller;
-- variant 4 (extra): WHEN ANY without ON EXTERNAL
set term ^;
create or alter procedure sp_test as
begin
    exception exc_test '### bar ###';
when any do
    begin
        exception;
    end
end
^
create or alter procedure sp_caller as
begin
     execute statement ( 'execute procedure sp_test' );
end
^
set term ;^
commit;
execute procedure sp_caller;
