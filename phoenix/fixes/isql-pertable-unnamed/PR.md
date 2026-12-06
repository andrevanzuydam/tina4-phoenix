# Pull request draft - not posted

**Title:** Fix #9103 - Firebird 6.0. Table statistics are not displayed correctly in isql for DLTT
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-pertable-unnamed` (`f5e4793f6e`) **into** `FirebirdSQL/firebird:master`

---

Fixes #9103.

`PerTableStats::getStats` places a row's counters after the table name using `lenName`, which is set only when the relation's name is found. A declared local temporary table isn't in RDB$RELATIONS: the row prints the id and `lenName` keeps the previous row's value, or is uninitialised for the first row, so the counters overwrite the name column. The change sets `lenName` on the id row and initialises it to the column width.

## Testing

3 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-pertable-unnamed)): the declared table alone gets its counters under the right headings; after a named table, and the named table's row, as before. On master the first fails; with the change all 3 pass.

firebird-qa: QA_SUBSET. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
