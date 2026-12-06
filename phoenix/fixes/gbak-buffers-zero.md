# gbak can't restore with no page buffers in the header (#7588)

**Upstream check (2026-12-06).** No upstream PR mentions #7588; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** A database with `gfix -buffers 2048` keeps 2048 through backup and restore, and `gbak -c -buffers 0` is refused: "expected page buffers, encountered "0"". There's no way to restore without the value.

**Cause (read in source).** burp.cpp keeps the switch in `gbl_sw_page_buffers` and uses 0 to mean "not given", so a literal 0 is rejected; restore.epp only overrides the backup's value when the switch is non-zero.

**Fix.** `gbl_sw_page_buffers_set` records that `-buffers` was given; a literal `0` is accepted; restore uses the switch whenever it was given, and with 0 sends no `isc_dpb_set_page_buffers`, so the header has none. Backup still refuses `-buffers`, now also for 0.

**Proof.** [test.py](gbak-buffers-zero/test.py), source header 2048:
- `-buffers 0` gives 0, `-buffers 75` gives 75, no switch keeps 2048
- a non-number is still refused; `-buffers` on a backup is refused ("only on restore or create")
- [red 3/5](gbak-buffers-zero/red-2026-12-06.md) on master `9ee1900666`, [green 5/5](gbak-buffers-zero/green-2026-12-06.md)
- firebird-qa: the 207 gbak tests (192 run) fail the same 15 as master

**Branch.** `fix/gbak-buffers-zero` (`e6e437deec`), PR text in [PR.md](gbak-buffers-zero/PR.md), not posted.
