# Pull request draft - not posted

**Title:** Fix #5140 - CREATE OR ALTER VIEW and column type (domain) bug
**From:** `andrevanzuydam/tina4-phoenix:fix/view-shared-implicit-domain` (`a04b9a033c`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5140.

A view's expression column has an implicit domain RDB$n, and a view on that view takes the same RDB$n as its column's field source. When ALTER VIEW turns the expression into a plain column, `CreateAlterViewNode` erases RDB$n while the other view still uses it, and the commit fails: "cannot delete DOMAIN RDB$1, there are 1 dependencies". UNION columns hit the same.

The change: the column is modified first, and the old domain is then removed with `DropRelationNode::deleteGlobalField`, which (as for DROP VIEW) only erases an implicit domain no field, parameter or argument uses any more. The dependent view keeps the domain; dropping it later removes it.

## Testing

9 cases through isql and gbak ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/view-shared-implicit-domain)): the issue's views and the UNION shape commit and read correctly, two dependents, the domain is removed when unused or when the dependent view is dropped, expression to expression unchanged, backup and restore. On master 7 fail; with the change all 9 pass.

firebird-qa: the 190 tests with ALTER VIEW, CREATE OR ALTER VIEW or RECREATE VIEW fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
