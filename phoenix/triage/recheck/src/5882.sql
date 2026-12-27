-- Issue 5882: DROP PROCEDURE whose parameter uses domain RDB$FIELD_NAME fails on commit ("cannot delete DOMAIN RDB$FIELD_NAME").
-- Our log: Fixed - the drop commits.
-- Expected now: CREATE, DROP and both COMMITs give no error; the procedure is gone (count 0).
SET TERM ^;
CREATE PROCEDURE A(A RDB$Field_Name)
AS
BEGIN
END
^
SET TERM ;^
COMMIT;
DROP PROCEDURE A;
COMMIT;
set list on;
select count(*) as procs_named_a from rdb$procedures where rdb$procedure_name = 'A';
