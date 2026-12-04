# Why a deep expression crashes the server on Linux and macOS

Issues: #739 (closes; CORE-6223 was its duplicate), follows #8255
Build tested: snapshot `d361290` (6.0.0.2535), SuperServer, macOS arm64
Status: **fix green** - `236902e3ee` on `fix/deep-expression-crash` (base upstream master `5d98ffcee2`): 9/9 tests, sweep to 20,000 with no crash ([red](deep-expression-crash/red-2026-12-04.md), [green](deep-expression-crash/green-2026-12-04.md)). firebird-qa and fork CI running. Fix first, the PR is the proposal.
Triage: `triage/739`

## The issue

`select 1+1+...+1 from rdb$database` with 20,000 terms kills the whole SuperServer process: every attachment drops, not just the one that sent it. macOS's crash report shows a stack guard hit (`EXC_BAD_ACCESS`, `SIGBUS`) in a chain of `ArithmeticNode::pass2` -> `ExprNode::pass2`. The statement is parsed and passes DSQL fine; compiling the request recurses once per `+` and runs off the end of the worker thread's stack, 4 MB on POSIX (`ThreadStart.cpp`).

#8255 (2024) wraps preparing a user statement in a Windows SEH frame (`safePrepareRequest` in `dsql.cpp`), which turns the overflow into an error there. On POSIX nothing catches it. The message for it already exists - `isc_err_stack_limit`, "stack size insufficient to execute current request" - and nothing raises it.

## Why it's worth fixing

- One statement from any user takes the server down for everybody. A tool that builds SQL, an ORM's long `IN`-like chain, or plain malice is enough.
- The same recursion runs in parsing BLR, generating BLR, both compile passes and evaluation, so it isn't only `+`: any deep enough expression tree reaches it.

## Possible solutions

1. **A stack guard at the recursion points.** Record the worker thread's stack bounds once (`pthread_get_stackaddr_np`/`pthread_get_stacksize_np` on macOS, `pthread_getattr_np`/`pthread_attr_getstack` on Linux), and at the entry of the recursive helpers - `doDsqlPass`, `doPass1`, `doPass2`, BLR parsing of a value, BLR generation of an expression, expression evaluation - compare the current stack position against the bound minus a margin; past it, raise `isc_err_stack_limit`. A pointer comparison per call, and it covers any shape of tree. **This is the one we'd propose.**
2. **A fixed depth limit in the parser** - say 10,000 nested operators. Simple, but arbitrary: the stack a level costs differs by node type and build, so a fixed number is either too low for some statements or still crashes for others.
3. **Bigger thread stacks.** Moves the crash further out; doesn't remove it.

## How we plan to fix it

1. Tests first, red on master: 20,000 and 200,000 `+` terms, 20,000 nested parentheses, a deep `CASE` chain, and a deep chain inside a PSQL procedure body - each must fail with "stack size insufficient", and the server must still answer afterwards. Controls: 1,000 terms still work and return the right sum.
2. Make the change on `fix/deep-expression-crash` from `master`, using the existing `isc_err_stack_limit`, in one place the helpers call.
3. Build, tests green, unit tests, firebird-qa compared with master by name, fork CI (local arm64 stands in if GitHub has no runner).
4. One PR closing #739. Andre reads it before it's posted.

## Not known yet

- **The margin.** How much stack the error path itself needs - raising, unwinding, logging. Measured by trying.
- **Which recursion points are enough.** The crash report shows `pass2`; the others are read in source as recursive and need their own test to prove they're reached.
- **Classic and SuperClassic** - the same threads, theory: same fix. Tested only on SuperServer here.
