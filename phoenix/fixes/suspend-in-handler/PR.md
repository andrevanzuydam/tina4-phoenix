# Posted 2026-12-21 as FirebirdSQL/firebird#9482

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

And one case crashes the server, on 3.0.14, 4.0.7, 5.0.4 and master: a handler with an autonomous transaction, in which a nested block handles its own error ([script](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/fixes/suspend-in-handler/crash-autonomous.sql)).

```sql
when exception e1 do
  in autonomous transaction do begin
    begin exception e2; when any do insert into log values ('n'); end
    insert into log values ('r');
  end
when any do insert into log values ('any');
```

**Cause.** The loop in `BlockNode::execute()` goes on to the next matching handler even if the previous one isn't finished. That overwrites the pending operation and the resume point, so the SUSPEND or the jump is gone. For a lost LEAVE the flag stays set as well, and the next error in the routine can skip its handlers.

**Fix.** Go on only if the handler ran to its end: `EXE_looper()` then returns that handler's own node, and no jump is in progress. This also covers a nested block in the handler that handled its own error, and a handler that raises an error for an outer block.

**What changes for existing code**
- #3643 stays as it is: `WHEN ANY` still runs after a handler that ran to its end.
- `WHEN ANY` no longer runs after a handler that left with SUSPEND, EXIT, LEAVE, CONTINUE or RETURN. Code that logs in `WHEN ANY` and jumps in the specific handler loses that log. After a SUSPEND, a `WHEN ANY` with a single INSERT, UPDATE or DELETE did run on master.
- If a handler raises an error for an outer block, `WHEN ANY` of the inner block and the code after that block no longer run.
- If a nested block in the handler handled an error of its own, the rest of the handler now runs and `WHEN ANY` doesn't. Before, it was the other way round. If the nested block is the last statement of the handler, there is no rest, and only `WHEN ANY` is lost.
- Errors raised in the part of a handler that was skipped now reach the caller.

## Testing

26 cases, each with its expected result ([script](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/fixes/suspend-in-handler/jumps.sql)). Master fails 17 of them, and with this change 25 pass. The last one is the nested block above: the handler now runs to its end, `WHEN ANY` doesn't run after it.

A debug build gives the same results. Two related cases abort a debug build with a single handler too, where this change has no effect ([log](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/fixes/suspend-in-handler/debug-aborts.txt)):
- An autonomous transaction fails inside a procedure that then suspends: the savepoint assert in `execute_looper()`.
- A block inside a handler suspends, and then fails and handles its own error: the savepoint assert in `BlockNode::execute()`.

firebird-qa: `core_3410_test.py` is new, in FirebirdSQL/firebird-qa#72, and passes with this change.

Full suite, macOS arm64, both builds with #9479 in them: 90 tests fail without this change and 90 with it. gh_8219 failed only without it and core_3323 only with it. Run again 20 times, both pass every time with the change, and core_3323 failed once on plain master. core_2668 was kept out of both runs, because it hung in a server shutdown. Run alone, it passes on both.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
