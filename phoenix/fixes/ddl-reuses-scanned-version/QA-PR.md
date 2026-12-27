**Title:** Add test for issue 9519: the second ALTER of a function in one transaction is the one that counts

---

A new test for FirebirdSQL/firebird#9519: with AUTODDL OFF, a second ALTER FUNCTION in the same transaction keeps the first one's parameters, or crashes.

- `tests/functional/metacache/two_alters_one_transaction_test.py`, `>=6.0`, isql.
- **Checks:** after two ALTERs that change the parameters and COMMIT, the call with the new parameters gives 6 and the one with the old count is refused; a PSQL ALTER followed by an ALTER to ENGINE UDR (`udrcpp_example!sum_args`) gives 6.
- **Fixed by:** FirebirdSQL/firebird#FIXPR, not merged yet, so this should wait for it. **Without that fix the test takes the server down** at the UDR step.
- **Measured:** fails on master `1e3faa8d16`, passes with the fix, through SuperServer, macOS arm64. 5.0.4 gives the second definition after COMMIT.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
