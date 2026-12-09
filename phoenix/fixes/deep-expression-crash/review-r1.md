# Review r1 - deep-expression-crash (#739)

Branch `origin/fix/deep-expression-crash` (`236902e3ee`), merge base `5d98ffcee2`, reviewed against upstream/master `54936f761c` (2026-12-07). Net diff: 7 files, +80/-2.

## Upstream state (check 7) and the #739 claim

- None of the 7 touched files changed upstream since the merge base (8 upstream commits since, all unrelated). The branch merges cleanly onto today's upstream/master (`git merge-tree`).
- `isc_err_stack_limit` is still raised nowhere in upstream `src/`. The only stack-overflow handling upstream is still #8255's SEH frame, `#ifdef WIN_NT` (`src/dsql/dsql.cpp:474`, `src/jrd/exe.cpp:1983`).
- No upstream PR for #739, #6467, #6763, "stack limit", "stack overflow" or "checkStack" other than #8255 (merged, Windows only). In #8255 hvlad gives two reasons the guard is Windows-only: "it can't catch stack overflow on other platforms" and a measured performance penalty on Linux (firebird-devel, "UDF vs UDR speed", 2024-01-10). This branch answers the first reason. The second one is the review question a core developer will ask (see S4).
- firebird-qa `tests/bugs/gh_8255_test.py` is still `skipif(platform.system() != 'Windows')`, and its note says "On Linux this query still crashes server".
- **The 2026-12-05 comment on #739 still holds:** upstream hasn't fixed it, and the fork fixes it. Two things to note. The PR is still unopened (PR.md: "not posted"; our open PRs are #9407, #9413, #9415). And the comment says the fork raises "stack size insufficient" "the way #8255 does on Windows", but Windows raises a different error (`isc_exception_stack_overflow`, SQLSTATE HY001, "Stack overflow. The resource requirements..."; `src/common/isc_sync.cpp:1067`). Only the mechanism matches, not the message (see S3).

## Findings

### Blockers

None.

### Should-fix

**S1 - `src/jrd/tdbb.h:261-266`: the address of a local isn't a reliable stack position, and the check has no upper bound.**
`const char probe = 0; if (&probe < limit)` takes any address below the limit as "out of stack". Two real cases where `&probe` isn't on the thread's stack:
- ASan with `detect_stack_use_after_return` (the default on Linux since LLVM 15) puts locals whose address is taken on a heap "fake stack". Heap addresses are below the thread stack on Linux, so every `checkStack()` would raise `isc_err_stack_limit` and a sanitizer build couldn't run a single query. People do run ASan on Firebird (#9019 was found that way).
- Code that calls back into the engine on its own stack (a plugin's coroutine or green thread, an external engine's runtime) gets the same false error.
Concrete change: take the frame address and check that it is inside the known stack before calling it low. Keep the stack top next to the limit:
```cpp
void checkStack() const
{
	const auto sp = reinterpret_cast<uintptr_t>(__builtin_frame_address(0));	// _AddressOfReturnAddress() on MSVC

	if (sp < tdbb_thread->getStackLimit() && sp >= tdbb_thread->getStackLow())
		ERR_post(Arg::Gds(isc_err_stack_limit));
}
```
(`computeStackLimit` already has `low`; store it too.)

**S2 - siblings: central recursion points left unguarded, and only select-list shapes tested.**
The guard works only if every deep recursion goes through a guarded frame before an unguarded one runs out of stack. The sweep shows that for select-list expressions on macOS release builds. It doesn't show it for other paths, and frame-size ratios change with the compiler and with debug builds. Unguarded single entry points, each recursing once per level:
- `NodeCopier::copy` (`src/dsql/Visitors.h:226`): view expansion, computed fields, defaults (`src/jrd/Statement.cpp:335`), check constraints, triggers. A deep expression in a view column is copied from a shallow pass1 frame and runs the whole depth unguarded.
- `GEN_expr` (`src/dsql/gen.cpp:124`): BLR generation after dsqlPass has completed.
- `DsqlDescMaker::fromNode` (`src/dsql/make.cpp:104/118`): `make`/`makeDsqlDesc` recursion.
- CMP `getDesc` and the optimizer walks (`computable`, `findDependentFromStreams`, `possiblyUnknown`, `sameAs`) for WHERE, GROUP BY and ORDER BY.
Change: add `tdbb->checkStack()` (or `JRD_get_thread_data()->checkStack()`) to `NodeCopier::copy`, `GEN_expr` and both `DsqlDescMaker::fromNode`. Extend `sweep.py` with a deep expression in WHERE, in GROUP BY/ORDER BY, in a view column selected from, in a computed column, in a CHECK constraint and in an expression index, so the coverage claim is measured and not assumed. Without the extended sweep, "no crash" is proven only for select-list expressions.

**S3 - error parity with Windows, and the firebird-qa test (checks 4 and 6).**
POSIX now raises `isc_err_stack_limit` (HY013). Windows raises `isc_exception_stack_overflow` (HY001) for the same statement through #8255. The only QA test for this (`tests/bugs/gh_8255_test.py`) expects the HY001 text, so removing its Windows-only skip would make it fail on Linux. Either:
- raise `isc_exception_stack_overflow` on POSIX too, and the upstream QA change is just dropping the `skipif` from gh_8255_test.py; or
- keep `isc_err_stack_limit`, explain the choice in the PR, and propose a gh_8255_test change that expects the platform's message.
Both ways a firebird-qa change is needed upstream: the existing test doesn't run on Linux, so nothing in QA would catch a regression of this fix. The PR draft doesn't mention it. Our own `test.py` is fine as the red/green proof (red: 6 crashes on master; green: 9/9; Linux 8/8). It uses the Python driver, which is acceptable here because this isn't a parameter-description bug.

**S4 - `src/jrd/evl_proto.h:57`: a check on the hottest path without a number.**
`EVL_expr` runs for every expression evaluation. hvlad's documented reason for not guarding Linux was a performance penalty. The PR claims "one comparison" but gives no measurement, and the actual cost is two dependent loads (`tdbb->tdbb_thread`, then `->stackLimit`) plus a branch. Change: copy the limit (and the low bound from S1) into `thread_db` when it's constructed (`tdbb.h:224`, next to `tdbb_thread`), so the check reads a member on the same cache lines `JRD_reschedule` already touches. Then put a before/after timing in the PR, e.g. `execute block` with a 10M-iteration loop of simple arithmetic, master vs branch, release build. Without the number this will be the first review comment.

### Nits

**N1 - `src/common/classes/Synchronize.cpp:239-268`: the `#if` layout.** A second `#if defined(DARWIN) || defined(LINUX)` block after `#else return 0; #endif` is hard to read. Put the `return` in each branch (`#if DARWIN ... return ...; #elif LINUX ... return ...; #else return 0; #endif`), or use a small `static uintptr_t limitFrom(uintptr_t low, size_t size)`.

**N2 - placement.** Stack bounds aren't a sync-primitive concern. `ThreadSync` works as the per-thread holder (it's created on the owning thread, in `threadStart` and lazily in `getThread`, so the bounds come from the right thread). But a core developer may ask for the OS-specific part in `os/posix/os_utils.cpp` (`os_utils::getStackBounds`) with `ThreadSync` only caching it. Worth a sentence in the PR.

**N3 - other POSIX.** FreeBSD has `pthread_attr_get_np` (same shape as the Linux branch, `<pthread_np.h>`). Also Windows: `GetCurrentThreadStackLimits` would give the same early, clean error there, with SEH kept as the backstop. Neither is required; the PR already says FreeBSD keeps today's behaviour.

**N4 - line length and prefixes.** The new comments in `Synchronize.cpp:235-238` and `Synchronize.h` run past 90 columns; the guide prefers under 80. `Firebird::Arg::Gds` in `tdbb.h:266`: follow the header (it's inside `namespace Jrd`, so the prefix stays; fine). `<cstdint>` for `uintptr_t` in `Synchronize.h` is only included transitively.

**N5 - compile-ok, load-fails asymmetry.** The PR documents that a deep PSQL body compiles and is stored, then fails on BLR load (sweep: 15,000 terms). For a database `ON CONNECT` trigger that means every connection fails until someone connects with `-nodbtriggers`. That is still better than losing the server, but say it in the PR. A follow-up could check the stored BLR's parse depth at DDL time.

**N6 - #739 comment wording.** "the way #8255 does on Windows" reads as the same error. If S3 keeps `isc_err_stack_limit`, correct it when the PR link is added: "the same idea as #8255 on Windows, with the existing `isc_err_stack_limit` error".

## Other checks

- **Threads (2):** `stackLimit` is `const`, computed in the `ThreadSync` constructor on the owning thread and read only by that thread. No shared state, no races. `tdbb_thread` lives longer than any `thread_db` on that thread (`threadStart` deletes it after the routine returns).
- **Lifetimes / fb_assert:** no open/close or register/release pairs touched. `ERR_post` from the guarded points runs where errors are already raised (pass1/pass2, PAR, EVL, DSQL), and latches held during `EVL_expr` are unwound by the existing exception path. A debug build wouldn't object; `JRD_get_thread_data()` in DSQL returns a `tddDBB` there.
- **Reserve:** 256 KB out of 4 MB (macOS threads) or 8 MB (Linux default) is enough for `ERR_post` and unwinding. Threads with less than 512 KB of stack get limit 0 (no check), which is safe.
- **Behaviour change (4):** depths that used to work on Linux's 8 MB stack still work (sum-20k returns its value there). Depths that worked on macOS but are now within 256 KB of the end stop with the error instead of a near miss. No firebird-qa test pins a working depth there: core_5366 (255+ flat CASE branches) passes on both. qa-master-failing.txt and qa-fix-failing.txt are identical (82 each).
- **Style (5):** tabs, braces, `const`, `nullptr`, `constexpr`, comment says why with the issue number: matches the team's habits apart from N1, N2 and N4.

VERDICT: merge after fixes
