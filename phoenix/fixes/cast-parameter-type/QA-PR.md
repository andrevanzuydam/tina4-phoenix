# firebird-qa pull request - draft, not posted

**Title:** Add test for issue 5748 (CORE-5478): parameter types through a CAST around CASE and IIF
**From:** `andrevanzuydam/firebird-qa:fix/core-5478-test` (`203fd9f7`) **into** `FirebirdSQL/firebird-qa:master`

---

A new test for FirebirdSQL/firebird#5748, to go with the engine fix in PR_LINK. It checks with `sqlda_display` that a CAST around a CASE or IIF hands its type to the parameters inside, runs the reporter's statement through EXECUTE STATEMENT, and pins two statements that must keep the types they have without the fix.

- `tests/bugs/core_5478_test.py`, `>=6.0`, isql only.
- Fails on master `52d10d4ff8` ("Data type unknown" for both statements with a CAST) and passes with the fix, run locally on macOS arm64 against both builds.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
