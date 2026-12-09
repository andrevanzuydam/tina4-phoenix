# Review r1 - cursor-subquery-field (#5646, CORE-5373)

Branch `origin/fix/cursor-subquery-field`, net diff against `merge-base(origin/fix/cursor-subquery-field, upstream/master)`: one file, `src/dsql/ExprNodes.cpp` (+90), two static helpers and one call in `DerivedFieldNode::genBlr`.

## What the change does, as read from the source

A cursor is built through `PASS1_derived_table` with `querySpec = dsqlSelect->selectExpr` (a `SelectExprNode`, StmtNodes.cpp:1662 and :6831), so the `nodeAs<RseNode>(query)` test at pass1.cpp:1158 fails and a cursor never gets the virtual UNION that ordinary derived tables get when they hold a sub-select (pass1.cpp:1146-1167). Every `c.f` therefore reaches `DerivedFieldNode::genBlr` and `GEN_expr(value)` emits the subquery again with the same context numbers; `par_context` (par.cpp:896-906) rejects the second one with `isc_ctxinuse` unless `csb_reuse_context` is on (only inside FETCH INTO, StmtNodes.cpp:1399). The patch gives the contexts declared inside the value's subqueries fresh numbers from `dsqlScratch->contextNumber` before each generation. Since the `dsql_ctx` objects are shared by pointer with their field nodes, everything inside the subquery follows. Derived-table contexts (> MAX_UCHAR, pass1.cpp:464) and the recursive union context are left alone. Ordinary derived tables and LATERAL are unaffected in practice: their outer references land on a `DsqlMapNode`, which has no dsql children, so the walk stops there.

Generation order checked: `ForNode::genBlr` (StmtNodes.cpp:6892) emits the rse, then INTO (through the derived fields, so through the patched path too), then the body; DECLARE CURSOR comes before the body. No consumer emits the old numbers after a renumber, and nothing reads `ctx_context` again after generation (aliases are used for parameter names and debug info). DSQL compile is single-threaded per statement and the `dsql_ctx` objects live in the statement pool, so no other thread touches them. No open/close pairs or attachments are involved, and nothing a debug build would assert on.

## Findings

### 1. blocker - EXISTS / IN / ANY / ALL / SINGULAR subqueries are not renumbered
`src/dsql/ExprNodes.cpp:8959` (branch) - `renumberInnerContexts` only starts a renumber at `SubQueryNode`. A boolean subquery is a `RseBoolNode` with its own `dsqlRse` (BoolNodes.h:275-280, emitted by `GEN_rse` in BoolNodes.cpp:1983). The walk goes down into that `RseNode` and its children, but never calls `renumberDeclaredContexts` on it, so its FROM contexts keep their numbers. Cursor fields such as

```sql
for select t.id, iif(exists(select 1 from t2 where x = t.id), 1, 0) as f from test t as cursor c do
  r = c.f + c.f;
-- or: case when t.id in (select x from t2) then 1 else 0 end as f
-- or: (select 1 from rdb$database where exists(select 1 from t2 where x = t.id)) as f
```

should still fail with "context already in use" at the second `c.f`. I didn't run it: this comes from the source, since the walker has no branch for `RseBoolNode`. It is the same bug in the same code path, and `IN (select ...)` is common.
Change: handle the boolean form too, e.g.

```cpp
if (const auto subQuery = nodeAs<SubQueryNode>(node))
	renumberDeclaredContexts(dsqlScratch, subQuery->rse);
else if (const auto rseBool = nodeAs<RseBoolNode>(node))
	renumberDeclaredContexts(dsqlScratch, rseBool->dsqlRse);
```

Add test cases for EXISTS, IN (select), `= ANY (select)` and SINGULAR, both at the top of the field and nested inside a scalar subquery's WHERE.

### 2. should-fix - renumbering on the first reference spends contexts the old code didn't
`src/dsql/ExprNodes.cpp:9026` - the renumber runs before every generation, the first included. The issue's procedure shows that a single reference compiled fine before (the cursor's select list is never emitted on its own). Now even a field read once gets a second set of numbers, and the numbers allocated in pass1 are never emitted. In a large PSQL module (one `contextNumber` per compiled statement) with many `AS CURSOR` loops over subquery fields, a body that compiled before can now cross 255 and fail in `GEN_stuff_context` with `isc_too_many_contexts` (gen.cpp:735). That is a regression for code that works today.
Change: renumber only when the rse is emitted a second time. You can't count `DerivedFieldNode` references for this, because FOR ... INTO also generates the fields through `DerivedFieldNode::genBlr`. Track the generation itself instead: a `generated` mark on the `RseNode`, or a `SortedArray<const RseNode*>` on `DsqlCompilerScratch`, set in `SubQueryNode::genBlr` / `RseBoolNode::genBlr` (or in `GEN_rse` for a subquery rse), renumbering that rse's declared contexts when it is already set. That puts the fix where the double emission happens and covers every caller. `PercentileAggNode::dsqlCopy` (AggNodes.cpp:2441-2447) had to work around the same `isc_ctxinuse` with a second `doDsqlPass`, so this is a recurring hazard, and the local `DerivedFieldNode` hook would also go away.

### 3. should-fix - the union map-context lookup is copied from `UnionSourceNode::genBlr`
`src/dsql/ExprNodes.cpp:8908-8921` duplicates `src/jrd/RecordSourceNodes.cpp:2517-2537` (first select item, unwrap `DerivedFieldNode`, unwrap `CastNode`, take `DsqlMapNode::context`). If one copy changes and the other doesn't, the renumber silently misses the union's context (the copy returns quietly when `mapNode` is null, where genBlr asserts and raises).
Change: one helper, e.g. `dsql_ctx* UnionSourceNode::dsqlGetMapContext() const` in RecordSourceNodes.cpp, used by both `genBlr` and the renumber.

### 4. should-fix - the PR text should answer the design objection in the issue
The issue thread has asfernandes saying it is "impossible to fix this bug without new blr verb" (no new verb was added) and that cloning the subqueries per use is not possible because the contexts are lost; dyemanov suggested materializing. This patch re-emits the subquery with fresh contexts, which amounts to a BLR-level clone. It keeps today's semantics (each reference re-evaluates, as the first one does) and so doesn't touch the stable-cursor question. The PR description should say that plainly and why the virtual UNION wasn't used (it breaks WHERE CURRENT OF, per the issue). Otherwise the first core reply will be that question.

### 5. should-fix - tests
`phoenix/fixes/cursor-subquery-field/test.py` covers the reported case, red before (4/20, recorded in red-2026-12-06.md) and green after (20/20). It has no case for finding 1, though, and nothing near the context limit for finding 2. For upstream, a firebird-qa test is needed: none exists for GH-5646 / CORE-5373 (`tests/bugs/core_5646_test.py` is a different CORE-5646, a parse-error memory leak). Suggest `tests/bugs/gh_5646_test.py` with the issue's procedure (both IFs), a two-reference EXECUTE BLOCK, and an EXISTS / IN variant.

### 6. nit - table-valued function inputs are not walked
`src/dsql/ExprNodes.cpp:8948-8949` walks `ProcedureSourceNode::inputSources` but not `TableValueFunctionSourceNode::inputList` (RecordSourceNodes.h, `NestConst<ValueListNode> inputList`). A subquery passed to UNLIST(...) inside the field's subquery would keep its numbers. Add the matching branch.

### 7. nit - comment and naming style
`src/dsql/ExprNodes.cpp:9024-9025` - the team cites issues as "(see #5646)", not "CORE-5373". `ValueExprNode* mapItem` and the `for (auto windowMap ...)` / `for (auto clause ...)` loop variables can be `const auto`, per the `const` habit.

### Recursive CTE (noted, not a finding)
A recursive CTE inside such a subquery still fails as before, because `recursiveCtxId` is shared and left alone. The test pins this and the PR draft says so. Acceptable as a known limit.

## Upstream and QA
- No upstream PR for 5646 / 5373 / `DerivedFieldNode` (`gh pr list --search` returns only unrelated #9313 and #9177). The issue is still open, and `DerivedFieldNode::genBlr` on upstream/master is unchanged.
- No firebird-qa test pins the current error. Stored BLR for procedures that compiled before changes only in context numbers, which is harmless.
- Behaviour change: none in evaluation. Only previously failing statements now compile, plus the extra context use from finding 2.

VERDICT: merge after fixes
