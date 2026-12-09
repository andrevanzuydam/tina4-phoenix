# firebird-qa pull request - draft, not posted

**Title:** Add test for issue 791 (CORE-445): gpre reads quoted keywords in dialect 3
**From:** `andrevanzuydam/firebird-qa:fix/gh-791-test` (`7339097f`) **into** `FirebirdSQL/firebird-qa:master`

---

A new test for FirebirdSQL/firebird#791, to go with the engine fix in PR_LINK. It runs gpre from the server's bin directory over one embedded SQL file against the test database - once with `-sql_dialect 3` and once with no switch, where gpre takes dialect 3 from the database as in the report - and checks that gpre reports no error, that C strings like `"DATABASE"` reach the generated code untouched, and that `'NULL'` and `'USER'` are compiled as text.

- `tests/bugs/core_0445_test.py`, `>=6.0`. It's the first test in the suite that runs gpre, so it skips where the install has no gpre, and stops gpre after 60 seconds.
- It only preprocesses: no C compiler is needed. The literal check reads gpre's BLR text, `blr_literal, blr_text, 4,0, 'N','U','L','L'`.
- Fails on master `52d10d4ff8` (11 gpre errors, the strings missing, both literals not text) and passes with the fix, run locally on macOS arm64 against both builds.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
