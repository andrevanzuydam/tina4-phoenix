**Title:** Add test for issue 9443: calling a packaged function after a header-only ALTER PACKAGE

---

A new test for FirebirdSQL/firebird#9443: after a header-only ALTER PACKAGE, calling one of the package's functions crashes the server.

- `tests/bugs/gh_9443_test.py`, `>=6.0`, isql.
- **Checks:** after the header-only ALTER PACKAGE the call raises "Cannot execute function ... of the unimplemented package", also after a header change that adds a parameter; a body created afterwards is the one that runs.
- **Fixed by:** FirebirdSQL/firebird#FIXPR, not merged yet, so this should wait for it. **Without that fix the test takes the server down.**
- **Measured:** crashes master `1e3faa8d16`, passes with the fix, through SuperServer, macOS arm64. 5.0.4 gives the same "unimplemented package" error.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
