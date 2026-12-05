# A condition on a USING column can't use an index (#5327)

**Upstream check (2026-12-06).** No upstream PR covers it. On #5327 (2015) dyemanov wrote it's more or less as designed: the unqualified column is `COALESCE(A.X, B.X)`, which can't be evaluated on one stream, and he didn't see how it could be improved. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `select count(*) from t1 a join t2 b using (x) where x = 0` reads `t2` in full, where `... on a.x = b.x where b.x = 0` uses `t2`'s index. The same with LEFT, RIGHT and NATURAL joins. Measured with the issue's script on 200,000 rows: 69,001 page fetches qualified, 204,661-204,662 through the USING column.

**Cause (read in source).** `RseNode::dsqlPass` replaces an unqualified USING or NATURAL column with `COALESCE(left, right)` for every join type, as the standard defines it. A conjunct on a COALESCE of two streams can only be checked once both are read.

**Fix.** Unless it's a FULL join, that COALESCE always equals one side: in an INNER join both sides are equal, and in a LEFT (RIGHT) join the right (left) side has no row when the other side is NULL, since NULL matches nothing. So the column becomes that side (left for INNER and LEFT, right for RIGHT), when the side is described exactly like the COALESCE: same type, length, scale, character set, collation and nullability. Otherwise, and always for FULL joins and for columns already merged from a FULL join below, the COALESCE stays.

**Proof.** [test.py](using-join-column/test.py), one database through isql, compared with upstream:
- plans: the issue's LEFT and INNER USING queries, a NATURAL join and a RIGHT join use `t2`'s index like the qualified query; a FULL join keeps the COALESCE
- results: INNER, LEFT, RIGHT and FULL joins, NULL keys, conditions on the column from each side, `IS NULL`, INT with BIGINT, VARCHAR(5) with VARCHAR(10), chains of three, a FULL join followed by an INNER one, NATURAL, GROUP BY on the column
- the described type of nine USING columns is identical to upstream
- firebird-qa: the 121 tests with USING or NATURAL joins fail the same tests as master, apart from `bugs/core_4809`, which pins the nested HASH plans the COALESCE caused; with the change USING and NATURAL get the ON form's single HASH. Its 6.x expectation is updated on the firebird-qa fork ([fix/using-join-column](https://github.com/andrevanzuydam/firebird-qa/tree/fix/using-join-column), `f27c32fb`): it passes with the change and fails on upstream.
- red 21/24 on upstream `36fcb9c344`, [green 24/24](using-join-column/green-2026-12-06.md)

**What a client can see (measured).** Where the COALESCE is replaced, the column's underlying name in the SQLDA is the real column (`K`, `X`) instead of `COALESCE`, with its relation, as for a qualified reference. The alias, the type, the length and the nullability don't change. In this test that's 3 of the 9 described columns; the others keep the COALESCE because the sides differ in type or nullability.

**Branch.** `fix/using-join-column` (`54900813b3`), PR text in [PR.md](using-join-column/PR.md), not posted.
