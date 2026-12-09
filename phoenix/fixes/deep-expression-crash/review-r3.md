# Review r3 - deep expression crash (#739, #7585, #6763), fix 86ac1d2b48 against master cfe5b4e429

Everything below was run on this Mac (macOS arm64, release builds, SuperServer, 4 MB worker stacks): the fix on 3743, master on 3744, and embedded isql from copies of both engine roots (main thread, 8 MB). Scripts and logs are in `review3/mine/`. Every claim is marked **measured** or **read in source**. I couldn't take stack samples: `sample` and `lldb` need developer-tools authorization, and developer mode is off on this machine.

## What holds

- **Depth against master (server threads), measured.** For every shape I ran, the fix reaches at least master's depth, and the next level deeper gives a clean error where master crashes:

  | shape | fix works up to | master works up to | one deeper: fix / master |
  |---|---|---|---|
  | sum | 16405 | 16403 | error / crash |
  | concat | 3649 | 3648 | error / crash |
  | case | 8201 | 8200 | error / crash |
  | coalesce | 9721 | 9720 | error / crash |
  | agg-sum | 16404 | 16402 | error / crash |
  | where-or (`1 = 0` terms) | 14580 | 14578 | error / crash |
  | where-and | 9049 | 9049 | error / crash |
  | not | >60000 | >60000 | - |
  | view-col | 8191 | 8191 | BLR limit on both |
  | computed | 13106 | 13106 | BLR limit on both |
  | check | 16399 | 16380 | error / crash |
  | expr-index | 16377 works | 16377 | **hang** / crash (B1) |
  | psql-run | 16361 | 16359 | error / crash |

- **Embedded, measured.** Main thread: the fix gets 32509 terms against master's 32636. That's the stated cost of the reserve (127 terms) and nothing more.
- **Hot path, measured in the disassembly.** `ArithmeticNode::execute` gets 6 extra instructions per inlined `EVL_expr` (two loads, two compares, two branches). The frame stays at 0x70 bytes, and `stackOverflow()` stays out of line. That's negligible.
- **Read in source:** Classic on POSIX serves requests on `Thread::start` workers (server.cpp:1844, `Worker::start`), so Classic gets the extra stack too. Windows is unchanged: `checkStack()` compiles out without `__GNUC__`, and the bounds stay 0 there. The `thread_db` members are initialised in declaration order (`tdbb_thread` comes first). The bounds are written and read only by the thread that owns them.
- **The firebird-qa test, measured on the fix.** Run as the test runs it (stderr into stdout), the output matches the expected text exactly: three stack overflows, then `SHALLOW_SUM 1000`, and for test_2 one overflow, then the shallow sum. On Linux x64 (8 MB default thread stacks) the margins are wide: CASE overflows at about 16k against the 50k in the test. On master the first statement kills the server, so the test fails there as it should.

## Blockers

### B1. An overflow inside DML on an expression index now hangs the whole server, where master crashed
`src/jrd/tdbb.h:265` (the new check) together with `src/jrd/Savepoint.cpp:547` (failed backout) and the index key evaluation in `src/jrd/btr.cpp:692-720`.

- **Measured, server, fix:** `recreate table t_deep (a int); create index t_deep_x on t_deep computed by (a+a+...+a)` with 16400 terms succeeds. Then `insert into t_deep (a) values (1)` never returns (180 s timeout). After that, new attachments to the same database **and to `employee`** time out as well. The process sits at 0% CPU with every thread asleep, and fbguard can't recover it because nothing died. It happened twice: once in the middle of a limits run (the whole run stalled for 30+ minutes), and once by hand.
- **Measured, server, master:** the same insert crashes the server. A restart brings it back.
- **Measured, embedded, fix, 32500 terms:** the insert fails with `Error during savepoint backout - transaction invalidated / -Stack overflow`, the rest of the script runs, and then isql never exits. Master at 32500 runs the whole script fine. The embedded loss is accepted for depth, but not as a hang.
- **Read in source, unconfirmed:** the insert overflows while evaluating the index key. The savepoint undo then has to evaluate the same expression again to remove the index entry, overflows again, and `Savepoint::rollback` marks the transaction invalidated. That leaves a record version and index entries that can only be cleaned up by evaluating an expression this thread (and the GC thread, with the same or a smaller stack) can't evaluate. Something on the cleanup path (GC, detach or database shutdown, and it holds something global, because other databases block too) then waits forever. Find the exact wait with a debugger before you design the fix.
- **Change:** an overflow in undo, backout or garbage-collection paths must not leave the engine stuck. Options:
  - (a) Don't raise from `checkStack()` during backout/GC (a tdbb flag set by `VerbAction::undo` and the GC paths), and give those paths the full reserve. They then behave as on master there, so it's no worse than today.
  - (b) At DDL time, refuse an expression index, computed column, CHECK or default whose compile or evaluation needs more than about half the stack, so stored expressions can always be evaluated in backout and GC.
  - (c) Fix the waiter so an invalidated transaction can be cleaned up.

  Whichever you choose, add a QA case: an expression index deep enough that the insert overflows, then the statement must fail, a **new** attachment (to another database) must succeed, and the server must shut down cleanly.

### B2. OR chains over indexed columns, the shape of #6763 and #7585, still crash the server
`src/jrd/optimizer/Retrieval.cpp:2339-2400` (`Retrieval::matchOnIndexes`, unguarded, one recursion per OR level with `InversionCandidateList` and an `IndexScratchList` copy in each frame).

- **Measured, server:** `select count(*) from rdb$relations where rdb$relation_id = -1 or ... or rdb$relation_id = 0`. The fix works up to 10548 terms and **crashes** at the next depth the search tried (the server process died). Master: 10466 terms, then a crash.
- **Measured, embedded, fix:** the same chain, and also one alternating `rdb$relation_name = 'X'` and `rdb$relation_id = -1`, works up to 20855 terms, then SIGSEGV. An AND chain over an indexed column gives a clean error (17934).
- `limits.py` and the QA test only use `1 = 0` terms, which never reach index matching. That's why the gap didn't show. #6763's attached query is 10000 ORs over columns, and #7585's crash is in "building the plan", so as it stands the PR doesn't fix two of the three issues it names.
- **Change:** put `tdbb->checkStack()` in `matchOnIndexes`, and in whatever else recurses per OR level on this path (`composeInversion`, `InversionNode` compile, print and execution of nested OR bitmaps). Measure again with the indexed shape. Add an indexed-column OR chain to gh_739_test.py, or drop #6763 and #7585 from the PR.

## Should-fix

### S1. Boolean evaluation isn't guarded: a chain compiled shallow and run deep still crashes
`src/dsql/BoolNodes.cpp:248-324` (`BinaryBoolNode::execute`, `executeAnd`, `executeOr` call `arg->execute()` directly) and `:1756` (`NotBoolNode::execute`). Value nodes go through the checked `EVL_expr`; booleans don't.

- **Measured, server, fix:** `create function f_or returns int as begin return (select count(*) from rdb$database where 1 = 0 or ... (10000) or 1 = 1); end`. Warm it with one call, then `select char_length(f_or() || 'a' || ... (n)) from rdb$database` on the same attachment. At n = 3300, 3450, 3550 and 3600 the **server crashes**. n = 3000 works, and n = 3650 gives the clean error.
- **Measured, embedded:** n = 7000 and 7200 SIGSEGV; 7300 and up give the error.
- This is the realistic form of #7585: a long OR list in a stored routine, called from somewhere deep. In general, anything left unguarded crashes as soon as it starts within 32 KB of the limit, and PSQL or a deep expression can put it there.
- **Change:** `tdbb->checkStack()` at the top of `BinaryBoolNode::execute` and `NotBoolNode::execute` (or one inline `EVL_bool`-style wrapper used for every boolean `execute`), plus a QA case shaped like the one above.

### S2. Nested derived tables still crash the server (pre-existing, unguarded)
- **Measured, server:** `select count(*) from (select 1 x from (select 1 x from ... rdb$database) d) d`. The fix works up to 1831 levels, then **crashes**. Master: 1816, then a crash. Embedded fix: 3645, then SIGSEGV.
- **Read in source, likely:** the per-RSE recursion in DSQL `pass1_rse`/derived-table processing or the optimizer, outside the guarded expression passes. Nested `(select (select ...))` and `exists` stop at 256 contexts first, so they're safe.
- **Change:** guard the RSE recursion (`PASS1_rse`/`pass1_rse_impl`, `RseNode::pass1`, `Optimizer::compile`) and add the shape to `limits.py`.

### S3. The test set misses the shapes that still fail
`gh_739_test.py:48-58`. All three statements in test_1 fail in DSQL on the same connection. Nothing covers an indexed OR (B2), boolean execution (S1), DML on an expression index (B1), or "the server still accepts new attachments" (B1 passes the shallow-sum check, because that runs on the already-open connection).
- **Change:** add those cases, and check liveness from a new connection.
- **Also:** test_1 now runs on Windows, but it wasn't run there. It relies on #8255's SEH frames around prepare. That's probably fine, but say it in NOTES, or run it on Windows once.

### S4. `__builtin_frame_address(0)` forces a frame pointer where builds omit it
`src/jrd/tdbb.h:268`. **Read in source:** GCC marks a function that uses `__builtin_frame_address` as needing a frame pointer (`accesses_prior_frames`). That applies to every function that inlines `checkStack()`: `EVL_expr`'s callers, `doPass1`/`doPass2` callers, the DSQL visitors. `prefix.linux_amd64` already uses `-fno-omit-frame-pointer`. `prefix.linux_arm64:26` and the riscv64, ppc64el and s390x prefixes don't, so their recursive frames may grow, and the depth may drop below master's. That would break the hard rule on those targets. **Not measured** (there's no Linux arm64 here).
- **Change:** take the address of a local, or use `__builtin_stack_address()` where it exists, or run `limits.py` on Linux arm64 against master before merging.

### S5. FreeBSD and the other POSIX targets get nothing
`src/common/classes/Synchronize.cpp:261-264` and `ThreadStart.cpp:125-147`. **Read in source:** outside Linux and Darwin the bounds stay 0, so deep statements still kill the server on FreeBSD (and NetBSD, AIX, HP-UX, Solaris). FreeBSD has `pthread_attr_get_np()` + `pthread_attr_getstack()`, and the `LINUX || FREEBSD` branch is already there.
- **Change:** implement FreeBSD, or say in the PR and the code comment that only Linux and macOS are covered.

## Nits

- `ThreadStart.cpp:133-143` (Linux): a failing `pthread_attr_getstacksize` or `pthread_attr_setstacksize` is reported as `"pthread_create"`. Raise with the call that failed, as the Darwin block does.
- `ThreadStart.cpp:182-194` (Darwin): a second `pthread_attr_getstacksize` call right after the AIX/Darwin block. Fold it into that block: `if (stack_size < 0x400000L) stack_size = 0x400000L; stack_size += STACK_RESERVE;` and one `setstacksize`.
- `Nodes.h:683`: the check in `dsqlFieldRemapper` is redundant, because `FieldRemapper::visit` (pass1.cpp:326) already checks before calling it.
- The DSQL visitors and `RecordSourceNodes.cpp:148,200` call `JRD_get_thread_data()`. That's a TLS lookup per node, and on Windows a TLS call whose `checkStack()` is empty. Where a `tdbb` or `csb` is at hand, pass it, or compile the call out where the check is a no-op.
- `Synchronize.h:91-107`: stack geometry and an engine-specific reserve sit in `ThreadSync`, a sync-object class. A core developer would more likely put "this thread's stack bounds" in a small common helper (for example next to `ThreadStart`), and keep the reserve with `thread_db`.
- **Read in source, Linux main thread (embedded only):**
  - With `ulimit -s unlimited`, glibc reports the gap down to the previous mapping as stack. The limit then lands inside the kernel's `stack_guard_gap`, so the check never fires before SIGSEGV.
  - glibc older than 2.27 includes the guard page in the reported size, so the reserve shrinks by that much. On 64 KB-page arm64 kernels it's gone completely.

  Neither is a regression; both are worth a comment.
- `gh_8255_test.py` is skipped outside Windows. With this change it could run everywhere.

VERDICT: rework
