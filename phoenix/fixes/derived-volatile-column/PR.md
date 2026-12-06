# Pull request draft - not posted

**Title:** Fix #2667 - wrong selection on gen_id ?
**From:** `andrevanzuydam/tina4-phoenix:fix/derived-volatile-column` (`c1bfca6a22`) **into** `FirebirdSQL/firebird:master`

---

Fixes #2667. Also fixes #6061 (the same WHERE on a GEN_ID column, measured 2, 4, 6, 8, 10 instead of 3, 5, 7). And #8743 (MERGE ... USING (select NEXT VALUE FOR ...) returned 5 for a source row of 6; with the change RETURNING and the source agree and each statement takes one value).

DSQL merges a simple derived table into the outer query, so a column like `gen_id(g, 1) as f` is evaluated at each reference: `select f, f` gives 2 and 1, and `where mod(f, 2) = 0` returns odd values, as the WHERE tests another evaluation than the one returned. As asfernandes quoted (SQL:2008 7.12), a derived table's column is evaluated once per row.

The change, in two parts:
- `pass1.cpp`: a derived table whose select list holds GEN_ID, NEXT VALUE FOR or a system function not marked deterministic (RAND, GEN_UUID, ...) is wrapped in a one-branch UNION ALL, as is already done for a select list with a subquery, so the column is computed once into the map.
- `genDeliverUnmapped`: a conjunct isn't delivered into a union branch or an aggregate's WHERE when its mapped value isn't `deterministic()`; it's still checked above on the mapped value. This also fixes the subquery case that was already wrapped (`where f > 0` called GEN_ID twice per row).

Deterministic derived tables are merged as before; stored functions and UDFs not declared DETERMINISTIC are left alone, as wrapping them would take many derived tables out of join ordering.

## Testing

19 checks through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/derived-volatile-column)): the issue's queries, NEXT VALUE, RAND, GEN_UUID, expressions, per row, CTE, join, one GEN_ID call per row with and without a WHERE, the already-wrapped subquery case, unchanged deterministic columns, and the index on a deterministic column next to GEN_ID still used. On master 13 fail; with the change all 19 pass.

firebird-qa: the 573 tests with GEN_ID, NEXT VALUE, RAND, GEN_UUID, UNION or HAVING fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

A view's column made of GEN_ID still changes at each reference (views are expanded by the engine); not covered here.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
