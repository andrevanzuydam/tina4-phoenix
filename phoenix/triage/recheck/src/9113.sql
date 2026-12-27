-- Issue 9113: on 4.x/5.x, DB-level triggers right after CREATE DATABASE (no reconnect) fail with "no permission for ALTER access to DATABASE"; 6.x said not affected.
-- Our log: Not on 6.0 - master creates ON TRANSACTION COMMIT and BEFORE ALTER TABLE triggers straight after CREATE DATABASE.
-- Expected now: both CREATE TRIGGER statements succeed with no reconnect; both triggers are listed in RDB$TRIGGERS.
create database '/tmp/triage-9113.fdb' user sysdba;
commit;
set term ^;
create trigger trg_commit active on transaction commit as
begin
    -- nop --
end
^
create trigger trg_alter_table_before active before ALTER TABLE as
begin
    -- nop --
end
^
set term ;^
commit;
set list on;
select trim(rdb$trigger_name) as trg, rdb$trigger_type from rdb$triggers where rdb$system_flag = 0 order by 1;
