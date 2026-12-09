# Review r1 - view-outer-join-expr (#5250, CORE-4959)

Branch `origin/fix/view-outer-join-expr` (3734717d2e), one hunk in `src/dsql/ExprNodes.cpp` `FieldNode::pass1`:
`if (!view_refs)` becomes `if (!view_refs || sub->possiblyUnknown())`, so a view column that references the view's
streams and may turn NULL into a value gets the same `DerivedExprNode` wrapper (evaluated only when a view base
stream has a valid `rpb_number`) that CORE-1245 gave to columns that don't reference the view streams.

Not built, not run. Everything below is read from the source; the plan claims in finding 1 are inference.

## What holds

- Fixes the reported case and the obvious relatives: `CoalesceNode`, `DecodeNode`, `ValueIfNode`, `AggNode`,
  `SubQueryNode`, `UdfCallNode` (UDFs and PSQL functions), `MissingBoolNode`, `RseBoolNode`, and `ComparativeBoolNode`
  for `blr_equiv` all return `possiblyUnknown() == true`, and `ExprNode::possiblyUnknown` (ExprNodes.cpp:418)
  propagates through children, so CAST/arith/concat around them are caught too.
- `possiblyUnknown()` is called on the copied but not yet pass1'd `sub`. For nested views `sub` is a `FieldNode` of
  the inner view (returns false), so the outer level stays bare and the inner level's own `FieldNode::pass1` wraps
  it - correct, and the test's nested-view case covers it.
- `DerivedExprNode::pass1` expands the view stream to all base streams (`expandViewStreams`, ExprNodes.cpp:127) and
  `execute` evaluates if any of them is valid. That is the right "does the view row exist" test, including a column
  over the null-extended side of the view's own outer join (test case inner-side-of-view-join). Every record source
  that can sit under a view sets `rpb_number` valid on fetch: table scans, `ProcedureScan.cpp:253`,
  `Union.cpp:133`, `AggregatedStream.cpp:431`, `WindowedStream.cpp:1382`, `RecursiveStream.cpp:224`,
  `VirtualTableScan.cpp` (`increment()` + `setValid(true)`). So no "always NULL" regression for views over
  procedures, unions, aggregates, windows or MON$ tables.
- Trigger / view-update contexts return early above (`csb_view_update | csb_trigger`), so OLD/NEW and RETURNING
  through views are untouched.
- Compile-time only; no shared state, no thread concerns.
- Expression indexes: `Retrieval::checkIndexExpression` (Retrieval.cpp:951) already looks through `DerivedExprNode`
  (CORE-4118, firebird-qa `bugs/core_4118_test.py`).
- Upstream: issue still open, no PR mentions 5250 or 4959, `upstream/master` still has `if (!view_refs)` and no
  later commit touches this function.

## Findings

### 1. should-fix - pushdown regression for possibly-unknown columns of multi-stream views (CORE-3981 class)
`src/dsql/ExprNodes.cpp:7026`. The wrapper's stream list is the whole view (`internalStreamList.add(stream)`,
expanded to every base stream). For a single-table view that is the same stream the expression already uses, so
nothing changes. For a view over a join it adds streams the expression does not reference, and
`DerivedExprNode::computable` (ExprNodes.cpp:5320) then needs all of them active. Take the firebird-qa
`bugs/gh_4314_test.py` view with `coalesce(r.id, 0)` in place of `abs(r.id)`: before, `where id = 0` referenced only
`r` (the preserved side of the view's LEFT JOIN) and was pushed onto `RR` under the join; now it references
`{r, rf}` and lands in a Filter above the Nested Loop Join - exactly the derived-table plan that gh_4314 shows as
the bad one. The same loss hits an expression index on `coalesce(t2.s, 'B')` when the view joins t2 to anything
else, since the conjunct is no longer computable on t2 alone. The branch's own test only pins pushdown for
`abs()` (not possibly-unknown), so it can't see this.
Concrete change, either:
- narrow the wrapper to the view streams that decide whether the view row exists - for an inner join any one
  stream, for a LEFT JOIN the preserved side (`rse_relations[0]` recursively), for FULL JOIN both - e.g. a helper
  next to `expandViewStreams` that walks `rel_view_rse` by `rse_jointype`. `coalesce(r.id, 0)` then wraps on `{r}`
  and keeps its pushdown, and v5's `coalesce(t3.d, 'L')` wraps on `{t2}` and still gives 'L'; or
- keep the change as is, but add a plan case to test.py for a possibly-unknown column of a two-table view, and say
  in the PR that such columns now plan like derived-table columns (the CORE-1246 trade-off) - a reviewer like
  dimitr will ask.

### 2. should-fix - sibling: `BLOB_APPEND` slips past `possiblyUnknown()`
`src/jrd/SysFunction.cpp` `evlBlobAppend` (~line 2413) skips NULL arguments and returns a blob when any argument
is non-NULL, so `blob_append(s, 'x')` gives a value from NULL input. `SysFuncCallNode` has no `possiblyUnknown`
override, so the view column stays bare and the #5250 bug remains for it. The same hole affects the optimizer's
existing outer-join check (`Optimizer.cpp:785`), so the cause is in `SysFuncCallNode`, not in this hunk. Either
add a `SysFuncCallNode::possiblyUnknown()` returning true for functions that don't propagate NULL (BLOB_APPEND at
least; audit the `evl*` functions), as a separate commit/PR, or name the gap in this PR. Add a test case either way.

### 3. should-fix - no firebird-qa test
Upstream end-to-end tests go to firebird-qa. Add `tests/bugs/gh_5250_test.py` with the issue's script plus a
CASE/IIF column and a no-match LEFT JOIN, expected `<null>` (6.x and 5.x outputs), and ideally the plan case from
finding 1. The fork's test.py is good (red 10/31 on master, green 31/31 recorded in red/green-2026-12-05.md) but
it doesn't go upstream.

### 4. nit - comment style
ExprNodes.cpp:7021-7026. The new comment is separated from the `if` by a blank line (the existing "ASF:" comment
sits directly on its code; "no stray blank lines"), and the existing comment "If the view field doesn't reference
any of the view streams, evaluate it based on the view dbkey - CORE-1245" now describes only half of the
condition. Fold both into one comment above the loop or the `if`, issue numbers as "(see #5250)", e.g.:

```cpp
		// Evaluate the view field based on the view dbkey if it doesn't reference any of the
		// view streams (CORE-1245) or may have a value when they have no row, so an outer join
		// that finds no view row returns NULL (see #5250). Other expressions stay bare, so their
		// conjuncts are still distributed into the view (CORE-3981).
		if (!view_refs || sub->possiblyUnknown())
```

### 5. nit - PR draft placeholders
PR.md still has `QA_RESULT` and `CI_RESULT`; fill them before posting. The "one million rows, same time" claim
should say which build and how it was timed, or go.

## Checklist
1. Fixes the issue: yes for the reported case and every node that reports `possiblyUnknown`; gap for BLOB_APPEND (2).
2. Threads: n/a (compile-time).
3. Siblings: `SysFuncCallNode` (2); derived tables already wrap (CORE-1246); table computed fields always wrap.
4. Behaviour change: plans for possibly-unknown columns of multi-stream views (1); gh_4314 itself uses abs() and is
   unaffected; no firebird-qa test found that pins the old wrong result.
5. Style: (4).
6. Test: yes, red before / green after; firebird-qa test needed (3).
7. Upstream: not fixed, no PR.

VERDICT: merge after fixes
