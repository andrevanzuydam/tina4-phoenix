# Pull request draft - not posted

**Title:** Fix #7699 - Incorrect isql -x script extraction for external procedures with no output parameters.
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-external-proc-no-outputs` (`37e2a4e869`) **into** `FirebirdSQL/firebird:master`

---

Fixes #7699.

External procedures are stored as selectable (RDB$PROCEDURE_TYPE 1) even when they have no outputs, and `list_procedure_headers` picks the dummy body from the type, so such a procedure got `BEGIN SUSPEND; END` - which can't be created - and the script failed. The header now uses `BEGIN EXIT; END` when the procedure is executable or has no outputs.

## Testing

2 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-external-proc-no-outputs)): extract and replay a database with external procedures with and without outputs and PSQL executable and selectable ones; the replay runs and every procedure comes back with the same type, outputs and engine. On master both fail; with the change both pass.

firebird-qa: of the 112 tests that run isql -x or extract metadata, 105 run; they fail the same 5 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
