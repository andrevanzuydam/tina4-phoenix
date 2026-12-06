# Pull request draft - not posted

**Title:** Fix #6862 - Extracted metadata is invalid if there is procedure with parameter that refers to the column of VIEW ("type of column ...")
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-type-of-view-column` (`6e5d31f561`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6862.

`isql -x` writes procedure and function headers before views, and a parameter declared `TYPE OF COLUMN v.c` on a view names a view that doesn't exist yet, so the script stops at the header.

The change: `get_procedure_args` and `get_function_args_ods12` take a `header` flag. In a header, a parameter based on a view's column is printed with the column's domain (TYPE OF) or its own data type; the bodies, written after the views, keep `TYPE OF COLUMN`, so the replayed routines are linked to the view again. Package headers are printed from their stored source and are not touched.

## Testing

6 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-type-of-view-column)): extract and replay a database with procedures and a function typed on view columns (implicit INTEGER, VARCHAR, a CI domain) and one on a table column; the replay runs, the routines return the same results, and RDB$PROCEDURE_PARAMETERS / RDB$FUNCTION_ARGUMENTS name the view columns again. On master all 6 fail (the replay stops); with the change all 6 pass.

firebird-qa: of the 112 tests that run isql -x or extract metadata, 105 run; they fail the same 5 tests on master and with this change, plus core_6038 once (Srp lines in firebird.log, unrelated to extract), which passed twice when rerun alone. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
