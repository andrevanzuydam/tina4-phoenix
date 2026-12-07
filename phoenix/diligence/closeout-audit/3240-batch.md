# Close-out audit, batch a4: 3240 1213 3440 3540 3647 3908

Audited 2026-12-07 against whats-needed "Before saying this can be closed" and testing-method.md.
Engines used: master `427c899009` slot m (embedded isql), and a released **5.0.4** embedded build at `~/tina4-testbed/firebird` as the "before" reference. Classic and SuperClassic were set through a symlinked root with a copied `firebird.conf` in the scratch folder. Scratch: `/private/tmp/claude-501/s/708443145185/scratchpad/audit-a4/`.
No firebird-qa test exists for any of the six (searched `tests/` for gh_<n>, core_<m> and the issue in headers).

| Issue | Verdict | Commit |
|---|---|---|
| #3240 (CORE-2855) | HOLDS-NEEDS-TEST | bf77761d84 |
| #1213 (CORE-2939) | WRONG | - |
| #3440 (CORE-3060) | WRONG | - |
| #3540 (CORE-3165) | WRONG | c63a3ede6d only moved the limit |
| #3647 (CORE-3279) | WEAK | - |
| #3908 (CORE-3552) | WEAK | - |

---

## #3240 - request size limit with chained computed fields - HOLDS-NEEDS-TEST

**Fixing commit:** `bf77761d84` (asfernandes, 2011-02-06, first in 3.0): "Refactored COALESCE, DECODE and (simple) CASE, using new BLR verbs". In 2.5, `gen_simple_case` emitted the CASE operand into each `blr_value_if`/`blr_eql` branch. The hidden-variable trick that avoided that was removed, and `blr_decode` evaluates the operand once. With ten WHENs that is about a 10x blow-up per level, which matches dimitr's 2 KB to 15 KB to 170 MB. `MAX_REQUEST_SIZE` also went from 10 MB to 50 MB between 3.0 and 4.0, but that alone wouldn't cover 170 MB.
**Red/green:** green on master and on 5.0.4 (reporter's DDL, simple CASE, 8 levels). No 2.5 build is available here, so I didn't show red.
**Path:** isql with the reporter's DDL, which is the reporter's own path.
**Question:** the reporter's example is answered. The general complaint is only partly answered. The same 6-level chain written as a **searched** CASE (`case when vc1 = 1 then 1 ...`) still fails on master with `request size limit exceeded` (`sc.sql`). dimitr already called that cost "a misuse, not a bug", so the close-out holds for the report as written. The comment should still name `bf77761d84` and add that the searched-CASE form still hits the limit by design.
**firebird-qa test:** isql_act. Create the reporter's 6-column simple-CASE chain, insert a row, select `value_calc6`, and expect the value with no error.

## #1213 - BIN_AND(2, 2 + 4) type mismatch - WRONG

**Fixing commit:** none. The environment field says "Any database in Dialect 1", and our script created a dialect 3 database (the default). asfernandes on the issue: "This problem does not have a good fix. The better thing is stop using dialect 1."
**Re-run on master, dialect 1** (`set sql dialect 1; create database ...`): `bin_and(2, 2 + 4)` still raises "Arguments for BIN_AND must be integral types or NUMERIC/DECIMAL without scale". So do `bin_or(1, 5 - 4)` and `bin_shl(1, 1 + 1)`. `bin_and(2, 2 * 3)` returns 2. 5.0.4 behaves the same.
**Path:** wrong dialect. The test never touched the code path the report names (CMP_get_desc in dialect 1).
**Question:** not answered.
**Draft correction:**
> I said this was fixed, and that was wrong: my test ran in a dialect 3 database, and the report is about dialect 1. In a dialect 1 database on master, `bin_and(2, 2 + 4)` still fails with "Arguments for BIN_AND must be integral types", and so do BIN_OR and BIN_SHL with `+`/`-`. Please disregard my suggestion to close it.
>
> Prepared with help from Claude (AI); I reviewed it.

**firebird-qa test (if they want the current behaviour pinned):** isql_act on a dialect 1 db (`db_factory(sql_dialect=1)`), `select bin_and(2, 2 + 4) from rdb$database`, expecting the error now or `2` once fixed.

## #3440 - ALTER VIEW of two related views in one transaction - WRONG

**Fixing commit:** none. Our script ran only the first ALTER pair (`test2_view`, then `test_view`, to constants) and stopped there. The reporter's error comes from the **second** pair: `test2_view` back to `select t from test_view`, then `test_view` back to `select id from test_table`, then commit.
**Re-run on master with the full script** (`v.sql`): `unsuccessful metadata update / -cannot delete / -DOMAIN "PUBLIC"."RDB$3" / -there are 1 dependencies` at the commit. 5.0.4 is the same (`DOMAIN RDB$3`).
**Path:** isql with `set autoddl off`, the reporter's path, but truncated before the failing statement.
**Question:** not answered. Only the half that never failed was tested.
**Draft correction:**
> I said this was fixed, and that was wrong: my script stopped after the first pair of ALTER VIEWs, and the error comes from the second. With the full script from the report, master still fails at the commit with "cannot delete DOMAIN RDB$3, there are 1 dependencies". Please disregard my suggestion to close it.
>
> Prepared with help from Claude (AI); I reviewed it.

**firebird-qa test:** isql_act with the reporter's script verbatim, expecting both views to have their original sources and no error.

## #3540 - record size with computed fields, unrestorable backup - WRONG

**Fixing commit:** `c63a3ede6d` (dimitr, 2025-10-04, #7332) "Remove/increase the record size limit": `MAX_RECORD_SIZE` went from 65535 to 1 MB. That made the reporter's 75014-byte table restore. The regression dimitr described isn't fixed: gbak restores computed fields as regular ones first, so the record-length check counts them. Neither `restore.epp` nor the `rec_size_err` check (now in `DdlNodes.epp`) changed in substance.
**Red/green:** reporter's table on 5.0.4: `select *` works, and restore **fails** with "new record size of 75014 bytes is too big". On master the restore passes, as we said. The same bug at the new limit, a table with 35 x `computed by (cast('' as varchar(32000)))` (`big.sql`): create, insert and select all work on master, backup works, and **restore fails** with "new record size of 1120082 bytes is too big".
**Path:** isql + gbak -b/-c, the reporter's path.
**Question:** cybermax's complaint is that "Firebird allows to create such a situation, including unrestorable backup". That still holds on master. Only the threshold moved.
**Draft correction:**
> I said this was fixed, and that's not accurate. The example restores on master only because #7332 raised the record size limit to 1 MB. A table with 35 `computed by (cast('' as varchar(32000)))` columns works fine but its backup still fails to restore with "new record size of 1120082 bytes is too big", so gbak still counts computed fields while restoring. Please disregard my suggestion to close it.
>
> Prepared with help from Claude (AI); I reviewed it.

**firebird-qa test:** python_act or isql+gbak. Create the >1 MB computed-only table, back it up, restore it, and expect success once fixed.

## #3647 - DROP TABLE blocked by AFTER INSERT trigger updating the same table - WEAK

**Fixing commit:** none found. I searched `--grep CORE-3279` and `#3647`, diffed `delete_relation` (dfw.epp) and `blocking_ast_relation`/`MET_post_existence` between R2_5_7, v3.0.8 and v5.0.0, and the existence-lock logic dimitr described is unchanged through 5.0. In 6.0 the area was replaced by the shared metadata cache (merge `cbc687dbe7`, 2026-02-21).
**Path:** differs. The reporter used **two isql sessions** (the session that fired the trigger stays connected) on SuperClassic. Our triage script did the insert and the drop in **one** session, which can't show a lock held by another attachment.
**Re-run on the reporter's path:** two isql processes, session 1 inserts, commits and stays attached (`ATTS 2` confirmed), session 2 drops. The drop succeeded with wait and no-wait, in Classic and SuperClassic, on master and on 5.0.4. **But my control didn't hold:** with session 1 actively running a PSQL loop over `testit`, session 2's drop also succeeded on both engines and in both modes. So this harness hasn't shown it can catch an "object in use" conflict, and its green proves nothing yet.
**Question:** not answered by our original test.
**What would settle it:** a two-connection test on a real server (Super and Classic) with a control that does raise "object in use" (or proves 6.0 no longer raises it by design under the shared metadata cache), then the trigger case. A red on a 2.5/3.0 image via `old-red.sh`, and Alex or dimitr saying whether 6.0's metadata cache changed this by design. Until then the comment should say "doesn't reproduce in a single session on master", not "fixed".
**firebird-qa test:** python_act with two connections. con1 inserts and commits and stays open, con2 runs `drop table` in a no-wait transaction, expecting success.

## #3908 - isql aborts on NULL integer + 2 - WEAK

**Fixing commit:** none, and there was probably nothing to fix. AlexPeshkoff couldn't reproduce it on 2.0.5 in 2011, and asfernandes's question ("What is 'a ugly message'?") was never answered. The reporter's insert has an unbalanced quote (`'fuie''`). Run verbatim on master, isql reports "Expected end of statement, encountered EOF" and exits 0. With the quote fixed, `fubar + 2` on NULL gives NULL in dialect 3 and dialect 1.
**Path:** isql, the same tool, but the reporter's platform, version and the actual message are unknown.
**Question:** we can't answer it without the message. "It's fixed" is the wrong word because nothing changed. The accurate claim is "doesn't reproduce, as Alex found in 2011".
**What would settle it:** the reporter's version and output, which we'll never get from a 2011 report. A closure on "can't reproduce, including in 2011" is reasonable, but it should be worded that way. Optional follow-up: "To be accurate, nothing changed here: it also didn't reproduce for Alex on 2.0.5, so it's a can't-reproduce rather than a fix."
**firebird-qa test:** low value. isql_act with the corrected script, expecting `<null>`.
