# SUSPEND in a handler with a later WHEN ANY (issue 1323)

**Status 2026-12-21:** fixed on `fix/gh-1323-pr` (`e365d9ed10`, one commit on master `ab8ca77377`; the first version is `fix/gh-1323`, same code, other comment), pushed to the fork. PR text drafted in [PR.md](suspend-in-handler/PR.md), not posted.

- **Cause (read in source):** the loop in `BlockNode::execute()` goes on to `WHEN ANY` while the first handler is suspended (`req_stall`). That handler never runs, but its turn replaces the pending operation and the resume point.
- **Fix:** leave the loop when the handler has suspended. `WHEN ANY` still runs after a handler that doesn't suspend; that is issue 3643, a design question for the maintainers.
- **Measured** ([h1323.sql](suspend-in-handler/h1323.sql)): 5.0.5 raises the error, master loses the rows silently in 6 of 7 procedures, the fix returns them all, release and debug.
- **firebird-qa:** `core_3410_test.py` on our qa fork, `fix/core-3410-test`; red on the same engine without the fix (6 of 7 rows missing), green with it (measured).
- **To do:** full firebird-qa (queued, `phoenix-qa-runs/h1323-gate.log`), fork CI, 5.0 backport to consider.

- **Review 1** ([review-1.md](suspend-in-handler/review-1.md)): merge after fixes, all text, all done; its scripts are `case1.sql` to `case3.sql`.

Separate finds, all without the fix too:

1. **EXIT, LEAVE and CONTINUE in a handler are lost when a later WHEN ANY exists** (measured on 3.0.14, 4.0.7, 5.0.4 and master, [case3.sql](suspend-in-handler/case3.sql)). WHEN ANY runs, the code after the block runs, and the next error in the same request skips its handlers. No SUSPEND needed, so more serious than 1323. Same loop: leaving it on `req_leave | req_continue_loop` looks like the fix (theory). Fix candidate.
2. **Work done after a SUSPEND in a handler isn't undone when the handler then fails** to an outer block (measured on master, [case2.sql](suspend-in-handler/case2.sql), `one_handler`).
3. A debug build aborts on the assert at `StmtNodes.cpp:653` when a block inside a handler suspends and then handles its own error (measured, one handler, `nested_block` in case2).
4. A debug build of master aborts on the savepoint assert in `execute_looper()` (`exe.cpp`) when an autonomous transaction fails inside a procedure that then suspends ([rh-auto.sql](suspend-in-handler/rh-auto.sql), `a1`). Same without the fix; release builds give the right row, 5.0 debug doesn't abort.
