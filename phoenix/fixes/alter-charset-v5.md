# ALTER COLUMN TYPE with a new character set on 5.0 (issue 4538, with 9471 and 9472)

**Status 2026-12-21:** posted as [#9479](https://github.com/FirebirdSQL/firebird/pull/9479) (master) and [#9480](https://github.com/FirebirdSQL/firebird/pull/9480) (5.0) before the gate finished, on Andre's order. The reply on 4538 is posted: [comment](https://github.com/FirebirdSQL/firebird/issues/4538#issuecomment-7916419417). [Reply](alter-charset-v5/REPLY-4538.md), [PR for master](alter-charset-v5/PR-master.md), [PR for 5.0](alter-charset-v5/PR-v5.md). Evidence and patches in [triage/v5-4538](../triage/v5-4538/) (`v5-final.log` is the last run).

- Branches: `fix/gh-9471` (`2711e1f3be`, on master `ab8ca77377`), `fix/gh-4538-v5` (`69ea6b0fb1`, on 5.0 `e0329c79cd`).
- Measured: 15 ALTER forms on 5 builds; index against natural scan; gfix; the domain form on plain 5.0.
- **Gate still to do:** independent review, debug build, firebird-qa subset and full suite (5.0 and master), fork CI. gh_9471 and gh_9472 tests exist on our qa fork; gh_7924_* would need their version lowered to 5.0.
- Theory, not shown: the package constant path has the same null type; CREATE OR ALTER PACKAGE twice with a VARCHAR constant did not crash master.

Found on the way, separate from this:
- Master, with or without the fix: `gfix -v -full` reports 1 index page error after ALTER TYPE rebuilds an index. 5.0 reports none.
- 5.0 and master: a WIN1250 or UTF8 column with its own collation, compared with a UTF8 literal whose default collation is `unicode_ci`, gives 1 row through the index and 3 with a natural scan. No ALTER needed on the column (plain 5.0 shows it).
- isql in the Linux container drops non-ASCII bytes of a script read from stdin; use `-i file`. An earlier run of ours was meaningless because of it.
