-- Issue 6732 (CORE6502) GRANT via EXECUTE STATEMENT inside a SQL SECURITY DEFINER procedure, run by another user.
-- Our log: Fixed (PR 313, merged 2021): user US runs the definer procedure and the grant lands, grantor SYSDBA.
-- Embedded: user names are taken as given (no password); US connects with CONNECT ... USER US.
-- Expected: as US, EXECUTE PROCEDURE P succeeds (no "User cannot write to RDB$USER_PRIVILEGES"); RDB$USER_PRIVILEGES
-- then has the ALTER ANY GENERATOR grant to "u3" with grantor SYSDBA.
create database '/tmp/r6732.fdb' user sysdba;
CREATE GENERATOR G;
SET TERM ^ ;
CREATE PROCEDURE P SQL SECURITY DEFINER
AS
begin
  execute statement 'grant alter any generator to "u3"';
end ^
SET TERM ; ^
GRANT EXECUTE ON PROCEDURE P TO USER US;
commit;
connect '/tmp/r6732.fdb' user US;
select current_user who from rdb$database;
execute procedure p;
commit;
connect '/tmp/r6732.fdb' user SYSDBA;
set list on;
select trim(rdb$user) grantee, trim(rdb$grantor) grantor, rdb$privilege, rdb$object_type from rdb$user_privileges where rdb$user = 'u3';
