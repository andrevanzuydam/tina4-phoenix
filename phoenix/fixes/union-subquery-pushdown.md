# A UNION view ignores its indices when compared with a subquery (#5267)

**Upstream check (2026-12-06).** No upstream PR covers it. #5267 (2015) is assigned to dimitr with no reply; Sean linked it to #1476 (CORE-4049), which is a different limit (unions lead the join order, as in #5217). `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `select * from v where v.x = 1` on a UNION view uses each branch's index; `... where v.x = (select h.x from thead h order by id desc rows 1)` reads every branch in full. The same for `>=`, the subquery on the left, a UNION DISTINCT view, and an OR or IN list that contains the subquery. Measured on 200,000 rows: 205,894 page fetches and 74 ms, against 3,480 and 1 ms once it's pushed.

**Cause (read in source).** `genDeliverUnmapped` copies a conjunct on a UNION's (or an aggregate's) mapped column into each branch's WHERE when every other argument is `unmappable()`. Fields and literals are; `SubQueryNode::unmappable` always answers false, so any comparison with a subquery stays above the union and is checked on every row.

**Fix.** `SubQueryNode::unmappable` answers true when the subquery doesn't read the shell stream (the UNION or aggregate itself). Such a subquery doesn't depend on the mapping, and a delivered conjunct already shares its other arguments with the original, as fields of other streams do. A subquery that reads the shell stream, for example correlated with the union's own row, still stays above.

**Proof.** [test.py](union-subquery-pushdown/test.py), one database through isql:
- plans: the issue's query, the subquery on the left, `>=`, UNION DISTINCT, OR and IN with the subquery all use each branch's index, as the literal does; an aggregate view keeps its index
- results unchanged: counts and sums for each shape, an empty subquery, a subquery correlated with an outer query, a subquery that reads the same union view, one correlated with the union's own row, and HAVING with a subquery
- firebird-qa: the 346 tests with UNION or HAVING fail the same tests as master
- red 14/20 on upstream `36fcb9c344`, [green 20/20](union-subquery-pushdown/green-2026-12-06.md)

**Not covered.** Only the delivery into branches changes; the original conjunct is still checked above the union, as for literals. #1476's join-order limit is untouched.

**Branch.** `fix/union-subquery-pushdown` (`d640567419`), PR text in [PR.md](union-subquery-pushdown/PR.md), not posted.
