# firebird-qa PR - posted 2026-12-30 as [qa#83](https://github.com/FirebirdSQL/firebird-qa/pull/83)

**Title:** Add test for issue 9546: a failed ALTER of a routine keeps the earlier ALTER of it in the same transaction
**From:** `andrevanzuydam/firebird-qa:fix/failed-ddl-keeps-earlier-version-test` (one commit on upstream master `3db39d76`; file renamed to the issue number before posting)

---

A new test for FirebirdSQL/firebird#9546: when a routine is altered twice in one transaction and the second ALTER fails, the first ALTER must stand after the COMMIT.

- `tests/bugs/gh_9546_test.py`, `>=6.0`, isql: a function, a procedure and a packaged function (RECREATE PACKAGE BODY), each read in the transaction, after the COMMIT and from a new attachment.
- **Fixed by:** FirebirdSQL/firebird#9547 (which builds on FirebirdSQL/firebird#9534), not merged yet, so this should wait for them.
- **Measured:** fails on master `1e3faa8d16` (18 for all three, everywhere), passes with the fix, through SuperServer, macOS arm64. It ends normally on master.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
