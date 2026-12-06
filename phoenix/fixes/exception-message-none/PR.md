# Pull request draft - not posted

**Title:** Fix #5988 - Malformed string when raising exception with non-ascii characters
**From:** `andrevanzuydam/tina4-phoenix:fix/exception-message-none` (`3c6fc66cc8`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5988.

`ExceptionNode::setError` converts a replacing message to the metadata character set (UTF8), so on a NONE connection non-ASCII text fails with "Malformed string" - while the stored message and the USING parameters (converted to `ttype_none`) with the same characters work.

The change: the replacing message is converted to `ttype_none`, as the parameters are.

## Testing

8 cases through isql in each connection's encoding ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/exception-message-none)): the issue's NONE case and a variable; stored message, USING, ASCII on NONE; UTF8 and WIN1252 connections show the same text as before. On master 2 fail; with the change all 8 pass.

firebird-qa: the 68 tests creating exceptions fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
