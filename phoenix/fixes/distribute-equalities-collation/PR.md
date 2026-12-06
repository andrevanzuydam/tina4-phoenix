# Pull request draft - not posted

**Title:** Fix #6343 - Outer join tables, on text columns with different collates (perhaps charsets too), may propagate wrong LIKE predicate
**From:** `andrevanzuydam/tina4-phoenix:fix/distribute-equalities-collation` (`0222d42464`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6343.

`Optimizer::distributeEqualities` copies a predicate on one side of `a = b` to the other side. When `a` and `b` are text with different collations that copy changes the result: `t_ci.id like '%bc%'` copied onto a UNICODE column becomes case sensitive, so the outer join loses the joined row's values and the inner join loses the row.

The change: field equalities between text (or blob) values of different text types aren't used for distribution. Same-collation equalities are distributed as before.

## Testing

8 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/distribute-equalities-collation)): the issue's LEFT JOIN with LIKE, inner join, `=`, CONTAINING, a different character set; same-collation results and plan (both indexes) unchanged. On master 3 fail; with the change all 8 pass.

firebird-qa: of the 1,027 join and collation tests, 965 run; they fail the same 46 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
