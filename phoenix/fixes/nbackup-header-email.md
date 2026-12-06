# nbackup's header gives a dead e-mail address (#6470)

**Upstream check (2026-12-06).** No upstream PR touches the header; #6470 (2019) has no comments. Branch cut from `36fcb9c344`.

**Problem.** `nbackup` with no options prints a header naming Nickolay Samofatov at `skidder@bssys.com`, which no longer takes mail (the report), and Sean Leyne at `sean@broadviewsoftware.com`, from the same era.

**Fix.** NBACKUP messages 3 and 4 in `src/include/firebird/impl/msg/nbackup.h` keep the names and drop both addresses. Only the bssys address is reported dead; the BroadView one goes too so the two lines match - a reviewer may prefer to keep it.

**Proof.** [test.py](nbackup-header-email/test.py): no bssys or broadviewsoftware address, names, funding line and usage still printed. [red 3/5](nbackup-header-email/red-2026-12-06.md) on master `9ee1900666`, [green 5/5](nbackup-header-email/green-2026-12-06.md). firebird-qa: the 13 tests that mention nbackup (10 run) fail the same 5 as master.

**Branch.** `fix/nbackup-header-email` (`2c5d244e80`), PR text in [PR.md](nbackup-header-email/PR.md), not posted.
