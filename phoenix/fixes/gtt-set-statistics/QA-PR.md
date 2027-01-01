# firebird-qa PR - draft 2027-01-01, not posted

**Title:** Add test for issue 9507: SET STATISTICS ignores the rows of a temporary table with ON COMMIT PRESERVE ROWS
**From:** `andrevanzuydam/firebird-qa:fix/gtt-set-statistics-test` (`c0aacbc3`, one commit on upstream master `8b080c90`)

---

A new test for FirebirdSQL/firebird#9507: SET STATISTICS on an index of a GTT with ON COMMIT PRESERVE ROWS must measure the rows the attachment put in it, as it does for a permanent table.

- `tests/bugs/gh_9507_test.py`, `>=5.0`, isql: 10,000 rows in a PRESERVE ROWS GTT, a DELETE ROWS GTT, an empty PRESERVE ROWS GTT and a permanent table, each with an index on a unique column. It expects 1/10000 for the PRESERVE ROWS GTT and the permanent table, and -1 for the other two.
- **Fixed by:** FirebirdSQL/firebird#NNNN, not merged yet, so this should wait for it.
- **Measured:** fails on master `e93472a054` (-1 for the PRESERVE ROWS GTT) and passes with the fix, through SuperServer, macOS arm64. Its SQL gives the expected output on 5.0.4. It ends normally on master.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
