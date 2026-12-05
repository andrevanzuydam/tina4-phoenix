# Filters on a derived table's expressions aren't pushed into it (#5169, follow-up to #4314)

**Upstream check (2026-12-05).** #4314 (CORE-3981, closed) fixed this for views. Pavel noted afterwards that the statistics "flipped" and derived tables kept the bad ones, and firebird-qa's `bugs/gh_4314` still expects the weaker plan for the derived table in 6.x. **#5169** (2015, open) is this exact case: Pavel's two derived-table queries differ only by `abs()` on the filtered column, and dyemanov called it a regression from the CORE-4083 fix. No PR covers it. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** Measured with #5169's own queries on upstream: the plain column takes 82 page fetches, the `abs()` one 875, with its filter above the LEFT JOIN; with the fix the `abs()` query has the first one's plan and takes 143 (the rest is `abs()` not using the index on `RDB$RELATION_ID`). The general shape: `select * from (select r.rel_name, abs(r.id) id from rr r left join rf on ...) d where d.id = 0` checks `abs(r.id) = 0` only after the LEFT JOIN has fetched from `rf` for every `rr` row. The same select as a view checks it on `rr` first. Measured on 2,000 `rr` rows and 40,000 `rf` rows: 36,016 page fetches and 7-12 ms through the derived table, 1,526 fetches and under 1 ms through the view.

**Cause (read in source, then measured).**
- `DerivedFieldNode::genBlr` puts every derived column that isn't a plain field inside `blr_derived_expr` (CORE-1246), so it's NULL when the derived table has no row under an outer join. In the engine that's a `DerivedExprNode` over all the derived table's streams.
- `DerivedExprNode::computable` needs all those streams active, so a conjunct on the column can only go above the derived table's own joins.
- Views don't wrap a column that reads the view's streams (`FieldNode::pass1`), so their conjuncts are distributed.

**Fix.** In `DerivedFieldNode::genBlr`, a column is left bare when it reads a field of the derived table's own contexts and nothing in it can have a value from NULL inputs (`possiblyUnknown()`: COALESCE, CASE/IIF, `IS NULL`, subqueries, UDFs, aggregates). Such a column is already NULL without the wrapper when the derived table has no row. These keep the wrapper as before:
- cursors (`CTX_cursor`): after a positioned DELETE their record buffer still holds the old values, and the wrapper's record-number check is what returns NULL (CORE-4488)
- anything with a DB_KEY: left bare, the optimizer turns DB_KEY concatenation joins into DB_KEY lookups instead of a hash join (CORE-4528, CORE-4809)
- constants, columns that only read an outer table through LATERAL, mapped aggregates and nested derived fields

**First attempt, dropped (measured).** The first commit (`3ea6d9afdb`) dropped the wrapper in the engine, in `DerivedExprNode::pass1`. The firebird-qa subset caught three regressions: `core_4488` (cursor expression columns not NULL after a positioned DELETE) and `core_4528`/`core_4809` (DB_KEY concatenation joins changing from HASH to DB_KEY lookups). The engine can't tell a cursor or a DB_KEY concatenation apart there, so `1b62e3e2c3` reverts it and `1fa0c4de20` makes the decision in DSQL.

**Proof.** [test.py](derived-expr-pushdown/test.py), one database through isql:
- under an outer join with no row, every kind of derived column is NULL: abs(), arithmetic, concatenation, COALESCE, CASE, `IS NULL`, a constant, a field, LATERAL reading only the outer table and mixed, nested, UNION, aggregate, window function, RIGHT and FULL JOIN, the inner side of the derived table's own LEFT JOIN
- matched rows keep their values; a cursor's expression column is NULL after `DELETE WHERE CURRENT OF`
- plans: the #4314 query and an arithmetic column through a derived table get the view's plan (filter under the join), the view is unchanged, an expression index through the derived table is still used
- #5169's query as reported gets the filter under the join
- red 27/30 on upstream `36fcb9c344`, [green 30/30](derived-expr-pushdown/green-2026-12-06.md)

**firebird-qa (measured).** The 232 tests with derived tables, LATERAL or cursors fail the same tests as master, apart from `bugs/gh_4314`, which pins the old derived-table plan. Its 6.x expectation is updated on the firebird-qa fork ([fix/derived-expr-pushdown](https://github.com/andrevanzuydam/firebird-qa/tree/fix/derived-expr-pushdown), `f7851a90`): it passes with the change and fails on upstream.

**Not covered.** Only the conjunct placement changes; a column that's still wrapped (COALESCE and the rest) keeps the old plan, as it must. Views are untouched here; #5250 (`fix/view-outer-join-expr`) is the matching change for views and the two don't depend on each other.

**Branch.** `fix/derived-expr-pushdown` (`1fa0c4de20`), PR text in [PR.md](derived-expr-pushdown/PR.md), not posted.
