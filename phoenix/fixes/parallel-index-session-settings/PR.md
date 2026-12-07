# Pull request draft - not posted

**Title:** Fix #9280 - Parallel index creation with non-default session settings causes wrong SELECT, UPDATE and DELETE results
**From:** `andrevanzuydam/tina4-phoenix:fix/parallel-index-session-settings` (`1c50a2879a`) **into** `FirebirdSQL/firebird:master`

---

Fixes #9280.

The extra workers of a parallel index build take attachments from `WorkerAttachment`'s pool, each with its own default session. They evaluated the index expression or condition in that session's time zone and DECFLOAT rounding, so their share of the keys didn't match the creator's or later lookups. With the change, `IndexCreateTask` records the creator's `att_current_timezone` and `att_dec_status`, each worker runs with them, and the pooled attachment gets its own values back when the work item finishes.

## Testing

[Test on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/parallel-index-session-settings), embedded: a session at `+12:00` and DECFLOAT `DOWN` builds `cast(z as timestamp)`, `cast(d as integer)` and a partial `where cast(d as integer) = 2` over 30,000 rows on 3 pointer pages. On master with 4 workers each index finds 11,424 rows against 30,000 natural; with 1 worker all are found. With the change all three find 30,000 with 4 and 8 workers. A second session on default settings then builds another index with the same workers and still matches the natural scan.

firebird-qa: the expression index and parallel subset (202 tests) matches master - 11 fail on both, none only here. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
