# isql prints "Rolling back work." for SET TRANSACTION in a script (#8013)

**Upstream check (2026-12-06).** No upstream PR; mrotteveel traced it to any SET TRANSACTION in a script. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** A script `set transaction read committed lock timeout 5; insert ...; commit;` ends with "Rolling back work." although everything committed. Measured: also with SET TRANSACTION twice, and with KEEP_TRAN_PARAMS off.

**Cause (read in source).** isql keeps a user transaction (`M__trans`), started at connect and again before a statement after a COMMIT. SET TRANSACTION (`newtrans`) first calls `end_trans`, which in a script rolls the current one back and prints the message - also when no statement ran in it.

**Fix.** `M__trans_used`: cleared when a transaction starts, set when a statement other than SET TRANSACTION runs in it (DDL under AUTODDL runs elsewhere). `end_trans` rolls back an unused transaction quietly; a used one gets the message, or the question interactively, as before.

**Proof.** [test.py](isql-set-transaction-message/test.py), checking the message and the rows kept:
- SET TRANSACTION first, after a COMMIT, twice: no message, work kept
- unchanged: uncommitted INSERT or a SELECT before SET TRANSACTION still print it (and the INSERT is rolled back)
- [red 3/5](isql-set-transaction-message/red-2026-12-06.md) on master `9ee1900666`, [green 5/5](isql-set-transaction-message/green-2026-12-06.md)
- firebird-qa: the 54 SET TRANSACTION tests (49 run) fail the same 5 as master

**Branch.** `fix/isql-set-transaction-message` (`8ed61ef382`), PR text in [PR.md](isql-set-transaction-message/PR.md), not posted.
