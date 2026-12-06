# Pull request draft - not posted

**Title:** Fix #5471 - ISQL, SHOW command: option 'CHECK' does not work
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-show-check` (`23b120497d`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5471.

`help show` offers `SHOW CHECK [<name>]`, but without a name isql answers "Command error: show check", and a check constraint's name is taken for a table ("There is no table TEST_CHK").

The change, in `show_check`: no name lists every table's check constraints (`CONSTRAINT <name> ON <table>:` with the source), or "There are no check constraints in this database" (new isql message 217); a table name works as before; a name that isn't a table with checks is looked up as a check constraint.

## Testing

7 cases through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-show-check)): constraint name, no name, empty database, and unchanged table, table without checks, unknown name, schema-qualified table. On master 3 fail; with the change all 7 pass.

firebird-qa: the 49 tests with SHOW CHECK, SHOW TABLE or SHOW VIEW pass on both. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
