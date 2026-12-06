# gbak -c stdin asks stdin for the next volume (#9187)

**Upstream check (2026-12-06).** No upstream PR. The reporter (basid-irk) put a patch for `os_read` in the issue and says "the minimal fix has been made"; aafemt and AlexPeshkoff would rather drop multi-volume backups altogether. This change is smaller than both: it leaves multi-volume alone for files. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** Measured on `sd-base`: half a backup piped to `gbak -c stdin` prints "Done with volume #0, "stdin" ... Name:", reads the pipe's leftovers as the next file name ("Could not open file name "@2) will be written..."") and dies with "expected backup description record". With a terminal, as in the report, it waits at that prompt until killed.

**Cause (read in source).** `os_read` treats a read of 0 bytes as the end of a volume and calls `next_volume`, which prompts on stdin. With a stdin restore that's the same stream the backup came on - there is no next volume to ask for.

**Fix.** `next_volume` raises message 50, "unexpected end of file on backup file", when reading in stdin mode. One check covers the POSIX and Windows `os_read`. Restoring through the service manager doesn't reach it (`getBytes` path), and backups and file restores are untouched.

**Proof.** [test.py](gbak-stdin-no-next-volume/test.py), embedded, 10 seconds a command:
- backup cut at half, and one byte before the end of its data: stops with message 50, no prompt
- unchanged: a whole backup through stdin, a restore from a file
- [red 2/4](gbak-stdin-no-next-volume/red-2026-12-06.md) on `sd-base`, [green 4/4](gbak-stdin-no-next-volume/green-2026-12-06.md)
- firebird-qa: gbak subset (207 tests), see PRS.md

**Branch.** `fix/gbak-stdin-no-next-volume` (`f081272733`), PR text in [PR.md](gbak-stdin-no-next-volume/PR.md), not posted.
