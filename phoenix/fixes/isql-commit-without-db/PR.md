# Pull request draft - not posted

**Title:** Fix #5550 - COMMIT statement that was occasionally inserted after DROP DATABASE prevents ISQL from executing code that follows after this (useless) COMMIT.
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-commit-without-db` (`9ffcc998bc`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5550.

With no database attached, isql treats every SQL statement as an error, so under SET BAIL ON a COMMIT after DROP DATABASE ends the script - and with `-q` it does so without printing anything.

The change: a plain COMMIT or ROLLBACK (optionally WORK/RETAIN) without a database is skipped, as there's nothing to end. Other statements still stop a BAIL script, and the "Use CONNECT or CREATE DATABASE" message is now printed under BAIL even in quiet mode.

## Testing

10 cases with `isql -q` and SET BAIL ON ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-commit-without-db)): COMMIT/ROLLBACK forms after DROP DATABASE let the script go on; a SELECT, ROLLBACK TO SAVEPOINT and a malformed COMMIT still stop it, with the message. On master all 10 fail; with the change all 10 pass.

firebird-qa: the 415 tests with DROP DATABASE or SET BAIL fail the same tests on master and with this change (two timing tests passed on rerun). Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
