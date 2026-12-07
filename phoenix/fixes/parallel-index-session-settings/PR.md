# Pull request - posted 2026-12-07 as [FirebirdSQL/firebird#9413](https://github.com/FirebirdSQL/firebird/pull/9413)

**Title:** Fix #9280 - Parallel index creation with non-default session settings causes wrong SELECT, UPDATE and DELETE results
**From:** `andrevanzuydam/tina4-phoenix:fix/parallel-index-session-settings` (`95fb81da24`) **into** `FirebirdSQL/firebird:master`

---

Fixes #9280.

With `ParallelWorkers` above 1, an expression or partial index built by a session with a non-default time zone or DECFLOAT rounding gets part of its keys wrong, and later SELECT, UPDATE and DELETE miss rows. The extra workers take attachments from `WorkerAttachment`'s pool and evaluate the expression in those attachments' own default session. This change has every worker use the creator's time zone and DECFLOAT settings, and gives the pooled attachment its own values back afterwards.

**A note from me first.** I've used Firebird since before 1.0 - I started the moment the community forked InterBase, and helped with the documentation in the early days. I've decided to put some of my AI tokens towards the issues, working through them from the oldest to the newest, testing each one and suggesting a close where a fix has been found. I don't want to flood you with PRs, but I can commit to two or three a week. Please let me know whether this is a help or a hindrance.

## Fix

- `IndexCreateTask` keeps the creator's `att_current_timezone` and `att_dec_status`, set in its initialiser list.
- `IndexCreateTask::handler()` sets them on the worker's attachment with two `AutoSetRestore`s for the length of each work item, so the pooled attachment gets its own values back on every way out, exceptions included.
- On the creator's own work item the values are already its own, so nothing changes there.

## Testing

[Test on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/parallel-index-session-settings), embedded: a session at `+12:00` and DECFLOAT `DOWN` builds indices on `cast(z as timestamp)` and `cast(d as integer)`, plus a partial index `where cast(d as integer) = 2`, over 30,000 rows on 3 pointer pages.

| | master | this branch |
|---|---|---|
| 1 worker | each index finds 30,000 of 30,000 | 30,000 |
| 4 workers | each index finds 11,424 of 30,000 | 30,000 |
| 8 workers | each index finds 11,424 of 30,000 | 30,000 |
| Default session building the same indices with 4 workers, after the run above | matches | matches |

The test is 9/15 on master at `36fcb9c344` and 15/15 with the change. On Linux arm64 (Ubuntu 24.04, clang) the same SQL gives the same numbers: 11,424 on master with 4 and 8 workers, 30,000 with the change. Windows x64 gives the same: 11,424 on the master snapshot with 4 workers, 30,000 with the change. The same check as a firebird-qa test, `tests/bugs/gh_9280_test.py`, is on [my firebird-qa fork](https://github.com/andrevanzuydam/firebird-qa/tree/fix/gh-9280-test) - it fails on master and passes with the change; I can open it as a PR there too.

firebird-qa, full suite on macOS arm64, master at the same base and this branch run side by side: with `ParallelWorkers = 4`, master fails 81 of 3,232 tests and this branch 79, and no test fails only with the change. With the default `ParallelWorkers = 1`, master fails 80 and this branch 82; the two extra (`core_5995`, `gh_8219`) pass on both builds when run alone - a trace session left open by an earlier test, and a CPU timing ratio taken while two suites shared the machine.

The parallel index code is the same in `v5.0-release` and the patch applies there as is (read in source), so 5.0 should have the same bug. I haven't built or run 5.0; I'm happy to send the backport as its own PR.

Not covered: this makes a parallel build give the same keys as a serial one. An index expression that depends on the session is still evaluated in whichever session touches the row later - user DML and garbage collection in their own settings, sweep workers in their pooled defaults (read in source, `vio.cpp`). That's a wider design question, and I've left it alone here.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.
