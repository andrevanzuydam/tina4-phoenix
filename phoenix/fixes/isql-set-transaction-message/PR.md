# Pull request draft - not posted

**Title:** Fix #8013 - [isql] Wrong message "Rolling back work" when have "set transaction" inside script
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-set-transaction-message` (`8ed61ef382`) **into** `FirebirdSQL/firebird:master`

---

Fixes #8013.

isql keeps a user transaction open, started at connect and again before a statement after COMMIT. SET TRANSACTION ends it through `end_trans`, which in a script rolls it back and prints "Rolling back work." even when no statement ran in it - so any script with SET TRANSACTION printed the message although its work was committed. The change tracks whether a statement ran in the transaction (`M__trans_used`, cleared when one starts; DDL under AUTODDL and SET TRANSACTION don't count) and ends an unused one quietly. A transaction with work in it still gets the message, or the commit question interactively.

## Testing

5 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-set-transaction-message)): SET TRANSACTION first, after a COMMIT, and twice print nothing and keep their committed rows; an uncommitted INSERT or a SELECT before SET TRANSACTION still print the message (and the INSERT is rolled back). On master 2 fail; with the change all 5 pass.

firebird-qa: of the 54 tests with SET TRANSACTION or "Rolling back work", 49 run; they fail the same 5 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
