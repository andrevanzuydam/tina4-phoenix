# Pull request draft - not posted

**Title:** Fix #5250 - Incorrect result with VIEW and COALESCE
**From:** `andrevanzuydam/tina4-phoenix:fix/view-outer-join-expr` (`3734717d2e`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5250.

A view on the inner side of an outer join that finds no row returns a value instead of NULL for any column that is an expression over the view's own tables and turns NULL into something: COALESCE, CASE, IIF, `IS NULL`. The issue's case returns `'B'` from `coalesce(rdb$security_class, 'B')`. A derived table with the same select gives NULL.

`FieldNode::pass1` wraps a view column in a `DerivedExprNode` only when it doesn't reference the view's streams (CORE-1245). An expression that does reference them is left bare, relying on NULL in, NULL out. Derived tables wrap every column that isn't a plain field (`DerivedFieldNode::genBlr`, CORE-1246).

The change also wraps a view column that references the view's streams when `possiblyUnknown()` is true for it (COALESCE, DECODE, CASE/IIF, `IS NULL`, subqueries, UDFs, aggregates), the property the optimizer already uses for outer joins. Fields and other expressions stay bare, so filters on them are still pushed into the view (CORE-3981, firebird-qa `gh_4314`). Wrapping every non-field column, as derived tables do, broke that pushdown, which is why the rule is narrower. `Retrieval::checkIndexExpression` looks through the wrapper (CORE-4118), so expression indexes are still used.

## Testing

31 cases through isql in one database ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/view-outer-join-expr)):
- no matching row: COALESCE, CASE, IIF, `IS NULL`, nested views, a view over an inner join and over an outer join, RIGHT and FULL JOIN, an aggregate view
- the same columns when the row matches, a plain field, a constant, a concatenation, a derived table
- plans through the view keep the primary key and an expression index, also under a LEFT JOIN, and a filter on an `abs()` column stays under the view's join

On master 10 give a value instead of NULL; with the change all 31 pass. One million rows through a view's COALESCE and CASE columns take the same time with and without the change.

firebird-qa: the 371 tests that create views fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
