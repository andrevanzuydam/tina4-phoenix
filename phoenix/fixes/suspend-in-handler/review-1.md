# Review 1 - fix/gh-1323 (`c203d44458` on `ab8ca77377`)

**Verdict: merge after fixes.** The five lines of code are right and I found no case they make worse. What needs changing is the wording: the PR text and the code comment describe a mechanism that isn't the one in the source.

Read in the worktree `phoenix-slots/m-1323`; line numbers are with the fix applied. Measured on macOS, release builds, embedded: `h1323-f` (with the fix) and `a6-f` (without), both reporting 6.0.0.2610. No debug build, no 3.0-5.0 and no firebird-qa run by me.

## Findings

### Blocker

None in the code.

### Fix before posting

**F1. The PR says the second handler is started over the first. It never executes a statement.** (read in source, measured)
- Failing statement: "the loop starts the next handler over it".
- The second `EXE_looper()` is entered with `req_stall` still set, so its loop `while (node && !(request->req_flags & req_stall))` (`exe.cpp:1798`) doesn't run once. It hands the second handler's action straight back.
- The damage is done around that call: `req_operation` goes from `req_send` to `req_evaluate` (`StmtNodes.cpp:667`) and the resume node becomes the second handler's action (`:687`). `EXE_receive()` no longer sees `req_send`, so it continues with `req_sync` (`exe.cpp:755`) and the row is passed over.
- Measured: `second_body` in case 1 never logs `second: any` without the fix, neither with SELECT nor with EXECUTE PROCEDURE.
- Proposed text: "After a SUSPEND the first handler isn't finished, it waits for the next fetch. The loop then goes on to the next matching handler, which doesn't run but replaces the pending operation and the resume point, so the row is lost."
- The code comment has the same slip ("Another handler run now would overwrite its state"). Proposed: "The request is suspended and will continue on the next fetch. Trying another handler now would replace its pending operation and resume point."

**F2. The PR doesn't say that the skipped handler is skipped for good.** (measured)
- Failing statement: "This doesn't change #3643: handlers that don't suspend all run when they match, as before." True, but a maintainer will ask what happens to the second handler once the first one resumes, and the text leaves it to be guessed.
- Proposed text: "The handlers after a suspended one don't run, also not after it resumes. They didn't run before this change either."

**F3. "Every handler that matches" is too wide.** (read in source, measured)
- Failing statements: "another handler of the same block matches the error too" and "`BlockNode::execute()` runs every handler that matches".
- `testAndFixupError()` clears the status vector after a match (`StmtNodes.cpp:829`), so a later handler for a named exception or for the original SQLCODE no longer matches. In practice the later handler is `WHEN ANY`.
- Measured: `three` in case 1 has three handlers for E1. The first and `WHEN ANY` run, `WHEN SQLCODE -836` between them doesn't.
- Proposed text: "...and the block also has a later WHEN ANY". The brief and the qa test's note about #3643 use the same wide wording.

### Existing bugs, not caused by this change

**F4. EXIT, LEAVE and CONTINUE in a handler are lost when a later `WHEN ANY` exists.** (measured, same on both builds) A separate issue, and more serious than #1323 because no SUSPEND is needed.
- Failing statement: `when exception e1 do exit; when any do ...` runs the second handler and then the code after the block.
- The first handler comes back with `req_unwind` and `req_leave` or `req_continue_loop` set (`StmtNodes.cpp:1374-1383`). The loop doesn't look at them, sets `req_evaluate` for the second handler and the jump is gone.
- The flag stays set. The next error in the same request looks like a leave at `:595`, so its handlers are skipped: a LEAVE or CONTINUE in a loop ends in an unhandled E1 on the next turn, and after a lost EXIT the next block's `WHEN ANY` doesn't catch E2 (case 3, `p_later`).
- A break on `req_leave | req_continue_loop` at the same place looks like the answer (theory, not built). I found no existing upstream issue with two quick searches, a proper search is still needed.

**F5. After a SUSPEND in a handler, later work isn't undone if the handler then fails to an outer block.** (measured) Already so with one handler; the fix makes blocks with a second handler behave the same.
- Failing statement: `suspend; insert into t values (9); exception e2;` in a handler, E2 caught by the outer block. The row stays. It is undone when the same lines sit in the block's body, or when the handler doesn't suspend (case 2).
- Cause: the block releases its savepoints as soon as the handler returns (`:719-737`), also when it is only suspended. When the error comes later, the outer block has nothing of its own left to roll back to.
- Not a reason to hold this PR, but mention it if asked about savepoints. Keeping the savepoints while `req_stall` is set may be the fix (theory, not tried).

**F6. A debug build will probably abort when a nested block is suspended inside a handler and fails after the fetch.** (theory)
- Failing statement: `nested_block` in case 2, with one handler or two.
- The outer block has released the nested block's savepoint, and `:653` asserts that it is still there. The release build gives the right rows.
- Run case 2 on the debug build before posting. If it aborts, "apart from one case" in the PR is true for the 7 procedures only, and the text should say so.

### Small

**F7. Versions don't line up.** The PR and the triage log say 5.0.4, the brief says 5.0.5. State which was run. The issue template also asks for full build strings. `QA_RESULT` is still a placeholder and `h1323-gate.log` was empty when I looked, so "ran the tests" isn't covered yet.

**F8. The qa test misses three paths** the change also decides: an outer handler that suspends, EXIT after SUSPEND, and the error context after the fetch. All pass (case 1). I'd add the first two.

## The questions

**1. Who sets and clears `req_stall`?** (read in source)
- Set by: RECEIVE (`StmtNodes.cpp:10306`), blr_select (`:11286`), blr_stall (`:11419`), SUSPEND (`:11513` and, on return, `:11556`), and `EXE_unwind()` (`exe.cpp:1315`).
- Cleared by: `execute_looper()` (`exe.cpp:1353`), `jrd.cpp:4136` and `:4931`, `AggNodes.cpp:1402`.
- **Not stale:** the looper only executes a node while the flag is clear (`exe.cpp:1798`), so it is clear when `BlockNode::execute()` starts. The break keeps it clear for each new turn of the loop.
- **Cursors, EXECUTE PROCEDURE, sub-procedures, functions, triggers:** these don't stall this request. A called routine has its own request and its own flags.
- **Autonomous transaction:** SUSPEND inside one is refused at prepare (`:11466`). A handler outside it can suspend, and `transaction` is read again after the handler (`:693`).
- **RECEIVE, blr_select, blr_stall:** the SQL compiler puts blr_stall only at the start of an EXECUTE BLOCK that returns rows (`:6535`) and in the cursor loop of a top-level SELECT (`:11206`), not in a handler. Hand-written or gpre request language could stall in a handler; leaving the loop is right there too, for the same reason.
- **`EXE_unwind()`** also sets `req_abort`, and the nested looper then raises, so the break isn't reached.
- **One other way in:** the first handler raises, and an outer block's handler suspends inside the nested looper. The flag is then set by a different handler from the one in this loop. The break is still right (case 1, `outer_suspends`; without the fix it loses both rows).

**2. Savepoints.** The release after the break is the same code a single suspended handler goes through today.
- **Error after resume:** see F5. Results with one and two handlers are the same.
- **Error that nobody handles:** the work since the last fetch is undone by `EXE_receive()`; rows from earlier fetches stay, one handler or two (measured).
- **Caller closes early:** `ProcedureScan::close()` calls `EXE_unwind()`. The rest of the handler doesn't run and the work before the SUSPEND stays, one handler or two (measured, `select first 1`).
- **Caller's own work** between fetches wasn't touched when the resumed handler failed (measured).

**3. Resume.** (read in source, measured)
- The looper restarts at the SUSPEND node with `req_proceed`, moves the values out and stalls again on return. The next fetch continues with the statement after it.
- At the end of the handler, `ErrorHandlerNode::execute()` finds `req_error_handler` clear and goes to the block itself (`:4230-4250`), not to the next handler. The block returns to its parent, so the second handler is never run.
- **Behaviour change:** no side effect of a second handler is lost, because there wasn't one. What changes is that the rows arrive and the rest of the first handler now runs. With EXECUTE PROCEDURE, the code after the block no longer runs, because the call stops at the first SUSPEND, as it already did with one handler (case 1, last lines). 3.0 to 5.0 raised an error, so nothing there can depend on it.

**4. EXIT, LEAVE, CONTINUE.** Yes, see F4.

**5. The PR text, sentence by sentence.**
- "If a handler suspends and another handler... the rows of the first one are lost" - right for a later `WHEN ANY`, see F3. The rest of the first handler is lost too.
- "Versions 3.0 to 5.0 raise..." - matches the triage log, not run by me.
- The example - measured: 1 row with the fix, 0 rows and no error without.
- "runs every handler that matches" - too wide, F3.
- "starts the next handler over it" - wrong, F1.
- "The fix leaves the loop when the handler has suspended" - right.
- "This doesn't change #3643..." - right, incomplete, F2.
- "On master 6 of the 7 lose rows" - measured. Five return fewer rows; the seventh procedure gets none from the first.
- "the block without a SUSPEND in its first handler still runs both" - measured.
- "A debug build gives the same results, apart from one case" - agrees with the logs in this folder, not run by me. See F6.

## Scripts and measured results

Run each in an empty directory: `isql -q -user SYSDBA -i caseN.sql`. The larger runs behind these are in `/private/tmp/claude-501/s/708443145185/scratchpad/rev1323/`.

### Case 1 - handlers that suspend, other paths

```sql
create database 'case1.fdb';
create exception e1 'E1'; create exception e2 'E2'; create sequence s; create table log (n int, w varchar(40)); commit;
set term ^;
create procedure note (w varchar(40)) as begin insert into log values (next value for s, :w); end^
-- the first handler raises, the OUTER handler suspends inside the inner block's loop
create procedure outer_suspends returns (r varchar(40)) as begin
  begin
    exception e1;
    when exception e1 do exception e2;
    when any do begin r = 'inner any'; suspend; end
  end
  when exception e2 do begin r = 'outer row 1'; suspend; r = 'outer row 2'; suspend; end
end^
-- the error context must survive the fetch
create procedure ctx returns (r varchar(40)) as declare i int; begin
  i = 1/0;
  when gdscode arith_except do begin
    r = 'before ' || gdscode || ' ' || sqlstate; suspend;
    r = 'after ' || gdscode || ' ' || sqlstate; suspend;
  end
  when any do begin r = 'any'; suspend; end
end^
-- rethrow after the fetch
create procedure rethrow returns (r varchar(40)) as begin
  begin
    exception e1;
    when exception e1 do begin r = 'inner row'; suspend; exception; end
    when any do begin r = 'inner any'; suspend; end
  end
  when exception e1 do begin r = 'outer got e1'; suspend; end
end^
-- SUSPEND, then EXIT
create procedure exits returns (r varchar(40)) as begin
  begin
    exception e1;
    when exception e1 do begin r = 'row, then exit'; suspend; exit; end
    when any do begin r = 'any'; suspend; end
  end
  r = 'after exit'; suspend;
end^
-- three handlers, only WHEN ANY can run after an earlier match
create procedure three returns (r varchar(40)) as begin
  exception e1;
  when exception e1 do execute procedure note('three: first');
  when sqlcode -836 do begin r = 'three: second'; suspend; end
  when any do begin r = 'three: any'; suspend; end
end^
-- does the second handler's body ever run?
create procedure second_body returns (r varchar(40)) as begin
  begin
    exception e1;
    when exception e1 do begin r = 'second: row'; suspend; execute procedure note('second: after suspend'); end
    when any do execute procedure note('second: any');
  end
  execute procedure note('second: after block');
end^
-- a FOR loop with SUSPEND inside the handler
create procedure loops returns (r varchar(40)) as declare i int = 0; declare k int; begin
  while (i < 2) do begin
    i = i + 1;
    begin
      exception e1;
      when exception e1 do
        for select 1 from rdb$database union all select 2 from rdb$database into k do begin r = 'loops ' || i || '/' || k; suspend; end
      when any do begin r = 'any'; suspend; end
    end
  end
end^
set term ;^
commit; set heading off;
select r from outer_suspends;
select r from ctx;
select r from rethrow;
select r from exits;
select r from three;
select r from second_body;
select r from loops;
select first 1 r from loops;
select 'log: ' || w from log order by n;
delete from log;
execute procedure second_body;
select 'log: ' || w from log order by n;
```

Expected: the output with the fix.

With the fix (measured):

```
outer row 1
outer row 2
before 335544321 22012
after 335544321 22012
inner row
outer got e1
row, then exit
three: any
second: row
loops 1/1
loops 1/2
loops 2/1
loops 2/2
loops 1/1
log: three: first
log: second: after suspend
log: second: after block
second: row
```

Without the fix (measured):

```
after exit
three: any
log: three: first
log: second: after block
second: row
log: second: after block
```

### Case 2 - undo after a resumed handler

```sql
create database 'case2.fdb';
create exception e1 'E1'; create exception e2 'E2'; create table t (id int); commit;
set term ^;
create procedure one_handler returns (r varchar(30)) as begin
  begin
    exception e1;
    when exception e1 do begin r = 'one: row'; suspend; insert into t values (9); exception e2; end
  end
  when exception e2 do begin r = 'one: outer'; suspend; end
end^
create procedure two_handlers returns (r varchar(30)) as begin
  begin
    exception e1;
    when exception e1 do begin r = 'two: row'; suspend; insert into t values (9); exception e2; end
    when any do begin r = 'two: any'; suspend; end
  end
  when exception e2 do begin r = 'two: outer'; suspend; end
end^
create procedure in_body returns (r varchar(30)) as begin
  begin
    r = 'body: row'; suspend; insert into t values (9); exception e2;
  end
  when exception e2 do begin r = 'body: outer'; suspend; end
end^
create procedure no_suspend returns (r varchar(30)) as begin
  begin
    exception e1;
    when exception e1 do begin insert into t values (9); exception e2; end
  end
  when exception e2 do begin r = 'none: outer'; suspend; end
end^
-- for a DEBUG build: a nested block is suspended inside the handler and fails after the fetch
create procedure nested_block returns (r varchar(30)) as begin
  exception e1;
  when exception e1 do begin
    begin
      r = 'nested: row'; suspend; insert into t values (9); exception e2;
      when exception e2 do begin r = 'nested: handled'; suspend; end
    end
  end
  when any do begin r = 'nested: any'; suspend; end
end^
set term ;^
commit; set heading off;
select r from one_handler;  select 'rows left: ' || count(*) from t; rollback;
select r from two_handlers; select 'rows left: ' || count(*) from t; rollback;
select r from in_body;      select 'rows left: ' || count(*) from t; rollback;
select r from no_suspend;   select 'rows left: ' || count(*) from t; rollback;
select r from nested_block; select 'rows left: ' || count(*) from t; rollback;
```

Expected: `rows left: 0` for the first four, 1 for `nested_block` (a block that handles its own error keeps its earlier work). The 1 for `one_handler` and `two_handlers` is F5.

With the fix (measured):

```
one: row
one: outer
rows left: 1
two: row
two: outer
rows left: 1
body: row
body: outer
rows left: 0
none: outer
rows left: 0
nested: row
nested: handled
rows left: 1
```

Without the fix (measured):

```
one: row
one: outer
rows left: 1
rows left: 0
body: row
body: outer
rows left: 0
none: outer
rows left: 0
rows left: 0
```

### Case 3 - EXIT, LEAVE, CONTINUE with a second handler

```sql
create database 'case3.fdb';
create exception e1 'E1'; create exception e2 'E2'; create sequence s; create table log (n int, w varchar(40)); commit;
set term ^;
create procedure note (w varchar(40)) as begin insert into log values (next value for s, :w); end^
create procedure p_exit as begin
  begin
    exception e1;
    when exception e1 do exit;
    when any do execute procedure note('exit: any');
  end
  execute procedure note('exit: AFTER EXIT');
end^
create procedure p_leave as declare i int = 0; begin
  while (i < 2) do begin
    i = i + 1;
    begin
      exception e1;
      when exception e1 do leave;
      when any do execute procedure note('leave: any');
    end
    execute procedure note('leave: AFTER LEAVE');
  end
  execute procedure note('leave: end');
end^
create procedure p_continue as declare i int = 0; begin
  while (i < 2) do begin
    i = i + 1;
    begin
      exception e1;
      when exception e1 do continue;
      when any do execute procedure note('continue: any');
    end
    execute procedure note('continue: AFTER CONTINUE');
  end
  execute procedure note('continue: end');
end^
-- EXIT was lost, its flag was not: the next block's handler is skipped
create procedure p_later as begin
  begin
    exception e1;
    when exception e1 do exit;
    when any do begin end
  end
  begin
    exception e2;
    when any do execute procedure note('later: handled');
  end
end^
set term ;^
commit; set heading off;
execute procedure p_exit;
execute procedure p_leave;
execute procedure p_continue;
execute procedure p_later;
select 'log: ' || w from log order by n;
```

Expected if the jumps were kept: no errors, and the log `leave: end`, `continue: end`. Both builds get it wrong (F4).

With the fix (measured):

```
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-E1
-At procedure "PUBLIC"."P_LEAVE" line: 5, col: 7
After line 51 in file ../case3.sql
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-E1
-At procedure "PUBLIC"."P_CONTINUE" line: 5, col: 7
After line 52 in file ../case3.sql
Statement failed, SQLSTATE = HY000
exception 2
-"PUBLIC"."E2"
-E2
-At procedure "PUBLIC"."P_LATER" line: 9, col: 5
After line 53 in file ../case3.sql
log: exit: any
log: exit: AFTER EXIT
```

Without the fix (measured): the same.
