# ORDER BY a case-insensitive column, then another, ignores the second (#6196)

**Upstream check (2026-12-06).** No upstream PR covers it; #6196 (2018), livius2 agreed it's wrong. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** Rows (1,'a'), (2,'A'), (3,'a') with `order by f2 collate unicode_ci, f1` come back a1, a3, A2 - 'a' and 'A' are equal under UNICODE_CI, so F1 should decide: a1, A2, a3. The same for UNICODE_CI_AI (é, e, E) and with DESC or more keys.

**Cause (read in source).** `SortedStream` builds every INTL sort key with INTL_KEY_SORT, a full-strength key (case and accents), so the order of rows equal by the collation is fixed. That's right for the last key, but for an earlier key it separates values the collation calls equal, and the next keys never get to decide.

**Fix.** `SortedStream::intlKeyType`: an INTL key with another key after it uses INTL_KEY_UNIQUE, the collation's comparison key; the last key keeps INTL_KEY_SORT, so a one-column ORDER BY keeps its order. Unique sorts (DISTINCT) use INTL_KEY_UNIQUE as before.

**Proof.** [test.py](sort-ci-multi-key/test.py), UTF8:
- the issue's CI and CI_AI cases, accents under CI_AI, DESC on the second key, two text keys, CI in the middle of three keys
- unchanged: one-key ORDER BY CI keeps its order (a, a, A), UNICODE, DISTINCT and GROUP BY
- red 4/10 on upstream `36fcb9c344`, [green 10/10](sort-ci-multi-key/green-2026-12-06.md)
- firebird-qa: the 294 tests with collations fail the same 7 as master

**Branch.** `fix/sort-ci-multi-key` (`ddf22ebb45`), PR text in [PR.md](sort-ci-multi-key/PR.md), not posted.
