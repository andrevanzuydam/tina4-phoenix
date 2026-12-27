-- Issue 5397 (CORE5113) Older connection's UPDATE nulls a newly added column.
-- Our log: Fixed - the older attachment's UPDATE keeps the new column's value.
-- The second isql is EXECUTE STATEMENT ... ON EXTERNAL (embedded Super mode: one process per database).
-- Expected: final row in both attachments: CONE = 'hi', CTWO = 'kuk2'.
create database '/tmp/r5397.fdb' user sysdba;
CREATE TABLE FBTEST (CONE VARCHAR(10));
insert into fbtest values ('kuktest');
commit;
set list on;
-- first connection (this isql)
select 'first' tag, f.* from fbtest f; commit;
set term ^;
-- second connection
execute block returns (tag varchar(20), cone varchar(10)) as
begin
  tag = 'second';
  execute statement 'select cone from fbtest' on external '/tmp/r5397.fdb' as user 'SYSDBA' into :cone;
  suspend;
end^
commit^
execute block as
begin
  execute statement 'alter table fbtest add ctwo varchar(10)' on external '/tmp/r5397.fdb' as user 'SYSDBA';
end^
commit^
execute block as
begin
  execute statement 'update fbtest set cone=''kuk1'', ctwo=''kuk2''' on external '/tmp/r5397.fdb' as user 'SYSDBA';
end^
commit^
execute block returns (tag varchar(20), cone varchar(10), ctwo varchar(10)) as
begin
  tag = 'second after update';
  execute statement 'select cone, ctwo from fbtest' on external '/tmp/r5397.fdb' as user 'SYSDBA' into :cone, :ctwo;
  suspend;
end^
commit^
set term ;^
-- first connection, older
update fbtest set cone='hi'; commit;
set term ^;
execute block returns (tag varchar(20), cone varchar(10), ctwo varchar(10)) as
begin
  tag = 'second final';
  execute statement 'select cone, ctwo from fbtest' on external '/tmp/r5397.fdb' as user 'SYSDBA' into :cone, :ctwo;
  suspend;
end^
set term ;^
commit;
select 'first final' tag, f.* from fbtest f;
