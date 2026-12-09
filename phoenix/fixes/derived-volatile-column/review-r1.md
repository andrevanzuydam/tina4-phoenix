# Review r1 - derived-volatile-column (fix/derived-volatile-column, c1bfca6a22)

Issues: #2667 (CORE-2240), #6061 (CORE-5798), #8743. Diff: `src/dsql/pass1.cpp` +39/-1, `src/jrd/RecordSourceNodes.cpp` +4/-1.

## What it does

1. `PASS1_derived_table`: a non-recursive derived table whose select list holds `GenIdNode` (GEN_ID / NEXT VALUE FOR) or a `SysFuncCallNode` without `SysFunction::DETERMINISTIC` (GEN_UUID, RAND, RDB$GET_TRANSACTION_CN, RDB$SET_CONTEXT, RDB$RESET_CONTEXT, RSA_PRIVATE, RSA_PUBLIC) is wrapped in a one-branch UNION ALL, the path a select list with a subquery already takes. The map materialises the value once per row.
2. `genDeliverUnmapped`: a conjunct isn't copied into a union branch or into an aggregate's WHERE when the mapped value isn't `deterministic()`.

Both parts are needed: part 1 stops the double evaluation in the select list, part 2 stops the WHERE testing a fresh evaluation in the delivered copy. The red/green runs (13 of 19 fail on master, 19 of 19 pass on the branch) match the issues' queries.

## Checked and fine

- PSQL cursors (`DECLARE CURSOR`, `FOR SELECT ... AS CURSOR`) also go through `PASS1_derived_table`, but there `input->querySpec` is `SelectNode::selectExpr`, a `SelectExprNode`, so `nodeAs<RseNode>(query)` is null and nothing is wrapped. `WHERE CURRENT OF` and `WITH LOCK` (which the union path would drop, `pass1_union(..., false, false, 0)` ignores `select`) are not affected. core_4379 and core_2817 (cursors + GEN_ID/GEN_UUID + CURRENT OF) stay on the old path.
- Recursive CTEs: the change sits in the non-recursive branch only; a recursive CTE already has a map.
- Every non-deterministic system function is a parser token (`parse.y` 9682-9709), so it reaches `findVolatileValue` as a `SysFuncCallNode`, never as a `UdfCallNode`.
- Subqueries inside the select list: `findVolatileValue` stops at `KIND_REC_SOURCE`, and `SubSelectFinder` short-circuits first.
- Threads: compile-time only, no shared state.
- Upstream: no PR for 2667, 6061, 8743 or 2240 (`gh pr list --state all`); no commit on upstream/master touching the two files since the merge base; no firebird-qa test for any of the three issues.

## Findings

### should-fix 1 - `genDeliverUnmapped` now also stops delivery for non-DETERMINISTIC stored functions, UDFs and PSQL variables
`src/jrd/RecordSourceNodes.cpp:5258-5259`

`ExprNode::deterministic()` is false for `UdfCallNode` unless the function is declared DETERMINISTIC (`ExprNodes.cpp:13519`), and always false for `VariableNode` (`ExprNodes.h`, VariableNode). Most stored functions are not declared DETERMINISTIC. So a view like

```sql
select * from (select dept_of(x) d, count(*) c from t group by 1) where d = 5
```

used to get `dept_of(x) = 5` pushed into the aggregate's WHERE (filter before grouping); now the filter runs after the GROUP BY over every group. The same for UNION ALL views whose columns are function calls. Results are unchanged, plans and cost are not. The PR text says "stored functions and UDFs not declared DETERMINISTIC are left alone", which is true for part 1 and false for part 2.

Change: use the same notion of "volatile" in both parts. Either a JRD-side helper that matches pass1 (GenIdNode, SysFuncCallNode with `!function->isDeterministic()`), or keep `deterministic()` and say so in the PR, with a plan test that pins the new behaviour for a non-DETERMINISTIC stored function in a GROUP BY view. The narrow form is the smaller behaviour change and the easier review.

### should-fix 2 - the PR claims #8743 but the test has no MERGE or INSERT ... SELECT case
`phoenix/fixes/derived-volatile-column/test.py` CASES

#8743 is MERGE ... USING (select NEXT VALUE FOR ...) RETURNING, and asfernandes' comment on it is `INSERT INTO ... select * from (select NEXT VALUE FOR ... id ...) x where x.id > 0 returning testid` (sequence incremented twice). Neither statement is in test.py. Add both: one value taken per row, RETURNING equal to the stored value, `gen_id(g, 0)` after equal to the row count.

### should-fix 3 - wrapping takes the derived table out of join ordering; only a constant predicate is tested
`src/dsql/pass1.cpp:1191-1196`; test.py PLANS

The existing comment says a UNION "can't be used in deciding the JOIN order". `index-beside-gen-id` checks `d.id = 2`, a constant. A join on key, `from a join (select id, gen_id(g, 1) f from t) d on d.id = a.id`, used to merge T into the outer join; now it is a union stream. `FieldNode::unmappable` is true, so the join condition should still be delivered into the branch and use the index when the union is the inner stream, but that is a suspicion until a plan shows it. Add that plan case (and a LATERAL derived table with GEN_ID, which also takes the union path now). Of the non-deterministic system functions, RDB$SET_CONTEXT in derived tables is the one used in real code; those derived tables change plan with this patch.

### should-fix 4 (suspicion) - SQLDA relation names of plain columns next to GEN_ID
`src/dsql/pass1.cpp:1191-1196`

A plain column of a merged derived table (`select * from (select id, gen_id(g, 1) f from t)`) describes with RELNAME T today. Through the union map it may describe without it, as the subquery case does. Client libraries (IBX, FIBPlus, FireDAC) use RELNAME to build update SQL. Not verified (no build here): check with `set sqlda_display on` before and after and either confirm unchanged or name it in the PR.

### nit 1 - delivered conjunct can still carry its own GEN_ID
`src/jrd/RecordSourceNodes.cpp:5265-5268`

Only the mapped side is checked. `where d.id = gen_id(h, 1)` is copied into the branch with the GEN_ID, so it is evaluated in the branch and again above. Pre-existing, but it is the same mistake one line down and the PR claims one call per row "with a WHERE". Check the non-mapped children too, e.g. `okNode = children[indexArg]->unmappable(map, shellStream) && children[indexArg]->deterministic(tdbb)`, or skip the whole conjunct up front when `!boolean->deterministic(tdbb)` and test the mapped value as now.

### nit 2 - pass `tdbb` instead of `JRD_get_thread_data()`
`src/jrd/RecordSourceNodes.cpp:5259`

Both callers (`AggregateSourceNode::compile`, `UnionSourceNode::compile`) have `tdbb`. Add `thread_db* tdbb` as the first parameter of `genDeliverUnmapped` (and its recursive call at 5132) as the file does elsewhere.

### nit 3 - `foundSubSelect` no longer says what it holds
`src/dsql/pass1.cpp:1191`

It is now "wrap in a union". Rename (`const bool wrapInUnion = ...`) and make it const with the initialisation inline:

```cpp
const auto queryNode = nodeAs<RseNode>(query);
const bool wrapInUnion = queryNode &&
	(SubSelectFinder::find(dsqlScratch->getPool(), queryNode->dsqlSelectList) ||
	 findVolatileValue(queryNode->dsqlSelectList));
```

### nit 4 - comment cites the Jira key
`src/dsql/pass1.cpp:1190`

Use the GitHub number as the team does: "(see #2667)". Also `const ExprNode*` for `findVolatileValue`'s parameter if `getChildren` allows it (it is const).

### nit 5 - design dispute on #2667 not acknowledged
On #2667 AlexPeshkoff closed it Won't Fix and hvlad asked whether the standard requires it; asfernandes reopened it citing SQL:2008 7.12. The PR quotes asfernandes only. One sentence naming the disagreement and the SQL:2008 rule saves a round on review. Also note that views created before the change keep their old BLR until re-created (gh_1708's view is this shape), so behaviour depends on when a view was created.

## Tests

- test.py is red before (13/19) and green after (19/19), and tests the fix. Gaps: findings 2 and 3 above.
- Upstream needs a firebird-qa test, `tests/bugs/gh_2667_test.py`, with the #2667 query, the #6061 WHERE, the #8743 MERGE and the INSERT ... RETURNING case, checking `gen_id(g, 0)` after each.
- firebird-qa tests touched by the shape: bugs/gh_1708_test.py (view over `select gen_id(g,1) ... from rdb$relations`, expects the generator untouched under `where 1 = 0`); bugs/core_4379_test.py and bugs/core_2817_test.py (cursors, shown above to stay on the old path). The PR reports the 573 related tests unchanged; full suite and CI still placeholders (QA_RESULT, CI_RESULT) in PR.md.

VERDICT: merge after fixes
