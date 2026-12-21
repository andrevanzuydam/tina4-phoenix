# Draft - NOT posted. Waits for review 3 and the full firebird-qa run (Andre: "only after the qa run")

**Title:** Fix #1323 - Request synchronization error with SUSPEND inside two exceptions handling blocks
**From:** `andrevanzuydam/tina4-phoenix:fix/gh-1323-v3` (`ea36b0f20f`, one commit) **into** `FirebirdSQL/firebird:master` (`ab8ca77377`)

---

If a handler suspends and the same block has a later `WHEN ANY`, its rows are lost. 3.0.14, 4.0.7 and 5.0.4 raise "request synchronization error". Master returns no row and no error.

```sql
execute block returns (t varchar(20)) as begin
  exception e1;
  when exception e1 do begin t = 'handled'; suspend; end
  when any do t = 'any';
end
-- expected: 1 row. 5.0.4: request synchronization error. master: 0 rows, no error
```

EXIT, LEAVE and CONTINUE are lost the same way, on all four versions, and RETURN gives a wrong function result:

```sql
create function f returns int as begin
  begin
    exception e1;
    when exception e1 do return 1;
    when any do begin end
  end
  return 2;
end
-- expected: 1. 5.0.4: request synchronization error. master: 2
```

**Cause.** The loop in `BlockNode::execute()` goes on to the next matching handler even if the previous one isn't finished. That overwrites the pending operation and the resume point, so the SUSPEND or the jump is gone. For a lost LEAVE the flag stays set as well, and the next error in the routine skips its handlers.

**Fix.** Go on only if the handler ran to its end: `EXE_looper()` then returns that handler's own node, and no jump is in progress. This also covers two cases that set no flag: a nested block in the handler that handled its own error, and a handler that raises an error for an outer block.

**What changes for existing code**
- #3643 stays as it is: `WHEN ANY` still runs after a handler that ran to its end.
- It no longer runs after a handler that left with EXIT, LEAVE or CONTINUE. Code that logs in `WHEN ANY` and jumps in the specific handler loses that log.
- It no longer runs if a nested block in the handler handled an error of its own. Before, it ran in place of the rest of the handler.

## Testing

26 cases with the expected result written before the first run ([script](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/fixes/suspend-in-handler/jumps.sql)). Master fails 17 of them, and with this change 25 pass. The last one is the nested block above: the handler now runs to its end, `WHEN ANY` doesn't run after it.

A debug build gives the same results. Two related cases abort a debug build with a single handler too, where this change has no effect:
- An autonomous transaction fails inside a procedure that then suspends: the savepoint assert in `execute_looper()`.
- A block inside a handler suspends, and then fails and handles its own error: the savepoint assert in `BlockNode::execute()`.

firebird-qa: `core_3410_test.py`, QA_RESULT.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
