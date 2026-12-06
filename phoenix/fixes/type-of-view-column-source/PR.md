# Pull request draft - not posted

**Title:** Fix #6499 - Changing field type for depended on procedure can result for depended procedure to have missed field types links
**From:** `andrevanzuydam/tina4-phoenix:fix/type-of-view-column-source` (`3cc918c8d4`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6499.

A parameter declared `TYPE OF COLUMN v.c` stores `v.c`'s field source. When that source changes, the view column follows, but the parameter keeps the old implicit domain, which the change has just deleted. On master the issue's script leaves AA_EXT naming a missing RDB$n, and `select * from aa_ext` from a new connection crashes the engine. ALTER TABLE ... ALTER COLUMN ... TYPE <domain> on a table under a view does the same.

The change: `updateTypeOfColumnUsers` moves RDB$PROCEDURE_PARAMETERS and RDB$FUNCTION_ARGUMENTS declared TYPE OF COLUMN relation.field to the new source. ALTER PROCEDURE calls it for each view column it updates; ALTER COLUMN calls it for the table (replacing its two existing loops) and for each view column it updates. It matches on RDB$RELATION_SCHEMA_NAME.

## Testing

4 cases ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/type-of-view-column-source)), each checking that every TYPE OF COLUMN source exists and the routine runs from a new connection: the issue's procedure under a view, a table under a view, a function argument on a view column, and TYPE OF COLUMN on the table itself (unchanged). On master 3 fail, two of them by crashing; with the change all 4 pass.

firebird-qa: QA_SUBSET. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
