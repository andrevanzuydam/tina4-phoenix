# Pull request draft - not posted

**Title:** Fix #7825 - The EXECUTE STATEMENT preparser does not know about the CALL statement
**From:** `andrevanzuydam/tina4-phoenix:fix/es-preparse-call` (`0f92209982`) **into** `FirebirdSQL/firebird:master`

---

Fixes #7825.

`Statement::preprocess` rewrites `:name` markers only for the statements it lists, and CALL isn't one, so `execute statement ('call sp(:a, :b, ?, ?)') (a := 1, b := 2)` fails with "Column unknown A" even with #9204 in. The change adds CALL to the list. Input arguments given as `:name` are bound by name; outputs stay `?`. A `:name` in an output position ends in "Input parameter 'C' is not used in SQL query text", not a crash.

## Testing

8 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/es-preparse-call)): named inputs, named arguments (`in_a => :a`), swapped names, a procedure without outputs, a string literal containing `:bb:`, positional CALL and EXECUTE PROCEDURE unchanged, and named outputs refused. On master 5 fail; with the change all 8 pass.

firebird-qa: of the 227 tests with EXECUTE STATEMENT or RDB$ERROR, 216 run; they fail the same tests as master, plus core_2140, which fails on every branch cut from 36fcb9c344 (it expects `:x` in EXECUTE STATEMENT to be rejected). Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
