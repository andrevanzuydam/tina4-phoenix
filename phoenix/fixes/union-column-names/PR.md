# Pull request draft - not posted

**Title:** Fix #6182 - Automatic name of the field for RDB$GET_CONTEXT is not generated in the union
**From:** `andrevanzuydam/tina4-phoenix:fix/union-column-names` (`648716a337`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6182. Also fixes #8543 (isql shows blank or second-SELECT names for unaliased UNION columns; with the change all are CONSTANT, measured with its two queries).

`DsqlMapNode::setParameterName` names a UNION's columns only for a few node kinds (aggregates, aliases, literals, DB_KEY, derived fields, fields). Functions, CAST, arithmetic, concatenation, COALESCE, CASE and subqueries get an empty name and alias, though alone they're described as RDB$GET_CONTEXT, UPPER, CAST, ADD, ...

The change: for any other expression it calls the expression's own `setParameterName`, so a UNION column is named as the expression is alone, looking through the CAST the UNION itself adds to unify types (now marked `artificial`).

## Testing

6 cases comparing a UNION's described names with its first SELECT alone ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/union-column-names)). On master 6 fail; with the change all 7 pass.

firebird-qa: the 340 tests with UNION or HAVING fail the same tests on master and with this change, apart from core_3091, whose expected output has the old blank header; a firebird-qa PR with the 6.x header is ready. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
