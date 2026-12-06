# Pull request draft - not posted

**Title:** Fix #8313 - Gsec failed to change password if the password starts with question mark
**From:** `andrevanzuydam/tina4-phoenix:fix/gsec-question-mark-password` (`f158e4927b`) **into** `FirebirdSQL/firebird:master`

---

Fixes #8313.

gsec took every argument starting with '?' as a help request, so `-pw ??` showed the usage and the password stayed. Now a '?' word means help only where no switch is waiting for its value; `-?` and a lone `?` still show it.

## Testing

5 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/gsec-question-mark-password)) through the server: `-pw ??` and `-pw ?abc` set passwords that log in, a plain password as before, and `gsec ?` / `gsec -?` still print the usage. On master 2 fail; with the change all 5 pass.

firebird-qa: the 5 tests that use gsec pass with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
