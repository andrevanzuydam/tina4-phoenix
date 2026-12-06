# Pull request draft - not posted

**Title:** Fix #6535 - ISQL does not process (not extract) hex string of external SP body
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-external-body-hex` (`9d698eb7e1`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6535.

`isql -x` printed an external routine's body as a C string between quotes, so a body written as `x'000100'` came out as `AS ''` and one written as `x'410A00'` lost its last byte.

The change: `SHOW_print_external_body` reads the whole body and writes `x'...'` when it holds control bytes (tab, newline and return excepted), or the quoted text with quotes doubled. Procedures, functions and both kinds of trigger use it.

## Testing

6 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-external-body-hex)): extract, replay into a new database and compare stored bodies byte for byte - hex bodies on a procedure, a function and a trigger; a text body with a quote and a procedure without a body unchanged; the script replays without errors. On master 2 fail; with the change all 6 pass.

firebird-qa: of the 112 tests that run isql -x or extract metadata, 105 run; they fail the same 5 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
