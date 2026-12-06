# Pull request draft - not posted

**Title:** Fix #8257 - Wrong error code output in EDS
**From:** `andrevanzuydam/tina4-phoenix:fix/eds-remote-error-codes` (`067dfa3ade`) **into** `FirebirdSQL/firebird:master`

---

Fixes #8257.

`IscProvider::getRemoteError` read `p[1]` as the error code for every status argument. For a SQLSTATE argument that's the string's address (the report's ODBC case); for an OS error argument it's not a code either - with plain Firebird, ES ON EXTERNAL to a missing file prints `4339269276 : No such file or directory` on master. The change skips `isc_arg_sql_state` arguments and prints a code only for `isc_arg_gds` ones; other messages appear without a number.

## Testing

3 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/eds-remote-error-codes)) through the server, requiring every printed code to be a gds code and the message text to be there: attach to a missing file, a prepare error, a fetch error. On master the first fails; with the change all 3 pass. I couldn't run the ODBC case here; that part is from reading the code.

firebird-qa: of the 227 tests with EXECUTE STATEMENT or RDB$ERROR, 216 run; they fail the same tests as master, plus core_2140, which fails on every branch cut from 36fcb9c344. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
