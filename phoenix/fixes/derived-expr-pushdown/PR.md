# Pull request draft - not posted

**Title:** Fix #5169 - Regression since 2.5.3: excessive indexed reads when applying WHERE-filter to rows obtainded from DT and filtered column is result of some evaluation inside this DT
**From:** `andrevanzuydam/tina4-phoenix:fix/derived-expr-pushdown` (`1fa0c4de20`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5169, and finishes #4314 (CORE-3981) for derived tables; that one fixed views. Derived tables still check a filter on an expression column only after their own joins: in `select ... from (select r.rel_name, abs(r.id) id from rr r left join rf on ...) d where d.id = 0`, `abs(r.id) = 0` runs above the LEFT JOIN. firebird-qa's `bugs/gh_4314` shows the two plans side by side.

`DerivedFieldNode::genBlr` wraps every non-field derived column in `blr_derived_expr` (CORE-1246), and a `DerivedExprNode` is computable only when all the derived table's streams are active. The change leaves a column bare when it reads a field of the derived table's own contexts and nothing in it can have a value from NULL inputs (`possiblyUnknown()`), so it's already NULL when there's no row. Cursors (CORE-4488), anything with a DB_KEY (CORE-4528, CORE-4809), constants, LATERAL columns that only read an outer table, mapped aggregates and nested derived fields keep the wrapper.

#5169's second query goes from 875 page fetches to 143, with the first query's plan. On 2,000 rows joined to 40,000, the #4314 query through a derived table goes from 36,016 page fetches to 1,526, the same as the view.

## Testing

30 cases through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/derived-expr-pushdown)):
- every kind of derived column is NULL under an outer join with no row (arithmetic, concatenation, COALESCE, CASE, `IS NULL`, constants, LATERAL, nested, UNION, aggregates, window functions, RIGHT and FULL JOIN), and keeps its value when a row matches
- a cursor's expression column is NULL after `DELETE WHERE CURRENT OF`
- #5169's query and the #4314 query through a derived table get the view's plan; an expression index through it is still used

firebird-qa: the 232 tests with derived tables, LATERAL or cursors fail the same tests as master, apart from `bugs/gh_4314`, which pins the old derived-table plan. Its 6.x expectation is updated on my firebird-qa fork ([fix/derived-expr-pushdown](https://github.com/andrevanzuydam/firebird-qa/tree/fix/derived-expr-pushdown)); I'll open that PR in firebird-qa once this one is accepted. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
