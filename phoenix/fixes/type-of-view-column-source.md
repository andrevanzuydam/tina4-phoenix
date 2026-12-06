# TYPE OF COLUMN on a view keeps a deleted domain (#6499)

**Upstream check (2026-12-06).** No upstream PR mentions #6499 or CORE-6257; no comments beyond the report. #6500 names it as possibly related. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** Procedure AA_INT returns `without_domain varchar(1024)` (implicit domain RDB$1), view AA_VIEW selects from it, procedure AA_EXT returns `type of column aa_view.without_domain`. ALTER AA_INT to return the domain TTEXT1024: RDB$1 is deleted, the view's column follows to TTEXT1024, but AA_EXT's parameter still names RDB$1. Measured on master: `select * from aa_ext` from a new connection crashes the engine (isql exit 139, SIGSEGV). The same happens with a table under the view whose column is moved to a domain by ALTER TABLE.

**Cause (read in source).** A TYPE OF COLUMN parameter stores the column's RDB$FIELD_SOURCE. `CreateAlterProcedureNode` updates the view fields over the procedure (`drq_m_prm_view`) and stops. `AlterRelationNode`'s ALTER COLUMN updates TYPE OF COLUMN parameters and arguments on the table itself, and the view fields over the table, but not the parameters typed on those view fields.

**Fix.** `updateTypeOfColumnUsers` points RDB$PROCEDURE_PARAMETERS and RDB$FUNCTION_ARGUMENTS declared TYPE OF COLUMN relation.field at a new source. ALTER COLUMN uses it for the table (replacing its two loops) and for each view field it updates; ALTER PROCEDURE uses it for each view field it updates. It matches on RDB$RELATION_SCHEMA_NAME, where the old loops matched the parameter's own schema.

**Proof.** [test.py](type-of-view-column-source/test.py), each case in its own database, queried from a new connection:
- the issue's procedure under a view, a table under a view, a function argument on a view column
- unchanged: TYPE OF COLUMN on the table itself
- [red 1/4](type-of-view-column-source/red-2026-12-06.md) on master `9ee1900666` (two engine crashes), [green 4/4](type-of-view-column-source/green-2026-12-06.md)
- firebird-qa: TYPE OF COLUMN, ALTER COLUMN and ALTER PROCEDURE subset, see PRS.md

**Branch.** `fix/type-of-view-column-source` (`3cc918c8d4`), PR text in [PR.md](type-of-view-column-source/PR.md), not posted.
