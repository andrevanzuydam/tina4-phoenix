# Pull request draft - not posted

**Title:** Fix #5392 - Invalid cache of field privileges in procedure request after their changes
**From:** `andrevanzuydam/tina4-phoenix:fix/column-security-class-cache` (`92f3f9831c`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5392.

A column without its own security class is checked against the table's default class. The first GRANT on the column gives it its own class, but a procedure or trigger compiled before keeps an access list naming the default class for that column. So after `grant update(i) on t to test`, TEST's direct UPDATE works while `execute procedure p` still fails with "no permission for UPDATE access to COLUMN T.I", until the engine restarts.

The change: `Statement::verifyAccess` takes, for a column access item, the column's current security class from the relation's current version (falling back to the stored name), in its three checks: the statement's own list, called routines, and triggers. romansimakov's #81 took a different route (reset the metadata cache on field-privilege changes) and was closed in 2025 as aimed at 2.5.

## Testing

11 checks, embedded with shared metadata cache ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/column-security-class-cache)): refused before the grant; a grant to another user gives nothing; after the grant the issue's procedure and a trigger run while the other column stays refused; after REVOKE both are refused again. On master 3 fail; with the change all 11 pass.

firebird-qa: the 197 tests with GRANT or REVOKE fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
