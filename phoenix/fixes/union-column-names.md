# UNION result columns made of functions have no name (#6182)

**Upstream check (2026-12-06).** No upstream PR covers it and #6182 (2018) has no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `select rdb$get_context('SYSTEM', 'CURRENT_USER') from rdb$database` describes its column as RDB$GET_CONTEXT; the same select in a UNION describes it with an empty name and alias. The same for every function (UPPER, ABS, LPAD, stored functions), CAST, arithmetic (ADD), concatenation, COALESCE, CASE and subqueries - the names isql shows as headers and drivers use as column labels.

**Cause (read in source).** A UNION's columns are DsqlMapNodes, and `DsqlMapNode::setParameterName` names them only for aggregates, aliases, literals, DB_KEY, derived fields and fields. Any other expression got no name, while outside a UNION it names itself through its own `setParameterName`.

**Fix.** For any other expression `DsqlMapNode::setParameterName` asks the expression, so a UNION column gets the name the expression gets alone.

**Proof.** [test.py](union-column-names/test.py) compares each UNION's described names with its first SELECT alone:
- the issue's RDB$GET_CONTEXT, UPPER/ABS/LPAD, a stored function, CAST/ADD/CONCATENATION, COALESCE/CASE/a subquery
- unchanged: fields, literals, an aggregate
- red 1/6 on upstream `36fcb9c344`, [green 6/6](union-column-names/green-2026-12-06.md)
- firebird-qa: SUBSET_RESULT

**Not covered.** A UNION column that is an aliased field (`s as named`) still has an empty name with alias NAMED - the same on master, not touched.

**Branch.** `fix/union-column-names` (`71867ed0d0`), PR text in [PR.md](union-column-names/PR.md), not posted.
