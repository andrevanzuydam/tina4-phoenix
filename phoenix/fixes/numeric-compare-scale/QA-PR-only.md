# firebird-qa pull request draft - not posted

**Title:** Add test for #567: comparing exact numerics of different scales
**From:** `andrevanzuydam/firebird-qa:fix/core-0236-test-only` (`28c68222`, two commits on `2aa9b030`) **into** `FirebirdSQL/firebird-qa:master`

---

Adds `tests/bugs/core_0236_test.py` for FirebirdSQL/firebird#567 (CORE-236).

- **Checks:** the reporter's domain CHECK accepts `1.00`; the same comparison in a table CHECK, through a nested loop join and against a string; the edges of the 64-bit range once rescaled, both signs; the reporter's domain as NUMERIC(38,5) and an INT128 product. Subtracting and storing a value that doesn't fit must still raise.
- **Not checked:** equality joins the optimizer runs as a hash join, which still overflow with the fix; that's a separate issue (ISSUE_HASH).
- **Fixed by:** PR_LINK, not merged yet, so this should wait for it.
- **Measured:** fails on master (6.0.0.2561, `cfe5b4e429`: every checked statement fails with "numeric value is out of range") and passes with the fix (`f12a6c2a7e`) through firebird-qa, run as pytest on both. Marked `>=6.0`.

Prepared with help from Claude (AI); I reviewed it and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
