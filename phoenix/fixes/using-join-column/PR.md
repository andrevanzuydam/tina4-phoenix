# Pull request draft - not posted

**Title:** Fix #5327 - Sub-optimal plan for nested loops: fullscan occurs if column name is not prefixed by alias when joining with USING() clause
**From:** `andrevanzuydam/tina4-phoenix:fix/using-join-column` (`54900813b3`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5327.

An unqualified USING or NATURAL column becomes `COALESCE(left, right)`, so `... join t2 b using (x) where x = 0` can't use `t2`'s index on `x`, where `... on a.x = b.x where b.x = 0` can. On the issue's script with 200,000 rows that's 204,661 page fetches against 69,001.

Unless it's a FULL join, the COALESCE always equals one side: both sides are equal in an INNER join, and in a LEFT (RIGHT) join the right (left) side has no row when the other is NULL. The change uses that side (left for INNER and LEFT, right for RIGHT) when it's described exactly like the COALESCE: type, length, scale, character set, collation and nullability. Otherwise, and for FULL joins and columns already merged from a FULL join, it keeps the COALESCE.

One thing a client can see: where the COALESCE is replaced, the column's underlying name in the SQLDA is the real column instead of `COALESCE`, with its relation, as for a qualified reference. The alias, type, length and nullability are the same.

## Testing

24 checks through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/using-join-column)):
- plans: the issue's LEFT and INNER USING queries, NATURAL and RIGHT joins use the index; FULL keeps the COALESCE
- results for INNER, LEFT, RIGHT and FULL joins with NULL keys, mixed types and lengths, chains, NATURAL and GROUP BY
- described types of nine USING columns identical to master

On master 3 plans fail; with the change all 24 pass, and the issue's queries go from 204,661 page fetches to 68,215.

firebird-qa: the 121 tests with USING or NATURAL joins fail the same tests as master, apart from `bugs/core_4809`: its USING and NATURAL forms now get the same single HASH as its ON form instead of nested HASHes. Its 6.x expectation is updated on my firebird-qa fork ([fix/using-join-column](https://github.com/andrevanzuydam/firebird-qa/tree/fix/using-join-column)); I'll open that PR in firebird-qa once this one is accepted. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
