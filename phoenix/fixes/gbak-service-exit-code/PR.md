# Pull request draft - not posted

**Title:** Fix #5789 - gbak isn't returning exit code about errors when using service manager (-se)
**From:** `andrevanzuydam/tina4-phoenix:fix/gbak-service-exit-code` (`f1ec614d3f`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5789.

Restoring a truncated backup through `-se` prints "ERROR: Backup incomplete" and exits with 0 (1 without `-se`), also on Linux/macOS. The multi-volume prompt in `mvol.cpp` leaves via `BURP_exit_local(FINI_ERROR)` without setting the service status, and the client side of gbak only sees a failure through that status.

The change: `BURP_exit_local` puts msg 83 ("Exiting before completion due to errors") in the service status for FINI_ERROR when the status is still empty, which covers the other such exits too.

## Testing

6 cases with the embedded service manager ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/gbak-service-exit-code)): truncated backup through the service now exits non-zero; direct restore, good restore/backup, restore onto an existing file and backup of a missing database unchanged. On master 1 fails; with the change all 6 pass.

firebird-qa: the 164 tests with gbak, backup or restore fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
