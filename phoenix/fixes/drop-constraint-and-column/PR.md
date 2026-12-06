# Pull request draft - not posted

**Title:** Fix #5717 - Regression (3.0 and 4.0): 'ALTER TABLE DROP CONSTRAINT <C_F01>, DROP <F01>' can not be done when <C_F01> has reference to column <F01>
**From:** `andrevanzuydam/tina4-phoenix:fix/drop-constraint-and-column` (`73ca2561fd`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5717.

ALTER TABLE drops columns at once but defers DROP CONSTRAINT to after the other clauses. Dropping the column removes the CHECK, UNIQUE or FOREIGN KEY constraint on it, so the deferred drop then fails with "CONSTRAINT ... does not exist".

The change: the constraints named by DROP CONSTRAINT that exist before any clause runs are noted; a deferred drop finding one of them already gone skips it. An unknown constraint is still refused.

## Testing

8 cases through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/drop-constraint-and-column)): PK, CHECK, UNIQUE (both clause orders) and FOREIGN KEY on the dropped column; unknown constraints still refused. On master 5 fail; with the change all 8 pass.

firebird-qa: the 32 tests with DROP CONSTRAINT fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

While testing this, dropping a column also removed the table's other CHECK constraints - a separate issue and change (`fix/drop-column-check-cleanup`).

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
