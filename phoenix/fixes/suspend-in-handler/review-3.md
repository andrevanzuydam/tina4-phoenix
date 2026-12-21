# Review 3 - fix/gh-1323-v3 (`ea36b0f20f` on `ab8ca77377`)

**Verdict: merge after fixes, and the fixes are in the PR text only.** I found no reason to change the six lines. The new condition is right for every way out of a handler, apart from one case where it skips a `WHEN ANY` that worked before. The PR text describes that case wrongly, and leaves out two more changes.

Line numbers are for `src/dsql/StmtNodes.cpp`, unless another file is named. Measured on macOS, release builds, embedded isql: **old** = `a6-f`, **new** = `h1323-f`. Not done by me: a debug build, 3.0 to 5.0, firebird-qa. PR.md, the files beside it and reviews 1 and 2 were read after my cases had run.

## Findings

### Medium - F1. A handler that ends with a nested handled error loses its `WHEN ANY` (measured)

```sql
when exception e1 do begin
  insert into lg(m) values('a');
  begin exception e2; when any do insert into lg(m) values('b'); end   -- last statement
end
when any do insert into lg(m) values('d');
```

- **Result:** old `a,b,d,after`, new `a,b,after` (m4, c04). The old result was right: nothing of the first handler was lost.
- **It depends on the data.** If the nested block has no error, `WHEN ANY` still runs (c05, g04).
- **It is documented behaviour.** The [5.0 language reference](https://firebirdsql.org/file/documentation/chunk/en/refdocs/fblangref50/fblangref50-psql-handleexceptions.html) says ANY catches errors "even if they have already been handled in a WHEN block located higher up".
- **Cause (read in source):** the nested handler's node ends the looper of the first handler (:4233-4239), so `EXE_looper()` returns the nested node and :713 can't tell "nothing left" from "statements left".
- **The PR text is wrong here.** "Before, it ran in place of the rest of the handler" holds only if there is a rest.
- **Why I'd still take it:** if there is a rest, old drops it without an error (c03, k07, c17). The case that gets worse loses only the second handler.
- **Fix:** replace the sentence, for instance with: "It no longer runs if a nested block in the handler handled an error of its own. If that block was the last statement, the old result was right and `WHEN ANY` is lost. If statements followed, they were lost before and run now."

### Medium - F2. The list of changes for existing code is incomplete (measured)

- **A handler that raises, with an outer block that handles it:** the inner `WHEN ANY` and the code after the inner block used to run as well. Old `outer,d,after-inner,end`, new `outer,end` (c06). The Fix paragraph names the case, the list doesn't.
- **SUSPEND, then a `WHEN ANY` that is a single INSERT:** on master that insert did run. Old gives no row and logs `d`, new gives the row and logs nothing (m1). In `begin ... end` it didn't run on old either (m2). The list names EXIT, LEAVE and CONTINUE only.
- **Errors that were swallowed now reach the caller:** `exception e3` after a nested handled error. Old reports nothing, new raises e3 (c17). This deserves its own words, because a call that succeeded will now fail.

### Low - F3. Not every expected result was written before the first run (read in the files)

- **Failing sentence:** "26 cases with the expected result written before the first run".
- `jumps-red.txt` has c24 with `want [h c2 h c2 end]`, `jumps.sql:33` now has `c2 c2 end`. The expected result was corrected after the red run. The new one is right, because raising e2 undoes the handler's own `h`.
- **Fix:** say that c24's was corrected, and run `jumps-red.txt` again so it matches the script. The counts stay: I ran the present script and old fails 17, new passes 25 of 26.

### Low - F4. "The next error in the routine skips its handlers" is too general (measured)

- **Failing case:** their own c05. A LEAVE lost in a WHILE, then a new error in the next block, which is handled on old. The final LEAVE of the loop itself clears the flag (:7768-7773).
- **Fix:** "the next error can skip its handlers".

### Low - F5. Small wording (read in source)

- **"two cases that set no flag"** refers to an earlier version of the patch. A reader of this PR never saw a flag test. Say "two more cases".
- **"The next matching handler"** is in practice always a later `WHEN ANY`: the first match clears the status vector (:829-830), so a second specific handler doesn't match (c14).
- **The code comment:** "or there are nodes left to execute" isn't true for F1, where nothing is left. It is four lines and good enough to merge. If it is touched anyway:

```cpp
// Go on only if this handler ran to its end. Another node means it's suspended, or a nested
// or outer handler ended the looper. req_unwind means a jump. Running the next handler
// would overwrite the resume point.
```

### Worth adding to the PR - F6. Old crashes on one of these cases (measured)

A nested handled error inside `in autonomous transaction`, inside a handler, with a later `WHEN ANY` (c12). isql on old ends with exit code 139 at the next transaction start. New gives the right rows. With one handler (c12s) both engines are fine, so the later `WHEN ANY` is what triggers it. Why the transaction is left broken is a theory: `WHEN ANY` overwrites the resume point, so the autonomous transaction is never ended.

## The questions

### 1. Every way out of `EXE_looper()` (read in source, measured where a case is named)

| Way out | Node | req_operation | Decision |
|---|---|---|---|
| Handler ran to its end (exe.cpp:1857-1869, :4233-4239) | own | not `req_unwind` | next handler, right (c21, c11) |
| Loop and LEAVE wholly inside the handler (:7768-7773) | own | `req_return` | next handler, right (c08) |
| EXIT, LEAVE, CONTINUE (:1375-1383) | own | `req_unwind` | stop, right (c07, c09, c13, c18, g01) |
| SUSPEND, RETURN (:11510-11515, exe.cpp:1798, 1975) | SuspendNode | `req_send` | stop, right (c01, c02, c10, c15, c19, g02) |
| Nested handler handled an error, rest left | nested | `req_return` | stop, right (c03, k07, c12) |
| Same, nothing left | nested | `req_return` | stop, **`WHEN ANY` lost, F1** |
| Nested handler jumps | nested | `req_unwind` | stop, right unless the jump ends inside the first handler (m3, same loss as F1) |
| Handler raises, outer block handles it | outer | any | stop, right (c06, k09, k10) |
| Handler raises, nobody handles it (exe.cpp:1889, 1969) | throws | - | :713 isn't reached |
| Request aborted (exe.cpp:1972) | throws | - | :713 isn't reached |

- **Null:** not found. The looper only gets past every ErrorHandlerNode with `errorPending` set, and then exe.cpp:1969 raises before the return.
- **Unfinished, yet its own node without `req_unwind`:** not found. All nodes that stall return themselves. SuspendNode's second stall returns its parent (:11553-11557), but it is reached only after `req_proceed`, in the outer looper.
- **`req_unwind` left over after a normal end:** not found. The label and the loops reset it together with the flag.

### 2. What could break the comparison

- **Recursion, sub-procedures, sub-functions, triggers:** no. Each has its own request, and the node is compared with the result of a looper on this request only (c11, c13, g03, k06).
- **A looper started for something else:** no. The other callers (exe.cpp:1994, jrd.cpp:4138 and 4933, AggNodes.cpp:1404) don't come through this loop. When they resume a handler, `req_error_handler` is clear, so :4242 goes on past the block and not to the next handler.
- **The same handler node twice in one request:** no. A block that is entered again in a loop starts a new looper each time (c15), and the first handler node reached without a pending error ends the looper.
- **A reused request:** no. Nothing is stored. The flags are reset in `activate_request()` (c22, with four calls in one block).
- **A suspended request closed early:** no change (k02, `first 1`).

### 3. The PR text, sentence by sentence

- **3.0.14, 4.0.7, 5.0.4 and master, first two examples:** agrees with `pr-examples.txt`. New and old master behaviour measured by me too.
- **"EXIT, LEAVE and CONTINUE ... on all four versions":** agrees with `case3-releases.txt` and `jumps-red.txt`.
- **Cause:** right, apart from F4. **Fix:** right, apart from the word "flag" in F5.
- **#3643 stays as it is:** true for a handler without a nested handled error (c05, c08, c21), and see F1.
- **17, 25 and 26:** right (measured). The nested block sentence at the end describes c23 correctly.
- **"A debug build gives the same results":** `debug-fix.txt` has the same 26 lines.
- **The two debug aborts:** the files you named hold no log of them. Review 1 F6 gives the second as a theory. Put the logs beside the PR text before posting.
- **QA_RESULT** is still a placeholder.

### 4. Would a core developer write it differently?

- **Place:** no. The state that gets overwritten is this loop's, and the inner `ExeState` is gone once `EXE_looper()` returns, so `ErrorHandlerNode` has nowhere to leave a mark except a new request field.
- **The root fix in ErrorHandlerNode** (theory, not built): let a handler end only the looper that was started for it. That would keep `WHEN ANY` in F1. But if a handler raises and an outer block handles it, the inner looper would run the rest of the request, so it needs a second rule for outer handlers. It also changes savepoint order for blocks with one handler. I'd not ask for it here.
- **The question to expect** is why not an unconditional `break`, which also closes #3643. The documentation above is the answer, and a link to it in the PR would save a round.

### 5. The comment

Accurate apart from "nodes left to execute" (F5), and short enough.

## Where my expectation was wrong

- **SUSPEND on old:** I expected the synchronization error. Master gives no row and no error, as the PR says.
- **c10 on old:** I expected an error, it returned 8.
- **c06:** I expected `a` in the log on both. Raising e2 undoes it.
- **c14:** I expected the second handler to match and suspend. It doesn't, on either engine (F5).
- **c12 on old:** I expected lost rows, not a crash.
- **g01 on old:** I expected a higher count, it raised e1.
- **k11:** both twins update the same row and I didn't reset it. Compare the difference: 111 on new with one handler and with two.
- Every other expectation came true.

## Scripts, expected and measured

Each script was run on both engines as `FIREBIRD=<engine> <engine>/bin/isql -q -user SYSDBA -i <file>`, with a `create database` line in front. t1 stops at c12 on old because of the crash, so c12s was run again in t5.

### t1

Expected, written before the run:

```
Written before the first run. "old" = a6-f, "new" = h1323-f. d = the later WHEN ANY ran.
c01 when e1 do suspend (bare)       old: req sync error      new: one row 1
c02 three SUSPENDs in handler loop  old: req sync error      new: 1,2,3 then after
c03 nested handled, then more stmts old: a,b,d (c lost)      new: a,b,c,after
c04 nested handled is last stmt     old: a,b,d,after         new: a,b,after
c05 nested block, no error          old=new: a,c,d,after
c06 handler rethrows, outer handles old: a,outer,d,after-inner,end  new: a,outer,end
c07 LEAVE in handler                old: error e1 escapes at 2nd turn, no log  new: h1,end
c08 loop+LEAVE wholly in handler    old=new: a,d,after
c09 EXIT in handler                 old: a,d,after           new: a
c10 function RETURN in handler      old: req sync error      new: 7
c11 recursion in handler            old=new: a2,a1,a0,d0,d1,d2 (d at every level)
c12 autonomous + nested handler     old: a,(auto rows lost or odd),d   new: same as the one-handler twin c12s
c13 trigger, EXIT in handler        old: a,d,after           new: a
c14 e1 done, sqlstate suspend, any  old: req sync error      new: log a; one row 2; no d
c15 suspend in block in WHILE loop  old: req sync error      new: rows 1,2,3 log after1..3
c16 suspend, then e2, outer handles old: req sync error      new: row 1, row 99 (outer)
c17 nested handled, then e3         old: a,b,d no error      new: error e3 (log undone)
c18 CONTINUE outer label            old: error e1 escapes    new: h1,h2,end
c19 FOR SELECT with SUSPEND in hdl  old: req sync error      new: 1,2,3
c20 nested LEAVE through both hdls  old: error or extra d    new: h,end
c21 plain completing handler        old=new: a,d,after
c22 old: a,b,d,after,a,d,after,a,b,d,after,a,d,after  new: a,b,c,after,a,a,b,c,after,a,d,after
```

Old:

```
== c01
== c02
after,
== c14
a,d,
== c15
after1,after2,after3,
== c16
after,
== c19
== c03
a,b,d,after,
== c04
a,b,d,after,
== c05
a,c,d,after,
== c06
outer,d,after-inner,end,
== c07
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-one
-At procedure "PUBLIC"."C07" line: 1, col: 82
After line 75 in file run-t1-a6-f.sql
== c08
a,d,after,
== c09
a,d,after,
== c17
a,b,d,after,
== c18
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-one
-At procedure "PUBLIC"."C18" line: 1, col: 136
After line 91 in file run-t1-a6-f.sql
== c20
Statement failed, SQLSTATE = HY000
exception 3
-"PUBLIC"."E3"
-three
-At procedure "PUBLIC"."C20" line: 1, col: 330
After line 95 in file run-t1-a6-f.sql
== c21
a,d,after,
== c10
 8
== c11
a2,a1,a0,d0,d1,d2,
== c13
a,d,after,
== c22 reuse: c03 c09 c03 c21 in one block
a,b,d,after,a,d,after,a,b,d,after,a,d,after,
== c12
 <null>
```

New:

```
== c01
 1
== c02
 1
 2
 3
after,
== c14
a,d,
== c15
 1
 2
 3
after1,after2,after3,
== c16
 1
 99
== c19
 1
 2
 3
== c03
a,b,c,after,
== c04
a,b,after,
== c05
a,c,d,after,
== c06
outer,end,
== c07
h1,end,
== c08
a,d,after,
== c09
a,
== c17
Statement failed, SQLSTATE = HY000
exception 3
-"PUBLIC"."E3"
-three
-At procedure "PUBLIC"."C17" line: 1, col: 175
After line 87 in file run-t1-h1323-f.sql
== c18
h1,h2,end,
== c20
h,end,
== c21
a,d,after,
== c10
 7
== c11
a2,a1,a0,d0,d1,d2,
== c13
a,
== c22 reuse: c03 c09 c03 c21 in one block
a,b,c,after,a,a,b,c,after,a,d,after,
== c12
 0:1
==============================================================================
LIST:
1,2,3
==============================================================================
a,c,after,
== c12s
 0:1
==============================================================================
LIST:
1,2,3
==============================================================================
a,c,after,
```

Script:

```sql
set heading off;
create table lg(id int generated by default as identity, m varchar(30));
create table tt(i int);
create exception e1 'one'; create exception e2 'two'; create exception e3 'three';
commit;
set term ^;
create procedure l(m varchar(30)) as begin insert into lg(m) values(:m); end^
create procedure show returns(r varchar(300)) as declare x varchar(30); begin r=''; for select m from lg order by id into x do r=r||trim(x)||','; suspend; delete from lg; end^
create procedure c01 returns(n int) as begin n=1; begin exception e1; when exception e1 do suspend; when any do execute procedure l('d'); end end^
create procedure c02 returns(n int) as begin n=0; begin exception e1; when exception e1 do while (n<3) do begin n=n+1; suspend; end when any do execute procedure l('d'); end execute procedure l('after'); end^
create procedure c03 as begin begin exception e1; when exception e1 do begin execute procedure l('a'); begin exception e2; when any do execute procedure l('b'); end execute procedure l('c'); end when any do execute procedure l('d'); end execute procedure l('after'); end^
create procedure c04 as begin begin exception e1; when exception e1 do begin execute procedure l('a'); begin exception e2; when any do execute procedure l('b'); end end when any do execute procedure l('d'); end execute procedure l('after'); end^
create procedure c05 as begin begin exception e1; when exception e1 do begin execute procedure l('a'); begin execute procedure l('c'); when any do execute procedure l('b'); end end when any do execute procedure l('d'); end execute procedure l('after'); end^
create procedure c06 as begin begin begin exception e1; when exception e1 do begin execute procedure l('a'); exception e2; end when any do execute procedure l('d'); end execute procedure l('after-inner'); when exception e2 do execute procedure l('outer'); end execute procedure l('end'); end^
create procedure c07 as declare i int=0; begin while (i<4) do begin i=i+1; begin exception e1; when exception e1 do begin execute procedure l('h'||:i); leave; end when any do execute procedure l('d'||:i); end execute procedure l('after'||:i); end execute procedure l('end'); end^
create procedure c08 as begin begin exception e1; when exception e1 do while (true) do begin execute procedure l('a'); leave; end when any do execute procedure l('d'); end execute procedure l('after'); end^
create procedure c09 as begin begin exception e1; when exception e1 do begin execute procedure l('a'); exit; end when any do execute procedure l('d'); end execute procedure l('after'); end^
create function c10 returns int as begin begin exception e1; when exception e1 do return 7; when any do return 8; end return 9; end^
create procedure c11(n int) as begin exception e1; when exception e1 do begin execute procedure l('a'||:n); if (n>0) then execute procedure c11(:n-1); end when any do execute procedure l('d'||:n); end^
create procedure c12 as begin begin exception e1; when exception e1 do begin execute procedure l('a'); in autonomous transaction do begin insert into tt values(1); begin exception e2; when any do insert into tt values(2); end insert into tt values(3); end execute procedure l('c'); end when any do execute procedure l('d'); end execute procedure l('after'); end^
create procedure c12s as begin begin exception e1; when exception e1 do begin execute procedure l('a'); in autonomous transaction do begin insert into tt values(1); begin exception e2; when any do insert into tt values(2); end insert into tt values(3); end execute procedure l('c'); end end execute procedure l('after'); end^
create table tr(i int)^
create trigger c13 for tr before insert as begin begin exception e1; when exception e1 do begin execute procedure l('a'); exit; end when any do execute procedure l('d'); end execute procedure l('after'); end^
create procedure c14 returns(n int) as begin exception e1; when exception e1 do begin n=2; execute procedure l('a'); end when sqlstate 'HY000' do suspend; when any do execute procedure l('d'); end^
create procedure c15 returns(n int) as begin n=0; while (n<3) do begin n=n+1; begin exception e1; when exception e1 do suspend; when any do execute procedure l('d'); end execute procedure l('after'||:n); end end^
create procedure c16 returns(n int) as begin n=1; begin exception e1; when exception e1 do begin suspend; exception e2; end when any do execute procedure l('d'); end execute procedure l('after'); when exception e2 do begin n=99; suspend; end end^
create procedure c17 as begin begin exception e1; when exception e1 do begin execute procedure l('a'); begin exception e2; when exception e2 do execute procedure l('b'); end exception e3; end when any do execute procedure l('d'); end execute procedure l('after'); end^
create procedure c18 as declare i int=0; declare j int; begin outr: while (i<2) do begin i=i+1; j=0; while (j<2) do begin j=j+1; begin exception e1; when exception e1 do begin execute procedure l('h'||:i); continue outr; end when any do execute procedure l('d'||:i); end execute procedure l('after'); end end execute procedure l('end'); end^
create procedure c19 returns(n int) as begin exception e1; when exception e1 do for select 1 from rdb$database union all select 2 from rdb$database union all select 3 from rdb$database into n do suspend; when any do execute procedure l('d'); end^
create procedure c20 as begin while (true) do begin begin exception e1; when exception e1 do begin begin exception e2; when exception e2 do begin execute procedure l('h'); leave; end when any do execute procedure l('d2'); end execute procedure l('x'); end when any do execute procedure l('d1'); end execute procedure l('after'); exception e3; end execute procedure l('end'); end^
create procedure c21 as begin begin exception e1; when exception e1 do execute procedure l('a'); when any do execute procedure l('d'); end execute procedure l('after'); end^
set term ;^
commit;
select '== c01' from rdb$database;
select n from c01;
select r from show;
commit;
select '== c02' from rdb$database;
select n from c02;
select r from show;
commit;
select '== c14' from rdb$database;
select n from c14;
select r from show;
commit;
select '== c15' from rdb$database;
select n from c15;
select r from show;
commit;
select '== c16' from rdb$database;
select n from c16;
select r from show;
commit;
select '== c19' from rdb$database;
select n from c19;
select r from show;
commit;
select '== c03' from rdb$database;
execute procedure c03;
select r from show;
commit;
select '== c04' from rdb$database;
execute procedure c04;
select r from show;
commit;
select '== c05' from rdb$database;
execute procedure c05;
select r from show;
commit;
select '== c06' from rdb$database;
execute procedure c06;
select r from show;
commit;
select '== c07' from rdb$database;
execute procedure c07;
select r from show;
commit;
select '== c08' from rdb$database;
execute procedure c08;
select r from show;
commit;
select '== c09' from rdb$database;
execute procedure c09;
select r from show;
commit;
select '== c17' from rdb$database;
execute procedure c17;
select r from show;
commit;
select '== c18' from rdb$database;
execute procedure c18;
select r from show;
commit;
select '== c20' from rdb$database;
execute procedure c20;
select r from show;
commit;
select '== c21' from rdb$database;
execute procedure c21;
select r from show;
commit;
select '== c10' from rdb$database;
select c10() from rdb$database;
select r from show;
commit;
select '== c11' from rdb$database;
execute procedure c11(2);
select r from show;
commit;
select '== c13' from rdb$database;
insert into tr values(1);
select r from show;
commit;
select '== c22 reuse: c03 c09 c03 c21 in one block' from rdb$database;
set term ^;
execute block as begin execute procedure c03; execute procedure c09; execute procedure c03; execute procedure c21; end^
set term ;^
select r from show;
commit;
select '== c12' from rdb$database;
execute procedure c12;
commit;
select list(i) from tt;
delete from tt;
commit;
select r from show;
commit;
select '== c12s' from rdb$database;
execute procedure c12s;
commit;
select list(i) from tt;
delete from tt;
commit;
select r from show;
commit;
```

### t3

Expected, written before the run:

```
Written before the run of t3. Each case has a twin (t suffix) with the later WHEN ANY removed. On new, x == xt for every one.
k01 selectable called from another proc, FOR SELECT over c with suspend in handler: rows 1,2,3 summed 6; old 0 or wrong
k02 select first 1 from 3-row handler, then again in the same transaction: 1 then 1,2,3 (new)
k03 suspend in nested handler, then outer handler goes on: rows 1,2; log b,c,after (new)
k04 EXECUTE PROCEDURE of a proc that suspends in handler: returns 1 (new)
k05 EXECUTE BLOCK suspend in handler: rows 1 then 2 (new)
k06 sub-function RETURN and sub-procedure SUSPEND in handler: 7, 5 (new)
k07 nested block in loop inside handler: log b1,b2,b3,c,after (new); old b1,d,after
k08 EXIT inside autonomous transaction in handler: tt has 1; no after (new)
k09 handler hands over to outer handler that SUSPENDs: row 50, log end only (new)
k10 rethrow, outer handler LEAVEs loop: outer1,end (new)
k11 savepoints: update in handler, suspend, rollback by later e2 in same handler caught outside: value restored to what single twin gives
k12 gdscode/sqlcode seen by the later WHEN ANY after completing handler: same on old and new
```

Old:

```
== k01
 0
 0
== k06
 800
== k12
a335544517/-836/HY000,d0/0/00000,
== k05
after,
== k05 twin
 1
 2
after,
== k02
== k02t
 1
 1
 2
 3
== k03
after,
== k03t
 1
 2
b,c,after,
== k04
 2
== k04t
 1
== k07
b1,d,after,
== k07t
b1,b2,b3,c,after,
== k08
 1
d,after,
== k08t
 1
== k09
ai,end,
== k09t
 50
end,
== k10
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-one
-At procedure "PUBLIC"."K10" line: 1, col: 89
After line 121 in file run-t3-a6-f.sql
== k10t
outer1,end,
== k11
 11
== k11t
 1
 122
 122
```

New:

```
== k01
 6
 12
== k06
 705
== k12
a335544517/-836/HY000,d0/0/00000,
== k05
 1
 2
after,
== k05 twin
 1
 2
after,
== k02
 1
 1
 2
 3
== k02t
 1
 1
 2
 3
== k03
 1
 2
b,c,after,
== k03t
 1
 2
b,c,after,
== k04
 1
== k04t
 1
== k07
b1,b2,b3,c,after,
== k07t
b1,b2,b3,c,after,
== k08
 1
== k08t
 1
== k09
 50
end,
== k09t
 50
end,
== k10
outer1,end,
== k10t
outer1,end,
== k11
 1
 111
 111
== k11t
 1
 222
 222
```

Script:

```sql
set heading off;
create table lg(id int generated by default as identity, m varchar(30));
create table tt(i int);
create exception e1 'one'; create exception e2 'two'; create exception e3 'three';
commit;
set term ^;
create procedure l(m varchar(30)) as begin insert into lg(m) values(:m); end^
create procedure show returns(r varchar(300)) as declare x varchar(30); begin r=''; for select m from lg order by id into x do r=r||trim(x)||','; suspend; delete from lg; end^

create table u(v int)^

create procedure k02 returns(n int) as  begin n=0; begin exception e1; when exception e1 do while (n<3) do begin n=n+1; suspend; end when any do execute procedure l('d'); end  end^
create procedure k02t returns(n int) as  begin n=0; begin exception e1; when exception e1 do while (n<3) do begin n=n+1; suspend; end  end  end^
create procedure k03 returns(n int) as  begin begin exception e1; when exception e1 do begin begin exception e2; when any do begin n=1; suspend; execute procedure l('b'); end end execute procedure l('c'); n=2; suspend; end when any do execute procedure l('d'); end execute procedure l('after'); end^
create procedure k03t returns(n int) as  begin begin exception e1; when exception e1 do begin begin exception e2; when any do begin n=1; suspend; execute procedure l('b'); end end execute procedure l('c'); n=2; suspend; end  end execute procedure l('after'); end^
create procedure k04 returns(n int) as  begin n=1; begin exception e1; when exception e1 do suspend; when any do execute procedure l('d'); end n=2; end^
create procedure k04t returns(n int) as  begin n=1; begin exception e1; when exception e1 do suspend;  end n=2; end^
create procedure k07  as declare i int=0; begin begin exception e1; when exception e1 do begin while (i<3) do begin i=i+1; begin exception e2; when any do execute procedure l('b'||:i); end end execute procedure l('c'); end when any do execute procedure l('d'); end execute procedure l('after'); end^
create procedure k07t  as declare i int=0; begin begin exception e1; when exception e1 do begin while (i<3) do begin i=i+1; begin exception e2; when any do execute procedure l('b'||:i); end end execute procedure l('c'); end  end execute procedure l('after'); end^
create procedure k08  as  begin begin exception e1; when exception e1 do begin in autonomous transaction do begin insert into tt values(1); exit; end end when any do execute procedure l('d'); end execute procedure l('after'); end^
create procedure k08t  as  begin begin exception e1; when exception e1 do begin in autonomous transaction do begin insert into tt values(1); exit; end end  end execute procedure l('after'); end^
create procedure k09 returns(n int) as  begin begin begin exception e1; when exception e1 do exception e2; when any do execute procedure l('d'); end execute procedure l('ai'); when exception e2 do begin n=50; suspend; end end execute procedure l('end'); end^
create procedure k09t returns(n int) as  begin begin begin exception e1; when exception e1 do exception e2;  end execute procedure l('ai'); when exception e2 do begin n=50; suspend; end end execute procedure l('end'); end^
create procedure k10  as declare i int=0; begin while (i<3) do begin i=i+1; begin begin exception e1; when exception e1 do exception e2; when any do execute procedure l('d'); end execute procedure l('ai'); when exception e2 do begin execute procedure l('outer'||:i); leave; end end execute procedure l('al'); end execute procedure l('end'); end^
create procedure k10t  as declare i int=0; begin while (i<3) do begin i=i+1; begin begin exception e1; when exception e1 do exception e2;  end execute procedure l('ai'); when exception e2 do begin execute procedure l('outer'||:i); leave; end end execute procedure l('al'); end execute procedure l('end'); end^
create procedure k11 returns(n int) as  begin begin begin update u set v=v+1; exception e1; when exception e1 do begin update u set v=v+10; n=1; suspend; update u set v=v+100; exception e2; end when any do execute procedure l('d'); end when exception e2 do begin select v from u into n; suspend; end end end^
create procedure k11t returns(n int) as  begin begin begin update u set v=v+1; exception e1; when exception e1 do begin update u set v=v+10; n=1; suspend; update u set v=v+100; exception e2; end  end when exception e2 do begin select v from u into n; suspend; end end end^
create procedure k01 returns(n int) as declare x int; begin n=0; for select n from k02 into x do n=n+x; suspend; for select n from k02 into x do n=n+x; suspend; end^
create function k06 returns int as
 declare function sf returns int as begin exception e1; when exception e1 do return 7; when any do return 8; end
 declare procedure sp returns(n int) as begin exception e1; when exception e1 do begin n=5; suspend; end when any do n=6; end
 declare x int;
begin select n from sp into x; return sf()*100+coalesce(x,0); end^
create procedure k12 as begin exception e1; when exception e1 do execute procedure l('a'||gdscode||'/'||sqlcode||'/'||sqlstate); when any do execute procedure l('d'||gdscode||'/'||sqlcode||'/'||sqlstate); end^
set term ;^
commit;
insert into u values(0); commit;
select '== k01' from rdb$database;
select n from k01;
select r from show;
commit;
select '== k06' from rdb$database;
select k06() from rdb$database;
select r from show;
commit;
select '== k12' from rdb$database;
execute procedure k12;
select r from show;
commit;
select '== k05 ' from rdb$database;
set term ^;
execute block returns(n int) as begin n=1; begin exception e1; when exception e1 do begin suspend; n=2; suspend; end when any do execute procedure l('d'); end execute procedure l('after'); end^
set term ;^
select r from show;
commit;
select '== k05 twin' from rdb$database;
set term ^;
execute block returns(n int) as begin n=1; begin exception e1; when exception e1 do begin suspend; n=2; suspend; end  end execute procedure l('after'); end^
set term ;^
select r from show;
commit;
select '== k02' from rdb$database;
select first 1 n from k02;
select n from k02;
select r from show;
commit;
select '== k02t' from rdb$database;
select first 1 n from k02t;
select n from k02t;
select r from show;
commit;
select '== k03' from rdb$database;
select n from k03;
select r from show;
commit;
select '== k03t' from rdb$database;
select n from k03t;
select r from show;
commit;
select '== k04' from rdb$database;
execute procedure k04;
select r from show;
commit;
select '== k04t' from rdb$database;
execute procedure k04t;
select r from show;
commit;
select '== k07' from rdb$database;
execute procedure k07;
select r from show;
commit;
select '== k07t' from rdb$database;
execute procedure k07t;
select r from show;
commit;
select '== k08' from rdb$database;
execute procedure k08;
commit;
select count(*) from tt;
delete from tt;
commit;
select r from show;
commit;
select '== k08t' from rdb$database;
execute procedure k08t;
commit;
select count(*) from tt;
delete from tt;
commit;
select r from show;
commit;
select '== k09' from rdb$database;
select n from k09;
select r from show;
commit;
select '== k09t' from rdb$database;
select n from k09t;
select r from show;
commit;
select '== k10' from rdb$database;
execute procedure k10;
select r from show;
commit;
select '== k10t' from rdb$database;
execute procedure k10t;
select r from show;
commit;
select '== k11' from rdb$database;
select n from k11;
select v from u;
select r from show;
commit;
select '== k11t' from rdb$database;
select n from k11t;
select v from u;
select r from show;
commit;
```

### t4

Expected, written before the run:

```
Before the run. new == twin on both lines each.
g01 aggregate, EXIT in ACCUMULATE handler, code after must not run: new 3 (one per row), twin 3; old higher (ANY and after run)
g02 aggregate, RETURN in GROUP handler: new 7, twin 7; old not 7 or error
g03 recursion through a selectable suspending in its handler, depth 3: new = twin rows 2,1,0 ; old none
g04 handler completes, nested block handled an error only when flag=1: later WHEN ANY log d for 0, no d for 1 (new); d both (old)
```

Old:

```
== g01(i
Statement failed, SQLSTATE = HY000
exception 1
-"PUBLIC"."E1"
-one
-At function "PUBLIC"."G01" line: 1, col: 120
After line 21 in file run-t4-a6-f.sql
== g02(i
 8
== n fro
== g01t(
 3
== g02t(
 7
== n fro
 2
 1
 0
a0,d0,a1,b,d1,
```

New:

```
== g01(i
 3
== g02(i
 7
== n fro
 2
 1
 0
== g01t(
 3
== g02t(
 7
== n fro
 2
 1
 0
a0,d0,a1,b,
```

Script:

```sql
set heading off;
create table lg(id int generated by default as identity, m varchar(30));
create table tt(i int);
create exception e1 'one'; create exception e2 'two'; create exception e3 'three';
commit;
set term ^;
create procedure l(m varchar(30)) as begin insert into lg(m) values(:m); end^
create procedure show returns(r varchar(300)) as declare x varchar(30); begin r=''; for select m from lg order by id into x do r=r||trim(x)||','; suspend; delete from lg; end^

create aggregate function g01(x int) returns int as declare n int; begin on start do n=0; on accumulate do begin begin exception e1; when exception e1 do begin n=n+1; exit; end when any do n=n+100; end n=n+1000; end on group do return n; end^
create aggregate function g02(x int) returns int as declare n int; begin on accumulate do n=1; on group do begin begin exception e1; when exception e1 do return 7; when any do return 8; end return 9; end end^
create procedure g03(d int) returns(n int) as begin exception e1; when exception e1 do begin n=d; suspend; if (d>0) then for select n from g03(:d-1) into n do suspend; end when any do n=-1; end^
create aggregate function g01t(x int) returns int as declare n int; begin on start do n=0; on accumulate do begin begin exception e1; when exception e1 do begin n=n+1; exit; end  end n=n+1000; end on group do return n; end^
create aggregate function g02t(x int) returns int as declare n int; begin on accumulate do n=1; on group do begin begin exception e1; when exception e1 do return 7;  end return 9; end end^
create procedure g03t(d int) returns(n int) as begin exception e1; when exception e1 do begin n=d; suspend; if (d>0) then for select n from g03t(:d-1) into n do suspend; end  end^
create procedure g04(f int) as begin exception e1; when exception e1 do begin execute procedure l('a'||:f); begin if (f=1) then exception e2; when any do execute procedure l('b'); end end when any do execute procedure l('d'||:f); end^
set term ;^
commit;
insert into tt values(1); insert into tt values(2); insert into tt values(3); commit;
select '== g01(i' from rdb$database;
select g01(i) from tt;
select '== g02(i' from rdb$database;
select g02(i) from tt;
select '== n fro' from rdb$database;
select n from g03(2);
select '== g01t(' from rdb$database;
select g01t(i) from tt;
select '== g02t(' from rdb$database;
select g02t(i) from tt;
select '== n fro' from rdb$database;
select n from g03t(2);
execute procedure g04(0); execute procedure g04(1); select r from show;
```

### t5

Expected, written before the run:

```
Before the run.
m1 SUSPEND, later WHEN ANY is a lone INSERT: old no row, log d (review 2 F3 says so); new 1 row, no log
m2 SUSPEND, later WHEN ANY in begin..end: old no row, no log; new 1 row, no log
m3 loop in handler left by LEAVE from a nested handler: old log d; new no d (nested case again), after in both
m4 nested handled error is last in handler, INSERTs only: old a,b,d,after  new a,b,after
c12s one handler + autonomous, on old: 1,2,3 and a,c,after, no crash (so the crash needs the WHEN ANY)
```

Old:

```
== m1
d,
== m2
== m3
d,after,
== m4
a,b,d,after,
== c12s
a,c,after,
 1
 2
 3
```

New:

```
== m1
 1
== m2
 1
== m3
after,
== m4
a,b,after,
== c12s
a,c,after,
 1
 2
 3
```

Script:

```sql
set heading off;
create table lg(id int generated by default as identity, m varchar(30));
create table tt(i int);
create exception e1 'one'; create exception e2 'two'; create exception e3 'three';
commit;
set term ^;
create procedure l(m varchar(30)) as begin insert into lg(m) values(:m); end^
create procedure show returns(r varchar(300)) as declare x varchar(30); begin r=''; for select m from lg order by id into x do r=r||trim(x)||','; suspend; delete from lg; end^

create procedure c12s as begin begin exception e1; when exception e1 do begin execute procedure l('a'); in autonomous transaction do begin insert into tt values(1); begin exception e2; when any do insert into tt values(2); end insert into tt values(3); end execute procedure l('c'); end end execute procedure l('after'); end^

create procedure m1 returns(n int) as begin n=1; exception e1; when exception e1 do suspend; when any do insert into lg(m) values('d'); end^
create procedure m2 returns(n int) as begin n=1; exception e1; when exception e1 do suspend; when any do begin insert into lg(m) values('d'); end end^
create procedure m3 as begin begin exception e1; when exception e1 do while (1=1) do begin exception e2; when exception e2 do leave; end when any do insert into lg(m) values('d'); end insert into lg(m) values('after'); end^
create procedure m4 as begin begin exception e1; when exception e1 do begin insert into lg(m) values('a'); begin exception e2; when any do insert into lg(m) values('b'); end end when any do insert into lg(m) values('d'); end insert into lg(m) values('after'); end^
set term ;^
commit;
select '== m1' from rdb$database;
select n from m1;
select r from show;
commit;
select '== m2' from rdb$database;
select n from m2;
select r from show;
commit;
select '== m3' from rdb$database;
execute procedure m3;
select r from show;
commit;
select '== m4' from rdb$database;
execute procedure m4;
select r from show;
commit;
select '== c12s' from rdb$database;
execute procedure c12s;
select r from show;
commit;
select i from tt;
```
