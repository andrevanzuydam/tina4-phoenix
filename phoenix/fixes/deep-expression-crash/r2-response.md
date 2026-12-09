# Answers to reviews r1 and r2 (issue 739)

Branch `fix/deep-expression-crash`, upstream master `991799369b` merged in (`6e3d5525d1`, no conflicts). Commits: `add1eea1aa` (r1 answers), `83e42610a5` (r2 answers). Every number below was measured on macOS arm64 release builds, SuperServer, unless it says Linux (arm64 release builds with clang, Ubuntu 24.04, in the `fb9280` container). Raw output in [gate/](gate/).

## Review r1 ([review-r1.md](review-r1.md))

| Finding | What we did | Evidence |
|---|---|---|
| S1 - address of a local; no upper bound | `checkStack()` compares `__builtin_frame_address(0)` with both ends of the thread's stack (`tdbb_stack_low` <= frame < `tdbb_stack_limit`); an address off the stack is never an overflow | read in source; no ASan build was run |
| S2 - unguarded siblings | `limits.py` binary-searches the deepest statement of 23 shapes on master and the fix. On `6e3d5525d1` it found two crashes: 9,050 ANDed conditions (`findPossibleJoins`) and a 13,120-term GROUP BY (`PASS1_node_match` / `dsqlMatch`). Both now checked. r2 then found a third, below | [r1-limits](gate/r1-limits.txt), crash reports by engine UUID (`crashes.py`) |
| S3 - Windows raises another error | POSIX now raises `isc_exception_stack_overflow` (HY001), the error #8255's SEH frame raises on Windows. The firebird-qa test expects the same text on every platform | [r3-test](gate/r3-test.txt) |
| S4 - cost on `EVL_expr` | The bounds are copied into `thread_db` when it's built, and the error is raised out of line (`thread_db::stackOverflow()`), so the check is a frame-address compare against two members. r2 timed a 15M-iteration loop: fix 5.3-6.0 s, master 4.0-5.4 s, spread inside each build wider than the gap on a shared machine - **no number we can stand behind yet** | review-r2.md |
| N1 `#if` layout | one code path at the end of `initStackBounds()` | |
| N2 placement | open: r2 repeats it (nit 9) | |
| N4 `<cstdint>` | included in Synchronize.h | |

### Found while answering r1: the guard made statements stop earlier than master

The rule "nothing that works on master stops working" was red on `6e3d5525d1`: the deepest sum that works was 14,476 terms against master's 16,403 (other shapes 7-12% lower). Two causes, both fixed in `add1eea1aa`:

1. The 256 KB kept for raising the error came out of the thread's 4 MB. Threads the engine starts now get that much more stack.
2. Inlining `ERR_post(Arg::Gds(...))` into every recursive caller put the status object in each frame. With the raise out of line the frames don't grow: after both changes the sum reaches 16,405 (master 16,403).

## Review r2 ([review-r2.md](review-r2.md)) - verdict rework

| Finding | Status | Evidence |
|---|---|---|
| B1 - Linux threads never got the extra stack (they're created in a separate `pthread_create(..., NULL, ...)` branch) | fixed in `83e42610a5`: the Linux branch builds an attribute with the default size plus the reserve | red: Linux fix sum 31,694 vs master 32,716 ([linux-r2](gate/linux-r2-limits.txt), [linux-master](gate/linux-master-limits.txt)); green: [linux-r3](gate/linux-r3-limits.txt) |
| B2 - computed column / expression index with 40,000 terms still crashed (`DsqlDescMaker::fromNode`, then `GEN_expr`) | fixed: both checked; cases `computed-40k` and `index-40k` added to test.py | red on `add1eea1aa`: both CRASH; green on `83e42610a5`: 12/12 ([r3-test](gate/r3-test.txt)) |
| S3 - `dsqlFieldRemapper` recursion below the guarded `visit()` | check added to the base `ExprNode::dsqlFieldRemapper`. **No red case**: the crash dump r2 found couldn't be tied to a statement, and `count(*) + 1 + ... + 1` and GROUP BY/ORDER BY/AND/sum at 20k-400k all give the clean error on `add1eea1aa` | `agg-sum` shape, [r3-limits](gate/r3-limits.txt) |
| S4 - other unguarded walks (`getDesc`, `NodeCopier`, `sameAs`, `computable`, ...) | **open**: no crash on macOS arm64 or Linux arm64 for any shape measured; x86-64/gcc not measured here | |
| S5 - the reserve comes out of stacks the engine doesn't start | **open - design question for Andre**, see below | embedded isql on macOS (main thread, 8 MB): master 32,637 terms, fix 31,615 (-3.1%) |
| S6 - commit messages | open: the branch can't be rewritten (no force-push); the PR body describes the change, and upstream squashes on merge | |
| N7 skip reason in the qa test | open: `looper_seh` (exe.cpp) may cover evaluation on Windows too (read in source by r2); the reason needs rewording or a Windows run | |
| N8 fbguard claim | read in source: `firebird.init.d.*` start `fbguard -forever`, which firebird-qa's `docker/setup.sh` uses through `/etc/init.d/firebird start`. Not run here | |
| N9 placement, N10 x86-64 frame pointer, N11 issue numbers in comments, N12 broken `subquery` shape | open | |

## The open design question (S5)

Threads the engine starts (every server worker, in SuperServer and Classic - Classic's child process runs `SRVR_multi_thread` too, read in source) get the reserve added, and reach master's depth or one or two levels more. Threads it doesn't start - an application's own threads in embedded use, the main thread of embedded isql/gbak - lose the reserve from their own stack: 3.1% on an 8 MB main thread, measured; r2 works out 25% on a 1 MB thread (theory). That breaks "nothing that works on master stops working" for embedded use. The options:

1. **Check only threads the engine starts.** Bounds are set where `Thread::start` creates the thread, not for threads the engine merely visits. Embedded threads behave exactly as on master: no lower limit, and no protection either. Meets the rule to the letter.
2. **Shrink the reserve to what raising the error needs**, measured (unwinding from the deepest check plus the largest unchecked run between two checks), maybe 32-64 KB, or scale it with the stack. Every thread is protected; embedded threads still lose a little (well under 1% on 8 MB, theory until measured).
3. **Keep 256 KB** and name the embedded loss in the PR.
