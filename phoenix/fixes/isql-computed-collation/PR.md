# Pull request draft - not posted

**Title:** Fix #6382 - Metadata script extracted using ISQL is invalid/incorrect when table has COMPUTED BY field with COLLATION
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-computed-collation` (`87136ed838`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6382.

On master the extracted script runs, but computed columns lose their collation: `listRelationComputed` writes `ALTER ... TYPE ... CHARACTER SET x COMPUTED BY` without COLLATE (a comment says ALTER TABLE didn't allow it), and that ALTER resets the collation.

The change: write CHARACTER SET and COLLATE together for computed text columns (COLLATE alone is resolved against NONE in ALTER ... TYPE).

## Testing

12 checks extracting, replaying and comparing column collations ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-computed-collation)). On master 4 fail; with the change all 12 pass.

firebird-qa: the 61 tests running `isql -x` fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
