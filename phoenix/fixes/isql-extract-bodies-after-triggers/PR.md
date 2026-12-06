# Pull request draft - not posted

**Title:** Fix #5078 - Script created by 'ISQL -X' is invalid where Stored Procedure references/updates Not-naturally Updatable View
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-extract-bodies-after-triggers` (`a29272a377`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5078.

`isql -x` writes routine bodies before triggers. A procedure, function or package body that writes to a view made updatable by its triggers then fails to compile when the script is run: "cannot update read-only view".

The change: function, procedure and package bodies are written after the triggers. Everything in between (triggers, CHECK constraints, computed columns) needs only the routine headers, which are still written first.

## Testing

5 schemas extracted, replayed on a new database and extracted again ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-extract-bodies-after-triggers)): the issue's procedure, a function and a package body writing to the view now replay; a trigger calling a procedure and computed/CHECK columns calling a function replay as before. On master 3 fail; with the change all 5 pass.

firebird-qa: the 61 tests running `isql -x` fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
