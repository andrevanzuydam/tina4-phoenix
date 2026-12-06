# `isql -x` declares TYPE OF COLUMN on a view before the view exists (#6862)

**Upstream check (2026-12-06).** No upstream PR mentions #6862; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `create procedure sp_test (a_x type of column v_test.x)` on a view extracts as a header `CREATE OR ALTER PROCEDURE SP_TEST (A_X TYPE OF COLUMN V_TEST.X)` written before `CREATE VIEW V_TEST`, so the replay stops: "column X does not exist in table/view V_TEST". Functions do the same. A TYPE OF COLUMN on a table is fine, tables come first.

**Cause (read in source).** `EXTRACT_ddl` writes function and procedure headers, then views, then bodies; `get_procedure_args` and `get_function_args_ods12` print TYPE OF COLUMN the same way in both passes.

**Fix.** Both take a `header` flag. In a header, a parameter on a view's column (`isView` reads RDB$VIEW_BLR) is printed as if it weren't column-based: the column's domain (as TYPE OF) or its own type. The bodies keep TYPE OF COLUMN, so the replayed routines end up linked to the view again. Package headers print their stored source and aren't changed.

**Proof.** [test.py](isql-type-of-view-column/test.py), UTF8: extract, replay into a new database, compare:
- procedures and a function typed on view columns: an implicit INTEGER, a VARCHAR, a CI domain; their results
- RDB$PROCEDURE_PARAMETERS / RDB$FUNCTION_ARGUMENTS still name V_TEST.X etc. after the replay
- unchanged: TYPE OF COLUMN on a table
- [red 0/6](isql-type-of-view-column/red-2026-12-06.md) on master `9ee1900666`, [green 6/6](isql-type-of-view-column/green-2026-12-06.md)
- firebird-qa: the 112 extract tests (105 run) fail the same 5 as master; core_6038 failed once on Srp lines in firebird.log and passed 2/2 rerun alone

**Branch.** `fix/isql-type-of-view-column` (`6e5d31f561`), PR text in [PR.md](isql-type-of-view-column/PR.md), not posted.
