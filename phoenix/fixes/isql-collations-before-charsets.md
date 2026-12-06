# `isql -x` writes ALTER CHARACTER SET before the collation it names (#7315)

**Upstream check (2026-12-06).** No upstream PR mentions #7315; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** With `alter character set iso8859_1 set default collation public.bps`, the script writes `ALTER CHARACTER SET SYSTEM.ISO8859_1 SET DEFAULT COLLATION PUBLIC.BPS` in its character set section, before the collations section that creates BPS; the replay stops: "COLLATION BPS for CHARACTER SET ISO8859_1 is not defined", and the default collations are lost.

**Cause (read in source).** `EXTRACT_ddl` calls `list_charsets()` before `list_collations()`.

**Fix.** Collations first. A collation needs only its character set, which is built in; ALTER CHARACTER SET only names a default collation.

**Proof.** [test.py](isql-collations-before-charsets/test.py): extract, replay, compare:
- user collations set as defaults of ISO8859_1 and WIN1252, one more collation on its own
- [red 1/3](isql-collations-before-charsets/red-2026-12-06.md) on master `9ee1900666`, [green 3/3](isql-collations-before-charsets/green-2026-12-06.md)
- firebird-qa: the 112 extract tests (105 run) fail the same 5 as master; core_6038 failed once on Srp lines in firebird.log and passed 2/2 rerun alone

**Branch.** `fix/isql-collations-before-charsets` (`205ef8f02f`), PR text in [PR.md](isql-collations-before-charsets/PR.md), not posted.
