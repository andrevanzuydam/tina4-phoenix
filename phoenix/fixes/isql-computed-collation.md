# `isql -x` drops the collation of computed columns (#6382)

**Upstream check (2026-12-06).** No upstream PR covers it; #6382 (2019) has only the reporter's comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** The 2019 report's script failure doesn't happen on 6.0 (computed columns are created as placeholders and filled in at the end), but the round trip still loses something: computed columns with a collation (WIN_PTBR, UNICODE_CI) come back with the character set's default collation - their sorting and comparisons change silently in the copy.

**Cause (read in source).** `listRelationComputed` writes `ALTER col TYPE ... CHARACTER SET x COMPUTED BY (...)` without COLLATE, with a comment that ALTER TABLE didn't allow it. 6.0 accepts `TYPE ... CHARACTER SET x COLLATE y COMPUTED BY`, and an ALTER without COLLATE resets the column's collation (CORE-2426).

**Fix.** The line now carries the character set and collation together whenever the character set isn't the default or there is a collation. CHARACTER SET is always written with COLLATE: without it ALTER ... TYPE resolves the collation against NONE ("COLLATION UNICODE_CI for CHARACTER SET NONE is not defined").

**Proof.** [test.py](isql-computed-collation/test.py): schema in a UTF8 database, `isql -x`, replay, compare each column's collation: WIN1252/WIN_PTBR computed columns (explicit and from the expression), a UTF8/UNICODE_CI one, plain and numeric computed columns, a computed column added later. Red 8/12 on upstream, [green 12/12](isql-computed-collation/green-2026-12-06.md). firebird-qa: the 61 tests running `isql -x` fail the same 1 as master.

**Branch.** `fix/isql-computed-collation` (`87136ed838`), PR text in [PR.md](isql-computed-collation/PR.md), not posted.
