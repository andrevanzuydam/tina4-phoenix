# Pull request draft - not posted

**Title:** Fix #6196 - Sort order is wrong when ordering by multiple columns starting with collate UNICODE_CI or UNICODE_CI_AI
**From:** `andrevanzuydam/tina4-phoenix:fix/sort-ci-multi-key` (`ddf22ebb45`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6196.

`SortedStream` builds all INTL sort keys with INTL_KEY_SORT (full strength), so for `order by f2 collate unicode_ci, f1` the first key already separates 'a' from 'A' and F1 never decides: a1, a3, A2 instead of a1, A2, a3.

The change: an INTL key followed by another key uses INTL_KEY_UNIQUE (the collation's comparison key); the last key keeps INTL_KEY_SORT, so single-key ORDER BY results are unchanged.

## Testing

10 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/sort-ci-multi-key)): CI and CI_AI first keys with integer, text and DESC following keys, CI in the middle of three keys; one-key ORDER BY, UNICODE, DISTINCT and GROUP BY unchanged. On master 6 fail; with the change all 10 pass.

firebird-qa: the 294 tests with collations fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
