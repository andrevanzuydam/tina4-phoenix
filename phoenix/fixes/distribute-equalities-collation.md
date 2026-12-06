# A predicate is copied across text fields with different collations (#6343)

**Upstream check (2026-12-06).** No upstream PR mentions #6343 or this copy. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** With `T_CI.ID` (UNICODE_CI) joined to `T_CS.ID` (UNICODE), `where t_ci.id like '%bc%'` (or `= 'abcd'`, or CONTAINING) is copied onto `T_CS.ID`, where it's case sensitive. The outer join loses T_CS's half of the row; the inner join loses the row.

**Cause (read in source).** `Optimizer::distributeEqualities` treats `a = b` as making `a` and `b` interchangeable and copies every predicate on one to the other. For text with different collations (or character sets) they aren't: equal under UNICODE_CI isn't equal under UNICODE.

**Fix.** `distributeEqualities` skips field equalities where both sides are text or blob and their text types differ. Same-collation joins still get the copy and its index.

**Proof.** [test.py](distribute-equalities-collation/test.py), UTF8:
- the issue's LEFT JOIN with LIKE, inner join, `=`, CONTAINING, another character set (WIN1252 PXW_INTL)
- unchanged: same-collation join results, a case-sensitive same-collation miss, and the plan still using both indexes
- [red 5/8](distribute-equalities-collation/red-2026-12-06.md) on upstream `36fcb9c344`, [green 8/8](distribute-equalities-collation/green-2026-12-06.md)
- firebird-qa: the 1,027 join and collation tests (953 run) fail the same 46 as master

**Branch.** `fix/distribute-equalities-collation` (`0222d42464`), PR text in [PR.md](distribute-equalities-collation/PR.md), not posted.
