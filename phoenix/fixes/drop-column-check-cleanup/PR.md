# Pull request draft - not posted

**Title:** Fix #NNNN - Dropping a column erases every CHECK constraint of its table
**From:** `andrevanzuydam/tina4-phoenix:fix/drop-column-check-cleanup` (`90196807b2`) **into** `FirebirdSQL/firebird:master`

---

Fixes #NNNN (to be filed, draft in ISSUE.md).

`beforeDeleteRelationField` erases the CHECK constraints whose trigger depends on the dropped field, but its query doesn't join RDB$CHECK_CONSTRAINTS to the RDB$RELATION_CONSTRAINTS row it erases, so all CHECK constraints of the table go once any of them reads the field.

The change adds `CHK.RDB$SCHEMA_NAME = RCL.RDB$SCHEMA_NAME AND CHK.RDB$CONSTRAINT_NAME = RCL.RDB$CONSTRAINT_NAME`.

## Testing

7 cases through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/drop-column-check-cleanup)): CHECKs on other columns stay and still refuse bad rows; both CHECKs on the dropped column go; unrelated drops, multi-column CHECKs and NOT NULL unchanged. On master 4 fail; with the change all 7 pass.

firebird-qa: the 108 tests with CHECK fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
