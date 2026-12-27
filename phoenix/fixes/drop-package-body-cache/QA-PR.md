**Title:** Add test for issue 9520: a package's routines can't be executed after DROP PACKAGE BODY

---

A new test for FirebirdSQL/firebird#9520: after DROP PACKAGE BODY, the package's functions and procedures still run their dropped bodies.

- `tests/functional/package/drop_body_routines_test.py`, `>=6.0`, isql.
- **Checks:** after DROP PACKAGE BODY and COMMIT, the function, an executable and a selectable procedure each raise "Cannot execute ... of the unimplemented package"; a body created again afterwards is the one that runs.
- **Fixed by:** FirebirdSQL/firebird#FIXPR (which builds on FirebirdSQL/firebird#CACHEPR), not merged yet, so this should wait for them.
- **Measured:** fails on master `1e3faa8d16` (all three return the dropped body's 18), passes with the fix, through SuperServer, macOS arm64. 5.0.4 raises the errors.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
