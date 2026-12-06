# Pull request draft - not posted

**Title:** Fix #7803 - gbak -se -y logfile -b does not redirect error into logfile
**From:** `andrevanzuydam/tina4-phoenix:fix/gbak-service-log-errors` (`fe7b5463e4`) **into** `FirebirdSQL/firebird:master`

---

Fixes #7803.

With `-se` the server-side gbak writes the `-y` file, but `BURP_print_status`, `BURP_error` and `BURP_abort` return early in a service after setting the service status, so errors only travel to the client and appear on its console; the log ends without them (empty for an early failure). The change adds `serviceLogsToFile` (a service with an open `-y` file) and lets those functions print in that case - `burp_output` writes it to the file only. The service status is unchanged, so the console still shows the error.

## Testing

4 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/gbak-service-log-errors)) through the service manager: a backup of a missing database and a restore onto an existing file put their errors in the `-y` log and still on the console; a verbose backup logs as before with no ERROR. On master 2 fail; with the change all 4 pass.

firebird-qa: of the 207 gbak, backup and restore tests, 192 run; they fail the same 15 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
