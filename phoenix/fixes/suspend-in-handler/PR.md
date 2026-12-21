# Draft - NOT posted

**Title:** Fix #1323 - Request synchronization error with SUSPEND inside two exceptions handling blocks
**From:** `andrevanzuydam/tina4-phoenix:fix/gh-1323-pr` (`e365d9ed10`) **into** `FirebirdSQL/firebird:master` (`ab8ca77377`)

---

If a handler suspends and the same block also has a later `WHEN ANY`, the rows of the handler are lost. 3.0.14, 4.0.7 and 5.0.4 raise "request synchronization error". Master returns no row and no error.

```sql
execute block returns (t varchar(20)) as begin
  exception e1;
  when exception e1 do begin t = 'handled'; suspend; end
  when any do t = 'any';
end
-- expected: 1 row. 5.0.4: request synchronization error. master: 0 rows, no error
```

After a SUSPEND the first handler isn't finished, it waits for the next fetch. The loop in `BlockNode::execute()` then goes on to the next matching handler. That one doesn't run, but it replaces the pending operation and the resume point, so the row is lost. The fix leaves the loop when the request is suspended.

The handlers after a suspended one don't run, also not after it resumes. They didn't run before this change either. #3643 stays as it is: `WHEN ANY` still runs after a handler that doesn't suspend.

## Testing

7 procedures: one and two SUSPENDs in a handler, a handler inside a FOR loop, nested blocks, an autonomous transaction, a handler that raises another exception, and a call from another procedure. On master 6 of the 7 lose rows. With the change all rows are returned, and the block without a SUSPEND in its first handler still runs both handlers.

12 more procedures cover an outer handler that suspends, EXIT and a rethrow after SUSPEND, the error context after the fetch, and what is undone when the resumed handler fails.

A debug build gives the same results, apart from two cases that abort with a single handler too, where this change has no effect:
- An autonomous transaction fails inside a procedure that then suspends: the savepoint assert in `execute_looper()`.
- A block inside a handler suspends, and then fails and handles its own error: the savepoint assert in `BlockNode::execute()`.

firebird-qa: `core_3410_test.py`, QA_RESULT.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
