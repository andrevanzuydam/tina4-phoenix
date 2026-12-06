# Pull request draft - not posted

**Title:** Fix #5775 - Incorrect removal of privileges
**From:** `andrevanzuydam/tina4-phoenix:fix/rename-column-privileges` (`cae3f054ff`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5775 (the rename case pavel-zotov found).

`alter table t alter c1 to c2` doesn't rename the column in RDB$USER_PRIVILEGES. `isql -x` then writes a GRANT on C1 that fails on replay; and once a later GRANT on the table rebuilds the ACL from those rows, a new column called C1 is granted to the user while REVOKE on C2 no longer removes access to C2.

The change: renaming a column also renames the relation's privilege rows for it.

## Testing

10 checks, embedded plus `isql -x` ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/rename-column-privileges)): rows renamed (UPDATE and REFERENCES), other tables untouched, access follows the column across a later GRANT, isql -x replays, REVOKE by the new name works. On master 6 fail; with the change all 10 pass.

firebird-qa: the 208 tests with GRANT, REVOKE or column renames fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
