# Pull request draft - not posted

**Title:** Fix #5646 - Error reuse reference cursor if one of the query field is computed using a subquery
**From:** `andrevanzuydam/tina4-phoenix:fix/cursor-subquery-field` (`1f58ef4a62`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5646.

A cursor field computed by a subquery is generated again at each reference (`DerivedFieldNode::genBlr`), with the same context numbers, so the second `c.id_1` fails with "context already in use".

The change: before generating the value, the contexts its subqueries declare (tables, procedures, joins, derived tables, aggregates and window maps, UNION branches and the union's map) get new numbers. Their fields share the `dsql_ctx`, so they follow; contexts the value only refers to, like the cursor's table or one behind RDB$DB_KEY, are untouched. Evaluation is unchanged: each reference still runs the subquery, as the first one does today. No new BLR verb.

## Testing

20 checks through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/cursor-subquery-field)): the issue's procedure, two and three reads, a declared cursor, a positioned UPDATE, subqueries with an aggregate, UNION, window function, procedure, derived table, nested subquery, a GROUP BY cursor, RDB$DB_KEY beside the subquery, and plain cursor fields, derived tables and LATERAL unchanged. On master 16 fail; with the change all 20 pass.

A recursive CTE inside such a subquery still fails as before (its union shares one context number across several contexts); the test checks that.

firebird-qa: the 182 tests with cursors, LATERAL, CURRENT OF or derived tables fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
