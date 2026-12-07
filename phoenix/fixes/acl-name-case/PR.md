# Pull request draft - not posted

**Title:** Fix #8212 - Column update permissions works wrong in regard to object names case
**From:** `andrevanzuydam/tina4-phoenix:fix/acl-name-case` (`da108b535a`) **into** `FirebirdSQL/firebird:master`

---

Fixes #8212.

When a table's ACL is built, grant.epp merges the entries for one grantee (`squeeze_acl`) by matching names with `check_string`, which compared them with `UPPER7`, while scl.epp's access check compares them exactly. So with column grants to P1 and "p1", one entry absorbed the other and its grantee was refused; users JOE and "joe" hit the same thing, and JOE loses the whole table. The change makes grant.epp's `check_string` compare exactly, the same body as scl.epp's.

## Testing

- firebird-qa: new `tests/bugs/gh_8212_test.py` ([on my fork](https://github.com/andrevanzuydam/firebird-qa/blob/fix/gh-8212-test/tests/bugs/gh_8212_test.py)): the issue's procedures run by a user without table privileges, and a second pair granted the opposite columns, which must still be refused. It fails on master `427c899009` through firebird-qa, its script fails the same way on 5.0.4 and 3.0.14 (official Docker images), and it passes with this change.
- [Test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/acl-name-case), through the server, 6 checks: P1 and "p1", JOE and "joe" each update the column granted to them, and each is still refused the other's column. On master `427c899009` 2 fail; with the change all 6 pass. Unit tests pass.
- firebird-qa: of the 147 test files with GRANT, REVOKE, permission errors or ACLs (139 tests run, the rest deselected or skipped), they fail the same 6 tests on master `427c899009` and with this change. The fork's CI: CI_RESULT.

## Not covered

- An existing database keeps its merged ACL until the table's privileges are rebuilt, which any GRANT or REVOKE on the table does; after upgrading, re-run one grant on the affected table.
- `save_field_privileges` groups column grants by grantee name and not by `RDB$USER_TYPE`, so a user and a role with the same name may still share an entry. Not reproduced; it's a separate question from this one.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
