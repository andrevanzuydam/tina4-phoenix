# SUSPEND in a handler with a later WHEN ANY (issue 1323)

**Status 2026-12-21:** fixed on `fix/gh-1323-v3` (`ea36b0f20f`, one commit on master `ab8ca77377`), pushed to the fork. PR text in [PR.md](suspend-in-handler/PR.md), not posted: it waits for review 3 and the full firebird-qa run (Andre: "only after the qa run").

- **Cause (read in source, tested):** the loop in `BlockNode::execute()` goes on to `WHEN ANY` although the previous handler isn't finished, and overwrites the pending operation and the resume point.
- **Fix:** go on only if `EXE_looper()` returned the handler's own node and no jump is in progress.
- **How it got there:** version 1 tested `req_stall` (branch `fix/gh-1323`), version 2 the three flags (`fix/gh-1323-pr`), version 3 whether the handler ran to its end. Review 2 found the two cases without a flag.
- **Measured** ([jumps.sql](suspend-in-handler/jumps.sql), expected results written first): master fails 17 of 26, 5.0.4 the same 17; the fix passes 25, release and debug. c23 is the known change: `WHEN ANY` doesn't run after a handler with a nested handled error, where it used to replace the rest of the handler.
- **firebird-qa:** `core_3410_test.py` on `fix/core-3410-test`, two tests, red without the fix and green with it.
- **Crash (measured):** a handler with an autonomous transaction in which a nested block handles its own error, plus a later `WHEN ANY`, takes the server down on 3.0.14, 4.0.7, 5.0.4 (embedded, segmentation fault) and master (embedded, and as a SuperServer). Fixed by version 3 ([crash-autonomous.sql](suspend-in-handler/crash-autonomous.sql)). Found by review 3.
- **Reviews:** [1](suspend-in-handler/review-1.md), [2](suspend-in-handler/review-2.md) and [3](suspend-in-handler/review-3.md); 3 says merge, the code stands, all its text points are done.
- **To do:** full firebird-qa (`phoenix-qa-runs/h1323-gate.log`, compare with `qa.sh compare a6-f-full h1323-f-full`), fork CI. 5.0 has the same bug (measured); a backport changes results there, ask first.

Separate finds, all without the fix too:

1. **Now part of this fix.** EXIT, LEAVE and CONTINUE in a handler are lost when a later WHEN ANY exists (measured on 3.0.14, 4.0.7, 5.0.4 and master, [case3.sql](suspend-in-handler/case3.sql)). WHEN ANY runs, the code after the block runs, and the next error in the same request skips its handlers. No SUSPEND needed, so more serious than 1323.
2. **Work done after a SUSPEND in a handler isn't undone when the handler then fails** to an outer block (measured on master, [case2.sql](suspend-in-handler/case2.sql), `one_handler`).
3. A debug build aborts on the assert at `StmtNodes.cpp:653` when a block inside a handler suspends and then handles its own error (measured, one handler, `nested_block` in case2).
4. A debug build of master aborts on the savepoint assert in `execute_looper()` (`exe.cpp`) when an autonomous transaction fails inside a procedure that then suspends ([rh-auto.sql](suspend-in-handler/rh-auto.sql), `a1`). Same without the fix; release builds give the right row, 5.0 debug doesn't abort.
