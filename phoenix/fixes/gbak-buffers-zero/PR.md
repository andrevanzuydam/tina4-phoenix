# Pull request draft - not posted

**Title:** Fix #7588 - Impossible clear page buffers value in database header during restore
**From:** `andrevanzuydam/tina4-phoenix:fix/gbak-buffers-zero` (`e6e437deec`) **into** `FirebirdSQL/firebird:master`

---

Fixes #7588.

gbak used `gbl_sw_page_buffers == 0` to mean "switch not given", so `-buffers 0` was rejected and a restore always kept the page buffers value from the backup. The change adds `gbl_sw_page_buffers_set`, accepts a literal `0`, and on restore uses the switch whenever it was given; with 0 no `isc_dpb_set_page_buffers` is sent and the restored header has no value. `-buffers` on a backup is still refused.

## Testing

5 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/gbak-buffers-zero)) from a database with 2048 page buffers: `-buffers 0` restores 0, `-buffers 75` restores 75, no switch keeps 2048, a non-number is refused, and `-buffers` on a backup is refused. On master 2 fail; with the change all 5 pass.

firebird-qa: of the 207 gbak, backup and restore tests, 192 run; they fail the same 15 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
