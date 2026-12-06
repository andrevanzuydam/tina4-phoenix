# Pull request draft - not posted

**Title:** Fix #9187 - gbak -c stdin must not request next backup file
**From:** `andrevanzuydam/tina4-phoenix:fix/gbak-stdin-no-next-volume` (`f081272733`) **into** `FirebirdSQL/firebird:master`

---

Fixes #9187.

When a restore from stdin runs out of data, `os_read` calls `next_volume`, which prompts for another file and reads the answer from stdin - the stream the backup came on. The pipe's leftovers become a file name, or with a terminal gbak waits for one. The change makes `next_volume` stop with message 50, "unexpected end of file on backup file", when reading in stdin mode. Multi-volume restores from files are left as they are; the one check covers both `os_read` versions.

## Testing

4 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/gbak-stdin-no-next-volume)): a backup cut at half, and one byte before the end of its data, piped to `gbak -c stdin` now stops with message 50 and no prompt; a whole backup through stdin and a restore from a file still work. On master the two cut cases prompt and fail on garbage; with the change all 4 pass.

firebird-qa: QA_SUBSET. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
