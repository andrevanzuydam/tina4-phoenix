# Pull request draft - not posted

**Title:** Fix #5558 - Grant field rights + grant select to package = internal Firebird consistency check (bad ACL (293), file: grant.cpp line: 2431)
**From:** `andrevanzuydam/tina4-phoenix:fix/grant-package-acl` (`80d6601d79`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5558.

After `grant select on t to package pk`, the next GRANT on T rebuilds its ACL with `squeeze_acl`, which has no case for the `id_package` entry and bugchecks ("bad ACL", 293). On master the embedded process aborts.

The change: `squeeze_acl` handles `id_package` like `id_procedure` (grantee type `obj_package_header`, schema and name), as the ACL writer and `SCL` reader already do.

## Testing

11 checks, embedded ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/grant-package-acl)): the issue's column grant succeeds and the package keeps its access; a second package, a later user grant, REVOKE from one package leaves the other. On master the process aborts at the column grant; with the change all 11 pass.

firebird-qa: the 197 tests with GRANT, REVOKE or packages fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
