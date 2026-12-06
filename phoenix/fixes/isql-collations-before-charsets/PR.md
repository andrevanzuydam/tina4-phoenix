# Pull request draft - not posted

**Title:** Fix #7315 - FB3 and possibly others - isql.exe - metadata export - ALTER CHARACTER SET stands befor CREATE COLLATION
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-collations-before-charsets` (`205ef8f02f`) **into** `FirebirdSQL/firebird:master`

---

Fixes #7315.

`isql -x` writes the character sets section (`ALTER CHARACTER SET ... SET DEFAULT COLLATION ...`) before the collations section, so a user collation made a character set's default isn't created yet when the script names it, and the replay fails. The change swaps the two calls in `EXTRACT_ddl`: a collation depends only on its (built-in) character set.

## Testing

3 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-collations-before-charsets)): extract and replay a database whose ISO8859_1 and WIN1252 defaults are user collations; the replay runs, the defaults and the user collations come back. On master 2 fail; with the change all 3 pass.

firebird-qa: of the 112 tests that run isql -x or extract metadata, 105 run; they fail the same 5 tests on master and with this change, plus core_6038 once (Srp shutdown lines in firebird.log from an earlier test), which passed twice when rerun alone. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
