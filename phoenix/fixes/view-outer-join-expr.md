# A view's COALESCE survives an outer join that finds no row (#5250)

**Upstream check (2026-12-05).** No upstream PR or other issue covers it; #5250 (2015) has no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it, and the wrong result is there too (18/28, same as master `9ee1900666`).

**Problem.** A view on the inner side of a LEFT, RIGHT or FULL JOIN that finds no row should give NULL in every column, as a table or a derived table does. A view column that is an expression over the view's own tables keeps a value instead whenever that expression turns NULL into something: COALESCE, CASE, IIF, `IS NULL`. The issue's own case returns `'B'` from `coalesce(rdb$security_class, 'B')` for a row that isn't there. Wrong results, no error. ([red](view-outer-join-expr/red-2026-12-05.md): 10 of 11 no-match shapes wrong.)

**Cause (read in source, then measured).**
- `FieldNode::pass1` expands a view column into the view's own expression. For a column that doesn't reference the view's streams (a constant), it wraps that expression in a `DerivedExprNode` on the view stream (CORE-1245), and the node gives NULL when none of those streams has a row.
- A column that does reference the view's streams is left bare, on the idea that its fields go NULL and the expression follows. That holds for `s || 'x'`, not for COALESCE, CASE, IIF or `IS NULL`.
- Derived tables don't have the gap: `DerivedFieldNode::genBlr` wraps every column that isn't a plain field (CORE-1246). Measured: the same COALESCE through a derived table gives NULL.

**Fix.** In `FieldNode::pass1`, a view column that references the view's streams is also wrapped in the `DerivedExprNode` when `possiblyUnknown()` says it may have a value from NULL inputs - COALESCE, DECODE, CASE/IIF, `IS NULL`, subqueries, UDFs, aggregates. That's the property the optimizer already uses to keep such conjuncts out of an outer join's inner side. Plain fields, DB_KEY and expressions like `abs(r.id)` or `s || 'x'` stay bare, so nothing changes for them. `Retrieval::checkIndexExpression` looks through a `DerivedExprNode` (CORE-4118), so an expression index under the view is still matched.

**First attempt, dropped (measured).** The first commit (`8a6fde1732`) wrapped every column that isn't a plain field, as derived tables do. The view subset of firebird-qa caught a plan change in `gh_4314` (CORE-3981): a filter on the view's `abs(r.id)` column moved from under the view's join to above it, because a wrapped expression is computable only once all the view's streams are active. Views would have lost a pushdown they have and derived tables don't. The second commit (`3734717d2e`) narrows the wrap to `possiblyUnknown()`, and the test has that plan as a case.

**Proof.** [test.py](view-outer-join-expr/test.py), one database through isql:
- no matching row, each must be NULL: the issue's case, COALESCE, CASE, IIF, `IS NULL`, a view on a view, a view over an inner join and one over an outer join, RIGHT and FULL JOIN, an aggregate view
- controls: the same columns when the row does match (`'B'`, `'x'`, `'N'`, TRUE, NULLIF), a plain field, a constant, a concatenation, a derived table, the view used directly and in a WHERE
- `abs()` through a view, matched and unmatched
- plans: the primary key and an expression index (`upper(s)`) through the view, alone and under a LEFT JOIN, keep their index; a filter on the view's `abs()` column stays under the view's join (gh_4314's shape)
- red 21/31 on master and on upstream `36fcb9c344`, [green 31/31](view-outer-join-expr/green-2026-12-05.md)

**Cost (measured).** On the first version, which wraps the same COALESCE and CASE columns as this one: one million rows through a view, a COALESCE filter and a CASE sum, run twice on each engine: 0.135-0.138 s and 0.110-0.113 s on master, 0.135-0.138 s and 0.113-0.115 s with the fix. Within noise.

**Not covered.** The view column wrapped is evaluated against the view's streams as one set: it's NULL only when none of them has a row. A view whose own body is an outer join (`v5` in the test) gives the expression's value when its outer side has a row, which is right. Stored view BLR doesn't change; this is all at compile time.

**Branch.** `fix/view-outer-join-expr` (`8a6fde1732`, `3734717d2e`), PR text in [PR.md](view-outer-join-expr/PR.md), not posted.
