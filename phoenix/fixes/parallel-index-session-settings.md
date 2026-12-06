# Parallel index build ignores the session's time zone and DECFLOAT rounding (#9280)

**Upstream check (2026-12-06).** No comments, no upstream PR. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** Measured on `sd-base`, embedded, 4K pages, 30,000 rows over 3 pointer pages. A session at `set time zone '+12:00'` and `set decfloat round down` builds `computed by (cast(z as timestamp))`, `computed by (cast(d as integer))` and a partial index `where cast(d as integer) = 2`. With 4 workers each index finds 11,424 rows where a natural scan finds 30,000; with 1 worker all 30,000. That's wrong results for SELECT, and for UPDATE and DELETE through those indexes, as the report says.

**Cause (read in source).** `IndexCreateTask` gives the first work item the creator's attachment and the others an attachment from `WorkerAttachment`'s pool. Each pooled attachment has its own default session. The workers evaluate the expression and condition in that session, so their keys use the machine's time zone and HALF_UP rounding. Measured: the creator's share of the rows is found, the workers' isn't.

**Fix.** The task records the creator's `att_current_timezone` and `att_dec_status`. Each worker attachment runs with them and gets its own values back before it returns to the pool, so a later task or sweep using the same worker isn't left in the old session's settings.

**Proof.** [test.py](parallel-index-session-settings/test.py) builds [parindex.cpp](parallel-index-session-settings/parindex.cpp) and runs it embedded with 1 and with 4 workers:
- time zone expression, DECFLOAT expression, DECFLOAT partial index: index count equals natural count (30,000)
- the table really has more than one pointer page, or the check proves nothing
- a new session on default settings builds another index with the same workers and still matches natural. That guards the give-back, though it couldn't be shown red without breaking the fix (theory: the pool keeps the workers)
- [red 7/10](parallel-index-session-settings/red-2026-12-06.md) on `sd-base` (the three 4-worker index checks), [green 10/10](parallel-index-session-settings/green-2026-12-06.md); 8 workers by hand, all correct
- firebird-qa: expression index / time zone / parallel subset (202 tests), see PRS.md

**Not covered.** Other session state doesn't reach the workers either - `SET BIND`, context variables (read in source). Whether any of it can change an index key wasn't checked; only time zone and DECFLOAT were measured.

**Branch.** `fix/parallel-index-session-settings` (`1c50a2879a`), PR text in [PR.md](parallel-index-session-settings/PR.md), not posted.
