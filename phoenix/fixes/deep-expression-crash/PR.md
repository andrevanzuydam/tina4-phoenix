# Pull request draft - text approved by Andre 2026-12-04, not posted

**Title:** Fix #739 - Stack overflow on large arithmeitcs in select
**From:** `andrevanzuydam/tina4-phoenix:fix/deep-expression-crash` (`236902e3ee`) **into** `FirebirdSQL/firebird:master`

---

Fixes #739. Also fixes #6467 (CORE-6223, its duplicate) and #6763 (10,000 ORs; on master 100,000 ORs crash, with the change they get the stack error).

On Linux and macOS a deep enough expression still crashes the whole server process: `select 1+1+...+1 from rdb$database` with 200,000 terms on Linux, 20,000 on macOS, and much shallower `||` chains, nested `CASE` or `COALESCE`. #8255 catches the overflow with an SEH frame, which only exists on Windows. This makes the recursion stop with the existing `isc_err_stack_limit` ("stack size insufficient to execute current request") on POSIX too.

## Problem

Compiling and running an expression recurses once per level - in DSQL (`dsqlPass`, `setParameterType`, the visitors), in BLR parsing, in both compile passes and in evaluation - until the thread's stack runs out and the process dies (`SIGSEGV`/`SIGBUS` on the guard page). Every attachment goes with it. The first place to overflow depends on the shape: `pass2` for long sums, `EVL_expr` for `||` chains (which compile fine and overflow while running), `PAR_parse_node` for nested `CASE`, `dsqlAggregateFinder` for nested `COALESCE`.

`isc_err_stack_limit` was already in the message file and wasn't raised anywhere.

## Fix

- `ThreadSync` works out once per thread how low its stack may go - `pthread_get_stackaddr_np`/`pthread_get_stacksize_np` on macOS, `pthread_getattr_np`/`pthread_attr_getstack` on Linux - keeping 256 KB for raising and handling the error. Where neither is available (Windows, where #8255's SEH frame stays, and other systems) the limit is 0 and nothing changes.
- `thread_db::checkStack()` compares the current stack position with that limit and raises `isc_err_stack_limit` past it.
- It's called where the recursion goes through one place: `doDsqlPass`, `PASS1_set_parameter_type`, the six DSQL visitors' `visit()`, `PAR_parse_node`, `doPass1`, `doPass2` and `EVL_expr`. In `EVL_expr` it sits next to `JRD_reschedule()`, which already runs for every evaluation; the check is one comparison against a value cached in the thread's `ThreadSync`.

A deep procedure body can now compile and be stored, then fail with the same error when its BLR is loaded, because loading needs more stack than compiling. That's an error for that procedure instead of a crash for the server.

## Testing

Statements built to a given depth, sent to a running server, with a check after each one that the server still answers:

| | master | this branch |
|---|---|---|
| macOS arm64: sums of 20,000 and 200,000 terms, a 20,000-term product and `\|\|` chain, 20,000 nested `CASE`, a 20,000-term PSQL body | 6 crash the server | all stop with the stack error |
| macOS arm64: every depth from 1,000 to 20,000 (step 1,000) for `+`, `\|\|`, `CASE`, `COALESCE` and a PSQL procedure that runs | - | no crash; each works up to a depth, then stops with the stack error |
| Linux arm64 (this repository's CI build in Docker) | 200,000-term sum and 20,000-term `\|\|` crash the server | no crash; the right value where the stack is big enough, else the stack error |
| 1,000-term sum and `\|\|` chain (controls) | work | work |

firebird-qa, full suite on macOS arm64: master at the same base and this branch fail the same 82 tests by name, out of 3,232. Unit tests pass. The fork's CI builds Linux, Windows, macOS x64 and Android green ([run](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47382459593)); GitHub had no macOS arm64 runner for that job, so that platform was built and tested locally.

Not covered: Classic and SuperClassic (tested on SuperServer); FreeBSD and other POSIX systems keep today's behaviour, since only macOS and Linux have the stack bounds wired in.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
