# Review r1 - view-check-option-procedure (#3191)

Branch `origin/fix/view-check-option-procedure`, one commit `6dadd4c278`, net diff +12/-1 in `src/dsql/DdlNodes.epp` (`CreateAlterViewNode::execute`, the WITH CHECK OPTION block).

## What the change does

Before building the check triggers, `execute` walks `dsqlScratch->context` (the contexts left by `PASS1_rse` of the view's select, plus derived and union contexts pushed back at "Define the view source relations") and refuses with the existing `isc_table_view_err` if any context has `ctx_procedure`. Before this, the only test was the parse-time node type (`ProcedureSourceNode`, which the parser uses for every FROM name), so a procedure got through to `createCheckTrigger`, which wraps the name in a `RelationSourceNode` and crashes (2.5 said "Table unknown"; master SIGSEGVs).

## Checks

1. **Fixes the issue, every path.** Yes. I re-ran the reported statement and several variants with isql on `phoenix-engines/num-base` (master) and `phoenix-engines/vcop-fix` (this commit):

   | case | master | fix |
   |---|---|---|
   | `from pk.pp` (packaged procedure) | SIGSEGV (139) | refused, isc_table_view_err |
   | `from public.p` (schema-qualified) | SIGSEGV (139) | refused, isc_table_view_err |
   | CTE over a table / over a procedure | "Only simple column names" | same |
   | `cross join lateral (select from p)` | "Only simple column names" | same |
   | `where rc in (select rc from p)` on table `t` | "context already in use (BLR error)" | same |

   Subquery contexts are cleared by `SubQueryNode::dsqlPass` (`dsqlScratch->context->clear(base)`, ExprNodes.cpp:11415-11427), so a procedure in a WHERE subquery doesn't trip the new check; that view is refused later by the existing subquery rule, as before. Contexts are read-only here, nothing opened or released, the stack is reset at the end as before. No fb_assert concern. ALTER VIEW goes through the same block (the author's test covers it).

2. **Threads.** `dsqlScratch` is per-statement; nothing shared.

3. **Siblings.** `createCheckTrigger` (DdlNodes.epp ~12970) still assumes `dsqlFrom->items[0]` is a `ProcedureSourceNode` naming a relation; it's now only reached when that holds. Unrelated but found while probing: `create view v2 as select rc from t where rc in (select rc from t) with check option` fails with "invalid request BLR ... context already in use" on master instead of "No subqueries permitted" (the IN-subquery seems to bypass the `FLAG_VIEW_WITH_CHECK` check in `SubQueryNode::dsqlPass`). Separate bug, separate triage; not for this PR.

4. **Behaviour change.** Only statements that crash today now fail cleanly. No firebird-qa test pins this: `grep -ril "check option"` in tests/ finds core_3222, 4299, 4315, 4307, 5130, 3362_basic, 4870, 2685, 2061, functional/view/create/test_07/08; none uses a procedure as the view source with CHECK OPTION (core_3362_basic only has it commented out on a table).

5. **Style.** Acceptable. See nits.

6. **Test.** `test.py` is red (4 crash) on master and green 9/9 on the fix per red/green logs; the controls (table, enforced check, view on view, procedure view without option, view on a procedure view) are right. Packaged and schema-qualified procedures aren't covered.

7. **Upstream.** Upstream master still has the old check (DdlNodes.epp:12882-12883). No PR found for `3191`, `CORE-2803`, `"WITH CHECK OPTION"`, or `CreateAlterViewNode`.

## Findings

- **nit** - DdlNodes.epp:12882-12890 - the loop keeps going after it finds a procedure, and it scans every context, including the inner contexts of derived tables pushed back from `derivedContext`, not just the view's single source. Harmless today (any such view is refused anyway, sometimes with this message instead of the more precise one), but a core developer would more likely ask the question positively of the resolved source: "the one stream is a table or view". Candidate, unverified for ORDER BY/FIRST wrappers: test the compiled rse instead of the context stack,
  ```cpp
  if (querySpec->dsqlFrom->items.getCount() != 1 ||
      !nodeIs<ProcedureSourceNode>(querySpec->dsqlFrom->items[0]) ||
      !nodeIs<RelationSourceNode>(rse->dsqlStreams->items[0]))
  ```
  or at minimum `break` once `fromProcedure` is set. Either is optional.
- **nit** - message choice: "Only one table allowed for VIEW WITH CHECK OPTION" for a single procedure reads oddly. Reusing an existing code avoids touching the message files, which is the right call for a fix; just mention it in the PR so nobody is surprised.
- **nit** - test.py: add `from pk.pp` (packaged procedure) and `from public.p` (schema-qualified), both crash on master and are fixed. For upstream, a short firebird-qa test (`bugs/gh_3191_test.py`: create procedure, `create view ... with check option` expecting SQLSTATE 42000 / isc_table_view_err) would help pcisar; offer it in the PR rather than require it.

No blockers, nothing should-fix.

VERDICT: merge as is
