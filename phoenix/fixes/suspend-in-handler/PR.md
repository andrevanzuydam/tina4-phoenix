# Draft - NOT posted

**Title:** Fix #1323 - Request synchronization error with SUSPEND inside two exceptions handling blocks
**From:** `andrevanzuydam/tina4-phoenix:fix/gh-1323` (`c203d44458`) **into** `FirebirdSQL/firebird:master` (`ab8ca77377`)

---

If a handler suspends and another handler of the same block matches the error too, the rows of the first one are lost. Versions 3.0 to 5.0 raise "request synchronization error". Master returns no row and no error.

```sql
execute block returns (t varchar(20)) as begin
  exception e1;
  when exception e1 do begin t = 'handled'; suspend; end
  when any do t = 'any';
end
-- expected: 1 row. 5.0.4: request synchronization error. master: 0 rows, no error
```

`BlockNode::execute()` runs every handler that matches. After a SUSPEND the first handler isn't finished, it waits for the next fetch, and the loop starts the next handler over it. The fix leaves the loop when the handler has suspended.

This doesn't change #3643: handlers that don't suspend all run when they match, as before.

## Testing

7 procedures: one and two SUSPENDs in a handler, a handler inside a FOR loop, nested blocks, an autonomous transaction, a handler that raises another exception, and a call from another procedure. On master 6 of the 7 lose rows. With the change all rows are returned, and the block without a SUSPEND in its first handler still runs both handlers.

A debug build gives the same results, apart from one case that also fails without this change: a failed autonomous transaction inside a procedure that then suspends hits the savepoint assert in `execute_looper()`.

firebird-qa: `core_3410_test.py`, QA_RESULT.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
