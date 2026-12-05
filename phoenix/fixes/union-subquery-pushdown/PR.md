# Pull request draft - not posted

**Title:** Fix #5267 - Optimizer does not use index when selecting from "unioned" view and WHERE-clause has comparison with result of singletone subquery
**From:** `andrevanzuydam/tina4-phoenix:fix/union-subquery-pushdown` (`d640567419`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5267.

`genDeliverUnmapped` copies a conjunct on a UNION's (or an aggregate's) mapped column into each branch when its other arguments are `unmappable()`. `SubQueryNode::unmappable` always returns false, so `v.x = (select ...)` stays above the union and every branch is read in full, where `v.x = 1` uses each branch's index.

The change: a subquery that doesn't read the shell stream doesn't depend on the mapping, so `SubQueryNode::unmappable` returns `!containsStream(shellStream)`. A subquery correlated with the union's own row still stays above. On 200,000 rows the issue's query goes from 205,894 page fetches to 3,480.

## Testing

20 checks through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/union-subquery-pushdown)):
- plans: the issue's query, the subquery on the left, `>=`, UNION DISTINCT, OR and IN with the subquery use each branch's index
- results unchanged for each shape, an empty subquery, subqueries correlated with an outer query or with the union's own row, a subquery reading the same view, HAVING with a subquery

On master 6 plans read every branch in full; with the change all 20 pass.

firebird-qa: the 346 tests with UNION or HAVING fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
