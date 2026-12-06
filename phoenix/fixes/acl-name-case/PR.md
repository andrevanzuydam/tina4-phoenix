# Pull request draft - not posted

**Title:** Fix #8212 - Column update permissions works wrong in regard to object names case
**From:** `andrevanzuydam/tina4-phoenix:fix/acl-name-case` (`39a051a916`) **into** `FirebirdSQL/firebird:master`

---

Fixes #8212.

grant.epp merges a relation's ACL entries per grantee (`squeeze_acl`) using `check_string`, which compared names with `UPPER7`; scl.epp's access check compares them exactly. With grants to P1 and "p1" one entry absorbed the other and its grantee was refused. The same happens with users JOE and "joe" (JOE loses the whole table). The change makes grant.epp's `check_string` compare exactly, matching scl.epp.

## Testing

6 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/acl-name-case)) through the server: P1 and "p1", JOE and "joe" each update the column granted to them, and each is still refused the other's column. On master 2 fail; with the change all 6 pass.

firebird-qa: of the 147 tests with GRANT, REVOKE, permission errors or ACLs, 139 run; they fail the same 5 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
