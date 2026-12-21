# SUSPEND in a handler when a second handler matches (issue 1323)

**Status 2026-12-21:** fixed on `fix/gh-1323` (`c203d44458`, on master `ab8ca77377`), pushed to the fork. PR text drafted in [PR.md](suspend-in-handler/PR.md), not posted.

- **Cause (read in source):** the loop in `BlockNode::execute()` starts the next matching handler while the first is suspended (`req_stall`).
- **Fix:** leave the loop when the handler has suspended. Handlers that don't suspend still all run when they match; that is issue 3643, a design question for the maintainers.
- **Measured** ([h1323.sql](suspend-in-handler/h1323.sql)): 5.0.5 raises the error, master loses the rows silently in 6 of 7 procedures, the fix returns them all, release and debug.
- **firebird-qa:** `core_3410_test.py` on our qa fork, `fix/core-3410-test`; red on the same engine without the fix (7 of 8 rows missing), green with it (measured).
- **To do:** full firebird-qa (queued, `phoenix-qa-runs/h1323-gate.log`), independent review (running), fork CI, 5.0 backport to consider.

Separate find: a debug build of master aborts on the savepoint assert in `execute_looper()` (`exe.cpp`) when an autonomous transaction fails inside a procedure that then suspends ([rh-auto.sql](suspend-in-handler/rh-auto.sql), `a1`). Same without the fix; release builds give the right row, 5.0 debug doesn't abort.
