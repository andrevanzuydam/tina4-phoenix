# Review 2 - fix/gh-1323-pr, both commits (`65bd479fde` on `ab8ca77377`)

**Verdict: merge after fixes.** The break is right wherever it fires on a real SUSPEND, RETURN, EXIT, LEAVE or CONTINUE, and I found no result that got worse in a way I'd block on. It is incomplete, though: if the handler contains a nested block that handled an exception of its own, the row or the jump is still lost, on all three engines. The draft PR text also has two sentences that aren't true.

Line numbers are for `src/dsql/StmtNodes.cpp` in the worktree with both commits, unless another file is named. Measured on macOS, release builds, embedded isql: **base** = `a6-f` (neither commit), **one** = `h1323-only` (first commit), **fix** = `h1323-f` (both). Not done: debug build, firebird-qa, any 5.0 run. The earlier review was read after the cases A to D had run.

## Findings

### High - F1. A nested block that handled an exception inside the handler still loses the SUSPEND, EXIT or RETURN (measured, base, one and fix)

```sql
when exception e1 do begin
  begin exception e2; when any do x = x || '|n'; end
  x = x || '|r'; suspend;          -- never reached
end
when any do x = x || '|any';
```

- **Result:** `|h|n|any|after`. Without the `when any` it is `|h|n|r`, then `|h|n|r|after`. This is the issue's own scenario with one nested block added (cases A1, A2, A3, A10, D5, D7).
- **What is lost:** everything after the nested block. A plain INSERT is skipped (A10), an `exception e3` is never raised (D5), and `return 1` gives 9 (D7). No error is reported.
- **Cause (read in source):** `ErrorHandlerNode::execute()` leaves the looper whenever `req_error_handler` is set (:4233-4239). It doesn't check whose handler it is. The flag is restored to "set" after the nested handler (:688-689), so the nested handler's node ends the outer handler's looper too. No stall or leave flag is set at that point, so the new condition (:713) is false, and the next handler replaces `temp`, which was the way back to the rest of the first handler.
- **Not a regression**, but the flags can't see this case. See "A different condition" below.

### High - F2. A handler that raises, with an outer block that handles it, sends control back into the inner block (measured, base, one and fix)

```sql
begin
  begin exception e1;
    when exception e1 do exception e2;
    when any do insert into lg(w) values('d6any');
  end
  insert into lg(w) values('d6inside');
  when exception e2 do insert into lg(w) values('d6o');
end
```

- **Result:** `d6o`, `d6any`, `d6inside`. Only `d6o` is right. The block was left with e2, yet its `WHEN ANY` and the statement after it still run (cases B1, D6). The version without `when any` is right (B1_1).
- **Cause:** the same as F1 (read in source). The outer handler has run inside the inner block's looper and comes back with no flag set.
- **The change helps in part:** if the outer handler ends with SUSPEND, EXIT or CONTINUE it now works (B2, B3, B4). If it ends normally, it doesn't.

### Medium - F3. The draft PR text is wrong about the second handler (measured)

- **"That one doesn't run"** and **"They didn't run before this change either"** are both false on master. After a SUSPEND, a later `when any do insert ...`, `update ...` or `delete ...` does run (C11, `e_ins`, `f_upd`, `f_del`).
- A `begin ... end` body, a call, `exception` or an autonomous transaction doesn't run (E, F). The earlier review only tried a call, and its F1, F2 and answer 3 carry the same mistake.
- **Why (read in source, not followed to the end for each statement):** the second action becomes the resume node, and `EXE_receive()` restarts it with `req_sync` (`exe.cpp:755`). `BlockNode` ignores `req_sync`, `CompoundStmtNode` and `ForNode` do their work on it.
- **Effect:** on master the change takes away a write that did happen. The new result is the right one, but the text has to say it.
- **The text also describes the first commit only.** It names `e365d9ed10`, says "when the request is suspended" and doesn't mention EXIT, LEAVE or CONTINUE.

### Medium - F4. EXIT, LEAVE and CONTINUE change the result of code that works today (measured)

- **Failing statement for old users:** `when exception e1 do exit; when any do insert into lg ...`. Base logs a row, fix doesn't (C10).
- **Who could rely on it:** someone who logs in `WHEN ANY` and jumps in the specific handler. For a single jump at the end of a routine the old result looks sensible: the log is written and nothing follows.
- **Why I'd still take it:** the jump was lost, so code after an EXIT ran (C4, C5, C6), and the stale flag then broke the next error handling. Base raises an unhandled e2 in C9, an unhandled e1 on the second turn of the loop in B4, C7 and C8, and in an aggregate function in C3.
- **It needs a line in the release notes,** and a maintainer should agree to it separately from the SUSPEND part. On 5.0 it matters more, see F7.

### Low - F5. The break also fires for a jump that stays inside the handler (measured)

- **Failing statement:** `when exception e1 do while (1=1) do begin exception e2; when exception e2 do leave; end` followed by `when any do insert ...`.
- **Result:** base logs `d2any`, fix logs nothing (D2). A plain `leave` in the same loop logs on every engine (D3), and so does a handler with no jump (C15).
- **Cause (read in source):** the nested handler ends the looper early, as in F1, while the LEAVE is still on its way to its label. The label is inside the first handler, so the handler hasn't left the block.
- **It is still a gain:** base loses the rest of the handler and cuts a retry loop after one turn (`|t1|any|after`), fix gives `|t1|t2|t3|r|after` (A6, D1, D4). What's left is that `WHEN ANY` runs or not depending on where the LEAVE sits.
- **The comment is wrong for this case:** "it has left the block with EXIT, LEAVE or CONTINUE".

### Low - F6. Comment wording

- One part of the comment isn't accurate (F5), and it can be shorter. Proposed:

```cpp
// Stop if the handler is suspended or a jump is in progress.
// The next handler would overwrite the pending operation and resume point.
```

### Low - F7. Backport to 5.0 (read in source, not run by me)

- `git apply --check` passes at offset -55, with no conflict. `StmtNodes.cpp` and `exe.cpp` in that worktree are the same as `upstream/v5.0-release`.
- `BlockNode::execute()`, `ErrorHandlerNode`, `ContinueLeaveNode` and `InAutonomousTransactionNode` match master, apart from an explicit `return` in `BlockNode`. The three flags exist with other values (`req.h:540-547`). They are used by name, so that's fine.
- `SuspendNode` is different: it assigns first and stalls on `req_return`, with `req_send` set. The stall still happens in the handler's looper, so the break sees it.
- 5.0 demands `req_send` after the looper (`exe.cpp:633`), which is why it raises an error where master loses the row. For SUSPEND nothing on 5.0 can depend on the old result. **For EXIT, LEAVE and CONTINUE it can**, and that is a silent change in a point release. I'd offer the first commit for 5.0 and ask about the second.
- F1 and F2 should be the same in 5.0, as the code involved is the same (theory).

## The questions

### 1. The flags

| Flag | Set by | Cleared by |
|---|---|---|
| `req_stall` | SUSPEND and RETURN (:11514, :11557), blr_stall (:11420), RECEIVE (:10307), blr_select (:11287), `EXE_unwind()` (`exe.cpp:1315`) | `execute_looper()` (`exe.cpp:1353`), `jrd.cpp:4136` and `:4931`, `AggNodes.cpp:1402` |
| `req_leave` | EXIT, LEAVE, and the end of RETURN (:1381) | its label (:7771), a failed commit of an autonomous transaction (:6155), `trigger_failure()` (`exe.cpp:2097`) |
| `req_continue_loop` | CONTINUE (:1381) | the loop it names (:5842, :7285, :7638, :8077), a failed autonomous commit (:6155) |

All three are reset by `EXE_start()` (`exe.cpp:1020`).

- **Stale on entry: no** (read in source). The looper runs a node only while `req_stall` is clear (`exe.cpp:1798`). `BlockNode` returns before the loop if one of the other two is set (:595).
- **Stale after a normal finish: no** (read in source, measured). A jump that starts and ends in the handler is cleared by its own label or loop: WHILE, FOR SELECT and FOR EXECUTE STATEMENT in A7, A8 and A9.
- **Fires when it shouldn't:** F5.
- **Fails to fire when it should:** F1 and F2.
- **Can an error leave a jump flag set?** If closing a cursor on the way out of a LEAVE raises, only the autonomous transaction node clears the flags. The next block would then take the :595 path and skip its handlers. Already so without this change (theory).

### 2. The state after the break (read in source)

| Handler ends with | `req_operation` | flags | `temp` | `req_label` |
|---|---|---|---|---|
| normal end | `req_return` | none | its own handler node | unchanged |
| SUSPEND, RETURN | `req_send` | `req_stall` | the SUSPEND node | unchanged |
| EXIT | `req_unwind` | `req_leave` | its own handler node | 0 |
| LEAVE, CONTINUE | `req_unwind` | `req_leave` or `req_continue_loop` | its own handler node | the loop's |

- **Same as a block with one handler.** With one handler the loop ends by itself at this point, and the break goes to the same line. Nothing lies between the break and the end of the loop. `req_error_handler`, `req_caller`, `catchDisabled` and `transaction` are already restored above it (:688-705).
- **Savepoints:** the release loop (:721-738) runs in both. C12 and its version with one handler keep and undo the same rows (measured). It also releases the savepoint while the handler is only suspended, which isn't new.
- **Leaving the block:** with `req_unwind`, `ErrorHandlerNode` goes one parent further, past the block (:4244), so the block isn't entered again.
- **Nested handler:** `temp` is then the nested handler's node, not this one's. That is the sign F1 needs.

### 3. Existing code that changes

- **SUSPEND first, single INSERT, UPDATE or DELETE in a later `WHEN ANY`:** master only, see F3.
- **EXIT, LEAVE or CONTINUE first, any later `WHEN ANY`:** all versions, see F4.
- **Code after the block** that ran only because the jump was lost: a trigger that sets `new.id` after its EXIT gives 100 on base and 1 on fix (C4).
- **Not changed:** a handler that ends normally still runs a later `WHEN ANY` (C15). #3643 stays as it is.

### 4. Every way out of a handler (measured)

| Construct | base | one | fix |
|---|---|---|---|
| SUSPEND, EXECUTE BLOCK, sub-procedure (C2, C11, C13, C14) | lost | right | right |
| SUSPEND, then EXIT or an exception after the fetch (B6, B7) | lost | right | right |
| RETURN in a function, sub-function (C1, C2) | 9 | 1 | 1 |
| RETURN and EXIT in a SQL aggregate function (C3) | unhandled e1 | unhandled e1 | 4 |
| EXIT in a table trigger (C4) | lost | lost | right |
| EXIT in a DDL trigger, a commit trigger (C16, C17) | lost | lost | right |
| LEAVE, CONTINUE, with an outer label, with WHERE CURRENT OF (C7, C8) | unhandled e1 | unhandled e1 | right |
| EXIT inside an autonomous transaction in the handler (C5) | lost | lost | right, committed |
| The whole block inside an autonomous transaction (C6) | lost | lost | right, committed |
| Exception nobody handles (B5) | right | right | right |
| Exception, outer handler ends normally (B1, D6) | wrong | wrong | **wrong, F2** |
| Exception, outer handler ends with EXIT or CONTINUE (B3, B4) | wrong | wrong | right |
| Nested handled exception, then anything (A1, A2, A3, D5, D7) | lost | lost | **lost, F1** |

SUSPEND inside an autonomous transaction is refused at prepare (:11467).

### 5. How a core developer might write it

- **Placement and style are right:** after the inner scope, tabs, braces and flag test as in :595.
- **A different condition** covers F1 and F2 as well (theory, neither built nor run):

```cpp
// Go on only if this handler ran to its end
if (temp != handlerNode || request->req_operation == Request::req_unwind)
	break;
```

- A normal end always returns this handler's own node with `req_return`. Anything else means there is still something to do: a SUSPEND node, a nested or outer handler's node, or a jump. From the source, A1 to A3, B1 and D5 to D7 should then give the same result as with one handler.
- **What it changes for #3643:** after a handler with a nested handled exception, `WHEN ANY` would no longer run (A3, A10). Today it runs in place of the rest of the handler, so one of the two is lost either way.
- **The root fix** is for `ErrorHandlerNode` to end only the looper that was started for it. A3 would then keep the rest and `WHEN ANY`. It is a bigger change: an outer handler (F2) could then let the inner looper run to the end of the request.
- **One PR or two:** the title of #1323 says SUSPEND. The second commit is a separate bug with a separate compatibility question, so I'd keep the two commits apart.

### 6. Backport

See F7.

## What I'd do before posting

1. Decide on F1 and F2: try the other condition, or say in the PR that they remain.
2. Correct the two sentences in F3 and describe the second commit.
3. Shorten the comment (F6).
4. Add A1, C4, C7 and C9 to the firebird-qa test.

## Where I was wrong

- **C6, C12:** I expected the block's own first INSERT to be undone when its handler runs. It is kept on every engine, and with one handler too, so it has nothing to do with this change.
- **E:** I expected a `begin ... end` body to run on base. It doesn't, only a lone INSERT, UPDATE or DELETE does.
- **B2 and A4 on base:** I expected an error or `any`. Base returned one row with the handler's row missing.

## Scripts and results

The expected result is in the comment above each case and was written before the run. In script F there was no firm expectation for base. `run.sh` puts a `create database` line in front and runs `FIREBIRD=<engine> <engine>/bin/isql -q -user SYSDBA -i script.sql`, with a new database for each engine. Files: `/private/tmp/claude-501/s/708443145185/scratchpad/rev1323b/`.

### a_nested.sql

```sql
/* A: block nested in the handler. h=handler part, n=nested handler, r=rest of handler, any=later WHEN ANY, after=code after block.
   correct = what the single-handler twin (_1) gives. base = neither commit, one = first commit, fix = both. */
set bail off; set heading off;
create exception e1 'e1'; create exception e2 'e2'; create exception e3 'e3';
commit;
set term ^;
/* A1 nested handled exception, then SUSPEND. EXPECT correct: |h|n|r ; base,one,fix (theory): rest+SUSPEND lost, |h|n|any|after */
create procedure a1 returns (x varchar(80)) as begin x='';
 begin exception e1;
  when exception e1 do begin x=x||'|h'; begin exception e2; when any do x=x||'|n'; end x=x||'|r'; suspend; end
  when any do begin x=x||'|any'; end
 end x=x||'|after'; suspend; end^
/* A1_1 single handler twin. EXPECT all engines: 2 rows |h|n|r and |h|n|r|after */
create procedure a1_1 returns (x varchar(80)) as begin x='';
 begin exception e1;
  when exception e1 do begin x=x||'|h'; begin exception e2; when any do x=x||'|n'; end x=x||'|r'; suspend; end
 end x=x||'|after'; suspend; end^
/* A2 same, EXIT in place of SUSPEND. EXPECT correct: x=|h|n|r ; all engines (theory): |h|n|any|after */
create procedure a2 returns (x varchar(80)) as begin x='';
 begin exception e1;
  when exception e1 do begin x=x||'|h'; begin exception e2; when any do x=x||'|n'; end x=x||'|r'; exit; end
  when any do begin x=x||'|any'; end
 end x=x||'|after'; end^
/* A3 no jump at all. EXPECT consistent with issue 3643: |h|n|r|any|after ; all engines (theory): |h|n|any|after */
create procedure a3 returns (x varchar(80)) as begin x='';
 begin exception e1;
  when exception e1 do begin x=x||'|h'; begin exception e2; when any do x=x||'|n'; end x=x||'|r'; end
  when any do begin x=x||'|any'; end
 end x=x||'|after'; end^
/* A4 nested handler does the SUSPEND. EXPECT fix,one: rows |h|n , then |h|n|r|after ; base: sync error or any */
create procedure a4 returns (x varchar(80)) as begin x='';
 begin exception e1;
  when exception e1 do begin x=x||'|h'; begin exception e2; when any do begin x=x||'|n'; suspend; end end x=x||'|r'; end
  when any do begin x=x||'|any'; end
 end x=x||'|after'; suspend; end^
/* A5 nested block without an exception, then SUSPEND. EXPECT one,fix rows |h|n|r , |h|n|r|after */
create procedure a5 returns (x varchar(80)) as begin x='';
 begin exception e1;
  when exception e1 do begin x=x||'|h'; begin x=x||'|n'; when any do x=x||'|bad'; end x=x||'|r'; suspend; end
  when any do begin x=x||'|any'; end
 end x=x||'|after'; suspend; end^
/* A6 loop in the handler, nested handler LEAVEs that loop, plain rest. The jump starts and ends in the handler.
   EXPECT consistent with 3643: |h|n|r|any|after ; fix (theory): |h|n|r|after (break fires, WHEN ANY skipped) ; base,one: |h|n|any|after */
create procedure a6 returns (x varchar(80)) as begin x='';
 begin exception e1;
  when exception e1 do begin x=x||'|h'; while (1=1) do begin exception e2; when exception e2 do begin x=x||'|n'; leave; end end x=x||'|r'; end
  when any do begin x=x||'|any'; end
 end x=x||'|after'; end^
/* A7 as A6 but LEAVE is not in a nested handler. EXPECT all: |h|r|any|after */
create procedure a7 returns (x varchar(80)) as begin x='';
 begin exception e1;
  when exception e1 do begin x=x||'|h'; while (1=1) do begin leave; end x=x||'|r'; end
  when any do begin x=x||'|any'; end
 end x=x||'|after'; end^
/* A8 CONTINUE that stays in the handler, WHILE. EXPECT all: |h1|h2|r|any|after */
create procedure a8 returns (x varchar(80)) as declare i int=0; begin x='';
 begin exception e1;
  when exception e1 do begin while (i<2) do begin i=i+1; x=x||'|h'||i; continue; end x=x||'|r'; end
  when any do begin x=x||'|any'; end
 end x=x||'|after'; end^
/* A9 CONTINUE/LEAVE in FOR SELECT and FOR EXECUTE STATEMENT inside handler. EXPECT all: |s1|s2|e1|r|any|after */
create procedure a9 returns (x varchar(80)) as declare i int; begin x='';
 begin exception e1;
  when exception e1 do begin
   for select 1 from rdb$database union all select 2 from rdb$database into i do begin x=x||'|s'||i; continue; end
   for execute statement 'select 1 from rdb$database union all select 2 from rdb$database' into i do begin x=x||'|e'||i; leave; end
   x=x||'|r'; end
  when any do begin x=x||'|any'; end
 end x=x||'|after'; end^
/* A10 rest of the handler is an INSERT. EXPECT correct: rows h,r,any ; all (theory): h,any */
create table lg(w varchar(10))^
commit^
create procedure a10 as begin
 begin exception e1;
  when exception e1 do begin insert into lg values('h'); begin exception e2; when any do begin end end insert into lg values('r'); end
  when any do insert into lg values('any');
 end end^
commit^
set term ;^
select 'A1  ',x from a1; select 'A1_1',x from a1_1;
execute procedure a2; execute procedure a3;
select 'A4  ',x from a4; select 'A5  ',x from a5;
execute procedure a6; execute procedure a7; execute procedure a8; execute procedure a9; execute procedure a10; select 'A10 ',w from lg;
```

Measured, base:

```
A1       |h|n|any|after
A1_1     |h|n|r
A1_1     |h|n|r|after
|h|n|any|after
|h|n|any|after
A4       |h|n|after
A5       |h|n|r|after
|h|n|any|after
|h|r|any|after
|h1|h2|r|any|after
|s1|s2|e1|r|any|after
A10      h
A10      any
```

Measured, one:

```
A1       |h|n|any|after
A1_1     |h|n|r
A1_1     |h|n|r|after
|h|n|any|after
|h|n|any|after
A4       |h|n
A4       |h|n|r|after
A5       |h|n|r
A5       |h|n|r|after
|h|n|any|after
|h|r|any|after
|h1|h2|r|any|after
|s1|s2|e1|r|any|after
A10      h
A10      any
```

Measured, fix:

```
A1       |h|n|any|after
A1_1     |h|n|r
A1_1     |h|n|r|after
|h|n|any|after
|h|n|any|after
A4       |h|n
A4       |h|n|r|after
A5       |h|n|r
A5       |h|n|r|after
|h|n|r|after
|h|r|any|after
|h1|h2|r|any|after
|s1|s2|e1|r|any|after
A10      h
A10      any
```

### b_escape.sql

```sql
/* B: handler raises; an OUTER block of the same routine handles it. */
set bail off; set heading off;
create exception e1 'e1'; create exception e2 'e2';
commit;
set term ^;
/* B1 EXPECT correct (= twin): |h|o|end ; all engines (theory): WHEN ANY of the already left inner block runs and control goes back inside: |h|o|any|inside|end */
create procedure b1 returns (x varchar(80)) as begin x='';
 begin
  begin exception e1;
   when exception e1 do begin x=x||'|h'; exception e2; end
   when any do x=x||'|any';
  end
  x=x||'|inside';
  when exception e2 do x=x||'|o';
 end x=x||'|end'; end^
/* B1_1 twin without WHEN ANY. EXPECT all |h|o|end */
create procedure b1_1 returns (x varchar(80)) as begin x='';
 begin
  begin exception e1;
   when exception e1 do begin x=x||'|h'; exception e2; end
  end
  x=x||'|inside';
  when exception e2 do x=x||'|o';
 end x=x||'|end'; end^
/* B2 outer handler SUSPENDs. EXPECT one,fix rows |h|o , |h|o|end ; base error/any */
create procedure b2 returns (x varchar(80)) as begin x='';
 begin
  begin exception e1;
   when exception e1 do begin x=x||'|h'; exception e2; end
   when any do x=x||'|any';
  end
  x=x||'|inside';
  when exception e2 do begin x=x||'|o'; suspend; end
 end x=x||'|end'; suspend; end^
/* B3 outer handler EXITs. EXPECT fix |h|o ; one,base any/inside runs */
create procedure b3 returns (x varchar(80)) as begin x='';
 begin
  begin exception e1;
   when exception e1 do begin x=x||'|h'; exception e2; end
   when any do x=x||'|any';
  end
  x=x||'|inside';
  when exception e2 do begin x=x||'|o'; exit; end
 end x=x||'|end'; end^
/* B4 outer block in a loop, outer handler CONTINUEs it. EXPECT fix |h|o|h|o|end */
create procedure b4 returns (x varchar(80)) as declare i int=0; begin x='';
 while (i<2) do begin i=i+1;
  begin exception e1;
   when exception e1 do begin x=x||'|h'; exception e2; end
   when any do x=x||'|any';
  end
  x=x||'|inside';
  when exception e2 do begin x=x||'|o'; continue; end
 end x=x||'|end'; end^
/* B5 handler raises, nobody handles. EXPECT all: error e2, WHEN ANY not run */
create procedure b5 returns (x varchar(80)) as begin x='';
 begin exception e1;
   when exception e1 do begin x=x||'|h'; exception e2; end
   when any do x=x||'|any';
 end end^
/* B6 handler SUSPENDs, then raises after the fetch. EXPECT one,fix: row |h then error e2 (WHEN ANY not run) */
create procedure b6 returns (x varchar(80)) as begin x='';
 begin exception e1;
   when exception e1 do begin x=x||'|h'; suspend; exception e2; end
   when any do begin x=x||'|any'; suspend; end
 end end^
/* B7 handler SUSPENDs then EXITs. EXPECT one,fix: one row |h */
create procedure b7 returns (x varchar(80)) as begin x='';
 begin exception e1;
   when exception e1 do begin x=x||'|h'; suspend; exit; end
   when any do begin x=x||'|any'; suspend; end
 end x=x||'|end'; suspend; end^
commit^ set term ;^
execute procedure b1; execute procedure b1_1; select 'B2',x from b2; execute procedure b3; execute procedure b4;
execute procedure b5; select 'B6',x from b6; select 'B7',x from b7;
```

Measured, base:

```
|h|o|any|inside|end
|h|o|end
B2       |h|o|inside|end
|h|o|any|inside|end
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-e1
-At procedure "PUBLIC"."B4" line: 4, col: 9
Statement failed, SQLSTATE = HY000
exception 2
-"PUBLIC"."E2"
-e2
-At procedure "PUBLIC"."B5" line: 4, col: 42
B7       |h|end
```

Measured, one:

```
|h|o|any|inside|end
|h|o|end
B2       |h|o
B2       |h|o|end
|h|o|any|inside|end
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-e1
-At procedure "PUBLIC"."B4" line: 4, col: 9
Statement failed, SQLSTATE = HY000
exception 2
-"PUBLIC"."E2"
-e2
-At procedure "PUBLIC"."B5" line: 4, col: 42
B6       |h
Statement failed, SQLSTATE = HY000
exception 2
-"PUBLIC"."E2"
-e2
-At procedure "PUBLIC"."B6" line: 4, col: 51
B7       |h
```

Measured, fix:

```
|h|o|any|inside|end
|h|o|end
B2       |h|o
B2       |h|o|end
|h|o
|h|o|h|o|end
Statement failed, SQLSTATE = HY000
exception 2
-"PUBLIC"."E2"
-e2
-At procedure "PUBLIC"."B5" line: 4, col: 42
B6       |h
Statement failed, SQLSTATE = HY000
exception 2
-"PUBLIC"."E2"
-e2
-At procedure "PUBLIC"."B6" line: 4, col: 51
B7       |h
```

### c_constructs.sql

```sql
/* C: each way out of a handler. fix = correct expectation; one = EXIT/LEAVE/CONTINUE still lost; base = SUSPEND also lost */
set bail off; set heading off;
create exception e1 'e1'; create exception e2 'e2';
create table lg(id int generated by default as identity, w varchar(40)); create table t(id int); create table t2(id int);
commit;
insert into t2 values(1); insert into t2 values(2); insert into t2 values(3);
commit;
set term ^;
/* C1 function RETURN. EXPECT one,fix 1 ; base: 1 lost (error, null or 9) */
create function c1 returns int as begin begin exception e1; when exception e1 do return 1; when any do insert into lg(w) values('c1any'); end return 9; end^
/* C2 sub-function RETURN and sub-procedure SUSPEND. EXPECT one,fix: 1 / 5 */
create procedure c2 returns (a int, b int) as
 declare function f returns int as begin begin exception e1; when exception e1 do return 1; when any do begin end end return 9; end
 declare procedure p returns (z int) as begin begin exception e1; when exception e1 do begin z=5; suspend; end when any do z=6; end end
begin a=f(); select z from p into b; suspend; end^
/* C3 aggregate: RETURN in GROUP handler, EXIT in ACCUMULATE handler skipping id 2. EXPECT fix 4 (1+3) */
create aggregate function c3(v int) returns int as declare s int; begin
 on start do s=0;
 on accumulate do begin begin if (v=2) then exception e1; when exception e1 do exit; when any do begin end end s=s+v; end
 on group do begin begin exception e1; when exception e1 do return s; when any do begin end end return -1; end
end^
/* C4 EXIT in BEFORE INSERT trigger. EXPECT fix: id 1 ; one,base: id 100 (code after block runs) */
create trigger t_bi for t before insert as begin begin exception e1; when exception e1 do exit; when any do begin end end new.id=100; end^
/* C5 EXIT inside IN AUTONOMOUS TRANSACTION in the handler. EXPECT fix: |h , log c5 kept after rollback ; one,base |h|any|after */
create procedure c5 returns (x varchar(80)) as begin x='';
 begin exception e1; when exception e1 do begin x=x||'|h'; in autonomous transaction do begin insert into lg(w) values('c5'); exit; end end
  when any do x=x||'|any'; end x=x||'|after'; end^
/* C6 block with handlers inside autonomous transaction, handler EXITs. EXPECT fix |h, c6h kept after rollback, c6a undone */
create procedure c6 returns (x varchar(80)) as begin x='';
 in autonomous transaction do begin begin insert into lg(w) values('c6a'); exception e1; when exception e1 do begin x=x||'|h'; insert into lg(w) values('c6h'); exit; end
  when any do x=x||'|any'; end x=x||'|in'; end x=x||'|after'; end^
/* C7 cursor loop, WHERE CURRENT OF, CONTINUE for 1, LEAVE for 2. EXPECT fix: |c1|l2|after, t2 = 11,2,3 */
create procedure c7 returns (x varchar(80)) as declare i int; begin x='';
 for select id from t2 order by id into i as cursor c do begin
  begin exception e1;
   when exception e1 do begin if (i=1) then begin update t2 set id=11 where current of c; x=x||'|c1'; continue; end x=x||'|l'||i; leave; end
   when any do x=x||'|any'; end
  x=x||'|body'; end x=x||'|after'; end^
/* C8 CONTINUE / LEAVE an outer label from an inner loop. EXPECT fix: |1|2|3|end */
create procedure c8 returns (x varchar(80)) as declare i int=0; begin x='';
 o: while (i<9) do begin i=i+1; x=x||'|'||i;
  while (1=1) do begin exception e1; when exception e1 do begin if (i<3) then continue o; leave o; end when any do begin x=x||'|any'; leave; end end
  x=x||'|body'; end x=x||'|end'; end^
/* C9 later errors after a lost EXIT. EXPECT fix: x=|h (exits). base,one (theory): EXIT lost, req_leave stays set, so the later exception is NOT handled: error e2 */
create procedure c9 returns (x varchar(80)) as begin x='';
 begin exception e1; when exception e1 do begin x=x||'|h'; exit; end when any do x=x||'|any'; end
 begin exception e2; when any do x=x||'|caught'; end x=x||'|end'; end^
/* C10 user code that logs in WHEN ANY. EXPECT base,one: log c10any ; fix: no log */
create procedure c10 as begin
 begin exception e1; when exception e1 do exit; when any do insert into lg(w) values('c10any'); end end^
/* C11 same with SUSPEND. EXPECT base: error ; one,fix: 1 row, no log */
create procedure c11 returns(i int) as begin
 begin exception e1; when exception e1 do begin i=1; suspend; end when any do insert into lg(w) values('c11any'); end end^
/* C12 partial work of the block undone, handler work kept, same as twin. EXPECT fix log: c12before,c12h and c121before,c121h */
create procedure c12 as begin insert into lg(w) values('c12before'); begin insert into lg(w) values('c12undo'); exception e1; when exception e1 do begin insert into lg(w) values('c12h'); exit; end when any do begin end end insert into lg(w) values('c12after'); end^
create procedure c12_1 as begin insert into lg(w) values('c121before'); begin insert into lg(w) values('c121undo'); exception e1; when exception e1 do begin insert into lg(w) values('c121h'); exit; end end insert into lg(w) values('c121after'); end^
commit^
select 'C1',c1() from rdb$database^
select 'C2',a,b from c2^
select 'C3',c3(id) from t2^
insert into t values(1)^ select 'C4',id from t^
execute procedure c5^ execute procedure c6^ rollback^
select 'C5/6 log',w from lg order by id^ delete from lg^ commit^
execute procedure c7^ select 'C7',id from t2^
execute procedure c8^ execute procedure c9^
execute procedure c10^ select 'C11',i from c11^
execute procedure c12^ execute procedure c12_1^
select 'C10-12 log',w from lg order by id^
/* C13 EXECUTE BLOCK, SUSPEND then EXIT. EXPECT one,fix one row 1 */
execute block returns(i int) as begin begin exception e1; when exception e1 do begin i=1; suspend; exit; end when any do begin i=2; suspend; end end i=3; suspend; end^
/* C14 EXECUTE PROCEDURE and FIRST 1. EXPECT one,fix 1 each */
execute procedure c11^ select first 1 'C14',i from c11^
/* C15 issue 3643 unchanged, first handler ends normally. EXPECT all: log first, any */
delete from lg^
execute block as begin begin exception e1; when exception e1 do insert into lg(w) values('first'); when any do insert into lg(w) values('any'); end end^
select 'C15',w from lg order by id^ commit^
/* C16 DDL trigger EXIT. EXPECT fix: no log; base,one: ddlafter */
create trigger td before create table as begin begin exception e1; when exception e1 do exit; when any do begin end end insert into lg(w) values('ddlafter'); end^
commit^ create table zz(i int)^ commit^ select 'C16',w from lg where w starting 'ddl'^ drop trigger td^ commit^
/* C17 ON TRANSACTION COMMIT trigger EXIT. EXPECT fix: no log; base,one: txafter */
create trigger tc on transaction commit as begin begin exception e1; when exception e1 do exit; when any do begin end end insert into lg(w) values('txafter'); end^
commit^ insert into lg(w) values('work')^ commit^ select first 1 'C17',w from lg where w='txafter'^
```

Measured, base:

```
C1                  9
C2                  9       <null>
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-e1
-At function "PUBLIC"."C3" line: 5, col: 26
C4                100
|h|any|after
|h|any|in|after
C5/6 log c5
C5/6 log c6a
C5/6 log c6h
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-e1
-At procedure "PUBLIC"."C7" line: 4, col: 9
C7                  1
C7                  2
C7                  3
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-e1
-At procedure "PUBLIC"."C8" line: 4, col: 24
Statement failed, SQLSTATE = HY000
exception 2
-"PUBLIC"."E2"
-e2
-At procedure "PUBLIC"."C9" line: 4, col: 8
C10-12 log c10any
C10-12 log c11any
C10-12 log c12before
C10-12 log c12undo
C10-12 log c12h
C10-12 log c12after
C10-12 log c121before
C10-12 log c121undo
C10-12 log c121h
           3
           1
C15      first
C15      any
C16      ddlafter
C17      txafter
```

Measured, one:

```
C1                  1
C2                  1            5
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-e1
-At function "PUBLIC"."C3" line: 5, col: 26
C4                100
|h|any|after
|h|any|in|after
C5/6 log c5
C5/6 log c6a
C5/6 log c6h
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-e1
-At procedure "PUBLIC"."C7" line: 4, col: 9
C7                  1
C7                  2
C7                  3
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-e1
-At procedure "PUBLIC"."C8" line: 4, col: 24
Statement failed, SQLSTATE = HY000
exception 2
-"PUBLIC"."E2"
-e2
-At procedure "PUBLIC"."C9" line: 4, col: 8
C11                 1
C10-12 log c10any
C10-12 log c12before
C10-12 log c12undo
C10-12 log c12h
C10-12 log c12after
C10-12 log c121before
C10-12 log c121undo
C10-12 log c121h
           1
           1
C14                 1
C15      first
C15      any
C16      ddlafter
C17      txafter
```

Measured, fix:

```
C1                  1
C2                  1            5
C3                  4
C4                  1
|h
|h
C5/6 log c5
C5/6 log c6a
C5/6 log c6h
|c1|l2|after
C7                 11
C7                  2
C7                  3
|1|2|3|end
|h
C11                 1
C10-12 log c12before
C10-12 log c12undo
C10-12 log c12h
C10-12 log c121before
C10-12 log c121undo
C10-12 log c121h
           1
           1
C14                 1
C15      first
C15      any
```

### d_more.sql

```sql
/* D: jumps that stay inside the handler but come from a nested handler; errors afterwards */
set bail off; set heading off;
create exception e1 'e1'; create exception e2 'e2'; create exception e3 'e3';
create table lg(id int generated by default as identity, w varchar(40));
commit;
set term ^;
/* D1 retry loop in the handler, nested handler CONTINUEs it. EXPECT consistent with 3643: |t1|t2|t3|r|any|after ; fix: |t1|t2|t3|r|after ; base,one: |t1|any|after */
create procedure d1 returns (x varchar(80)) as declare i int=0; begin x='';
 begin exception e1;
  when exception e1 do begin while (i<3) do begin i=i+1; x=x||'|t'||i; begin exception e2; when exception e2 do continue; end x=x||'|bad'; end x=x||'|r'; end
  when any do x=x||'|any';
 end x=x||'|after'; end^
/* D2 nested LEAVE is the last thing; WHEN ANY logs. EXPECT base,one: log d2any ; fix: no log although the handler did not leave the block */
create procedure d2 as begin
 begin exception e1;
  when exception e1 do while (1=1) do begin exception e2; when exception e2 do leave; end
  when any do insert into lg(w) values('d2any');
 end end^
/* D3 as D2, plain LEAVE. EXPECT all: log d3any */
create procedure d3 as begin
 begin exception e1;
  when exception e1 do while (1=1) do leave;
  when any do insert into lg(w) values('d3any');
 end end^
/* D4 nested LEAVE, then the rest raises e3, outer block handles. EXPECT fix: |h|n|o|end */
create procedure d4 returns (x varchar(80)) as begin x='';
 begin begin exception e1;
  when exception e1 do begin x=x||'|h'; while (1=1) do begin exception e2; when exception e2 do begin x=x||'|n'; leave; end end exception e3; end
  when any do x=x||'|any';
 end x=x||'|inside'; when exception e3 do x=x||'|o'; end x=x||'|end'; end^
/* D5 nested handled, then the rest raises e3. EXPECT correct: |h|n|o|end ; all (theory): e3 never raised, |h|n|any|inside|end */
create procedure d5 returns (x varchar(80)) as begin x='';
 begin begin exception e1;
  when exception e1 do begin x=x||'|h'; begin exception e2; when exception e2 do x=x||'|n'; end exception e3; end
  when any do x=x||'|any';
 end x=x||'|inside'; when exception e3 do x=x||'|o'; end x=x||'|end'; end^
/* D6 the handler's re-raise is handled outside, the inner block is followed by a write. EXPECT correct: log d6o ; all (theory): d6o, d6any, d6inside */
create procedure d6 as begin
 begin begin exception e1;
   when exception e1 do exception e2;
   when any do insert into lg(w) values('d6any');
  end insert into lg(w) values('d6inside');
  when exception e2 do insert into lg(w) values('d6o'); end end^
/* D7 function: nested handled block, then RETURN. EXPECT correct 1 ; all (theory) 9 */
create function d7 returns int as begin
 begin exception e1;
  when exception e1 do begin begin exception e2; when any do begin end end return 1; end
  when any do begin end
 end return 9; end^
/* D8 three handlers: two specific and ANY, SUSPEND in the first. EXPECT one,fix: 1 row |h1 then |h1|end */
create procedure d8 returns (x varchar(80)) as begin x='';
 begin exception e1;
  when exception e1 do begin x=x||'|h1'; suspend; end
  when exception e2 do begin x=x||'|h2'; suspend; end
  when any do begin x=x||'|any'; suspend; end
 end x=x||'|end'; suspend; end^
commit^ set term ;^
execute procedure d1; execute procedure d2; execute procedure d3; execute procedure d4; execute procedure d5; execute procedure d6;
select 'LG',w from lg order by id; select 'D7',d7() from rdb$database; select 'D8',x from d8;
```

Measured, base:

```
|t1|any|after
|h|n|any|inside|end
|h|n|any|inside|end
LG       d2any
LG       d3any
LG       d6o
LG       d6any
LG       d6inside
D7                  9
D8       |h1|end
```

Measured, one:

```
|t1|any|after
|h|n|any|inside|end
|h|n|any|inside|end
LG       d2any
LG       d3any
LG       d6o
LG       d6any
LG       d6inside
D7                  9
D8       |h1
D8       |h1|end
```

Measured, fix:

```
|t1|t2|t3|r|after
|h|n|o|end
|h|n|any|inside|end
LG       d3any
LG       d6o
LG       d6any
LG       d6inside
D7                  9
D8       |h1
D8       |h1|end
```

### e_second.sql

```sql
/* E: does the body of WHEN ANY run after a handler that SUSPENDs? Theory from the source: the looper returns the second action with req_stall set,
   then EXE_receive restarts it with req_sync. CompoundStmtNode runs its statements on req_sync, a plain EXECUTE PROCEDURE or an assignment does not.
   EXPECT base: ins, block, nested logged; proc not logged; assign not. Row of the first handler lost.  one,fix: 1 row each, nothing logged */
set bail off; set heading off;
create exception e1 'e1'; create table lg(id int generated by default as identity, w varchar(40)); commit;
set term ^;
create procedure note(w varchar(40)) as begin insert into lg(w) values(:w); end^
create procedure e_ins returns(i int) as begin begin exception e1; when exception e1 do begin i=1; suspend; end when any do insert into lg(w) values('ins'); end end^
create procedure e_block returns(i int) as begin begin exception e1; when exception e1 do begin i=1; suspend; end when any do begin execute procedure note('block a'); execute procedure note('block b'); end end end^
create procedure e_proc returns(i int) as begin begin exception e1; when exception e1 do begin i=1; suspend; end when any do execute procedure note('proc'); end end^
create procedure e_susp returns(i int) as begin begin exception e1; when exception e1 do begin i=1; suspend; end when any do begin i=2; execute procedure note('susp'); suspend; end end end^
/* E5 the first handler re-raises after its SUSPEND through WHEN ANY with EXCEPTION. EXPECT base: error e1 from WHEN ANY or nothing; one,fix: 1 row, no error */
create procedure e_raise returns(i int) as begin begin exception e1; when exception e1 do begin i=1; suspend; end when any do begin execute procedure note('raise'); exception; end end end^
commit^ set term ;^
select 'ins',i from e_ins; select 'block',i from e_block; select 'proc',i from e_proc; select 'susp',i from e_susp; select 'raise',i from e_raise;
select 'LG',w from lg order by id;
```

Measured, base:

```
LG       ins
```

Measured, one:

```
ins                 1
block               1
proc                1
susp                1
raise               1
```

Measured, fix:

```
ins                 1
block               1
proc                1
susp                1
raise               1
```

### f_dml.sql

```sql
/* F: which single-statement WHEN ANY bodies run on the base after a SUSPEND. No firm expectation for base per statement (E showed INSERT runs, a call does not).
   EXPECT one,fix: 1 row each, table t unchanged: 1,2 and lg empty */
set bail off; set heading off;
create exception e1 'e1'; create table lg(w varchar(40)); create table t(id int); commit; insert into t values(1); insert into t values(2); commit;
set term ^;
create procedure f_upd returns(i int) as begin begin exception e1; when exception e1 do begin i=1; suspend; end when any do update t set id=id+10; end end^
create procedure f_del returns(i int) as begin begin exception e1; when exception e1 do begin i=1; suspend; end when any do delete from t where id=2; end end^
create procedure f_two returns(i int) as begin begin exception e1; when exception e1 do begin i=1; suspend; end when any do begin insert into lg values('two a'); insert into lg values('two b'); end end end^
create procedure f_one returns(i int) as begin begin exception e1; when exception e1 do begin i=1; suspend; end when any do begin insert into lg values('one in begin'); end end end^
create procedure f_exc returns(i int) as begin begin exception e1; when exception e1 do begin i=1; suspend; end when any do exception; end end^
create procedure f_auto returns(i int) as begin begin exception e1; when exception e1 do begin i=1; suspend; end when any do in autonomous transaction do insert into lg values('auto'); end end^
commit^ set term ;^
select 'upd',i from f_upd; select 'T',id from t; rollback;
select 'del',i from f_del; select 'T',id from t; rollback;
select 'two',i from f_two; select 'one',i from f_one; select 'exc',i from f_exc; select 'auto',i from f_auto; select 'LG',w from lg;
```

Measured, base:

```
T                  11
T                  12
T                   1
```

Measured, one:

```
upd                 1
T                   1
T                   2
del                 1
T                   1
T                   2
two                 1
one                 1
exc                 1
auto                1
```

Measured, fix:

```
upd                 1
T                   1
T                   2
del                 1
T                   1
T                   2
two                 1
one                 1
exc                 1
auto                1
```
