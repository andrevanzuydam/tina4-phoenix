# Pull request draft - not posted

**Title:** Fix #6470 - Nbackup advertises invaldi e-mail address
**From:** `andrevanzuydam/tina4-phoenix:fix/nbackup-header-email` (`2c5d244e80`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6470.

nbackup's header still gives `skidder@bssys.com`, which no longer takes mail. The change keeps the authors' names and drops the addresses from NBACKUP messages 3 and 4. Only the bssys address was reported dead; I dropped the BroadView one as well so the two lines read the same, and can put it back if you'd rather keep it.

## Testing

5 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/nbackup-header-email)): no addresses, names, funding line and usage still printed. On master 2 fail; with the change all 5 pass.

firebird-qa: the 13 tests that mention nbackup (10 run) fail the same 5 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
