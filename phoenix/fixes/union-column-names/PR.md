# Pull request draft - not posted

**Title:** Fix #6182 - Automatic name of the field for RDB$GET_CONTEXT is not generated in the union
**From:** `andrevanzuydam/tina4-phoenix:fix/union-column-names` (`71867ed0d0`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6182.

`DsqlMapNode::setParameterName` names a UNION's columns only for a few node kinds (aggregates, aliases, literals, DB_KEY, derived fields, fields). Functions, CAST, arithmetic, concatenation, COALESCE, CASE and subqueries get an empty name and alias, though alone they're described as RDB$GET_CONTEXT, UPPER, CAST, ADD, ...

The change: for any other expression it calls the expression's own `setParameterName`, so a UNION column is named as the expression is alone.

## Testing

6 cases comparing a UNION's described names with its first SELECT alone ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/union-column-names)). On master 5 fail; with the change all 6 pass.

firebird-qa: SUBSET_PR. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
