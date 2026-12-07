# Follow-ups for the close-outs that held (drafts, not posted)

16 issues: the 17 HOLDS / HOLDS-NEEDS-TEST verdicts in `closeout-audit/ledger.tsv`, without #3879 (done). Drafted 2026-12-07 in the shape from testing-method.md "One shape for every claim on an issue", modelled on our last comment on #3879. All 16 posted 2026-12-07 on Andre's "post all 16". Updated 2026-12-07: the nine new tests are linked to their firebird-qa PRs (#48-#56); #582 redrafted (EXECUTE STATEMENT still fails); no "I can write one" offers left.

**A trap in the release check.** `git tag --contains <hash> | sort -V | head -1` gives the wrong answer for anything before about 2016. The tags from the svn conversion (R1_5_*, R2_0_*, R2_1_*, R2_5_0 to R2_5_5, T2_5_*) have trunk commits as parents, so they "contain" 3.0 work: R2_5_5 contains `f7257bfa1a` "Fixed CORE-4990: Database is not decrypted completely", and R2_0_7 contains `9b8171d5c1`, the 2010 3.0 refactor. Their trees are right (no `src/yvalve`), only their parents are wrong. So for every commit I checked which upstream release branch holds it (`git branch -r --contains`), skipped those tags in the `sort -V` list, and confirmed any 2.x release by grepping the fix's code in the tag's tree (`git cat-file -p <tag>^{commit}:<file> | grep`). That's how the audit's "#4719 in 2.5.5" turned out wrong: 2.5.9 still has both misspellings.

Master in the audit = `427c899009` (6.0.0.2550). Released builds = the official Docker images through `old-red.sh` (3.0.14, 4.0.7, 5.0.4) or the local 5.0.4.1812, as each batch report says.

---

## #4858 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/4858#issuecomment-7491863081)

To complete the record for this one:

- **Fixed by:** `94e9cc985f` "Fixed CORE-4774 - Table aliasing is unnecessary required when doing UPDATE ... RETURNING RDB$ pseudo-columns". It's in DSQL compilation, so it covers PSQL bodies too.
- **First released in:** 3.0.0.
- **Measured:** the procedure from the report compiles and returns ID 1, NEW_Z 15 and an 8-byte DB_KEY on master (6.0.0.2550), isql, embedded. I didn't run a build from before the fix.
- **Test:** `bugs/core_4774_test.py` covers the DSQL form. There's no test for the PSQL `returning ... into` form yet.
- **Duplicate of:** #5073 (same reporter, same error, DSQL instead of PSQL).

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat 94e9cc985f`; `git branch -r --contains 94e9cc985f` (B3_0_Release, master, not B2_5_Release); `git tag --contains 94e9cc985f | sort -V` (R3_0_0 first after dropping the svn-era tags); `git log upstream/B2_5_Release --grep=CORE-4774` (nothing, no 2.5 backport); `ls firebird-qa/tests/bugs/core_4774_test.py` + header `ISSUE: 5073`; `gh issue view 5073` (CLOSED COMPLETED, CORE4774); measured result from 4858-batch.md.

## #5011 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/5011#issuecomment-7491863923)

To complete the record for this one:

- **Fixed by:** `b9c1f9fee1` "Fixed bug CORE-5667 : Regression in 3.0+: message "CTE 'X' has cyclic dependencies" appear when 'X' is alias for resultset...", backported to 3.0 as `9e079afb6c`.
- **First released in:** 3.0.3 (and 4.0.0 on the master line).
- **Measured:** the query from the report returns I = 1 on master (6.0.0.2550), isql, embedded; the recursive sample from the CORE-5667 test passes as well. I didn't run a build from before the fix.
- **Test:** `bugs/core_5667_test.py` already runs this query.
- **Duplicate of:** #5933.

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat b9c1f9fee1` and `9e079afb6c` (same subject, parse.y); `git log upstream/B3_0_Release --grep=CORE-5667`; `git tag --contains 9e079afb6c | sort -V` (R3_0_3 first), `git tag --contains b9c1f9fee1 | sort -V` (T4_0_0_Beta1, v4.0.0); `ls core_5667_test.py` + header `ISSUE: 5933`; `gh issue view 5933` (CLOSED COMPLETED, CORE5667); measured result from 4858-batch.md.

## #3240 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/3240#issuecomment-7491864754)

To complete the record for this one:

- **Fixed by:** `bf77761d84`, the refactor of COALESCE, DECODE and simple CASE onto new BLR verbs. With `blr_decode` the CASE operand is evaluated once instead of being copied into every WHEN branch, which is what blew the request up level by level.
- **First released in:** 3.0.0.
- **Measured:** the report's chain (simple CASE, eight levels) creates, inserts and selects with no error on 5.0.4 and on master (6.0.0.2550), isql. One thing my first comment left out: the same chain written as a searched CASE (`case when vc1 = 1 then 1 ...`, six levels) still gives "request size limit exceeded" on master. dimitr called that cost a misuse rather than a bug, so I'm only saying the simple CASE form is fixed.
- **Test:** `core_2855_test.py`, now in [firebird-qa#48](https://github.com/FirebirdSQL/firebird-qa/pull/48).

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat bf77761d84` (subject includes "Refactored COALESCE, DECODE and (simple) CASE, using new BLR verbs"; diff adds `blr_decode`); `git branch -r --contains` (B3_0_Release, master); `git tag --contains | sort -V` (R3_0_0 first after dropping svn-era tags); `ls core_2855*` / `gh_3240_*` (none); measured results from 3240-batch.md.

## #2251 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/2251#issuecomment-7491865462)

To complete the record for this one:

- **Fixed by:** `828c4017be` "Refactored searched CASE", which turned searched CASE into a chain of `ValueIfNode`s; `ValueIfNode::setParameterType` (from `9b8171d5c1`) passes the SET target's type down to both THEN and ELSE.
- **First released in:** 3.0.0.
- **Measured:** on master (6.0.0.2548) `update t set b = case when id in (1, 2) then ? else ? end` prepares through the Python driver and both parameters are described as BLOB. A correction to my first comment: that run used the embedded engine, not SuperServer. I didn't run a 2.5 build.
- **Test:** `core_1821_test.py`, now in [firebird-qa#49](https://github.com/FirebirdSQL/firebird-qa/pull/49).

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat 828c4017be`; `git show 9b8171d5c1 | grep 'ValueIfNode::setParameterType'`; `git branch -r --contains 828c4017be` (B3_0_Release, master); `git tag --contains | sort -V` (R3_0_0 first after dropping svn-era tags); `ls core_1821*` / `gh_2251_*` (none); embedded-not-SuperServer from 2251-batch.md.

## #1625 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/1625#issuecomment-7491866157)

To complete the record for this one:

- **Fixed by:** `e54682efa0` "Fixed CORE-1343 - Bug with a simple case and a subquery". The CASE operand was emitted into the BLR once per WHEN, so a subquery operand put its context in twice ("context already in use"); the fix evaluates the operand once.
- **First released in:** 2.5.0.
- **Measured:** my first run put literals in place of the parameters. I've rerun the query from the report with all eight `?` through the Python driver on master (6.0.0.2550): it prepares and returns both rows.
- **Test:** `bugs/core_1343_test.py` runs a simple CASE with a subquery operand.
- **Duplicate of:** #1762.

Prepared with help from Claude (AI); I reviewed it.

checked: `git show e54682efa0` (gen.cpp/node.h/pass1.cpp, adds `e_simple_case_case_operand2`); `git branch -r --contains` (B2_5_Release and later, not B2_1_Release); tree grep for `e_simple_case_case_operand2` in src/dsql/node.h: 0 in R2_1_0..R2_1_3 and T2_5_0_Alpha1, 1 in R2_5_0; `ls core_1343_test.py` + header `ISSUE: 1762`; `gh issue view 1762` (CLOSED COMPLETED, CORE1343); rerun from 2251-batch.md (#1625 section).

## #2243 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/2243#issuecomment-7491867091)

To complete the record for this one:

- **Fixed by:** `c27550a6bc` "Fixed CORE-3547: Floating-point negative zero doesn't match positive zero in the index", front-ported to 3.0 as `eb546d94ba`. Key compression turns -0 into 0, so both give the same index key.
- **First released in:** 2.5.1.
- **Measured:** on master (6.0.0.2548), isql: `-0e0` and `0e0` find the same row through the index either way round, a range around zero finds it, and a unique index refuses `-0e0` next to `0e0`. I didn't run an older build.
- **Test:** `bugs/core_3547_test.py`.
- **Duplicate of:** #3903.

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat c27550a6bc`; `git log upstream/master --grep=CORE-3547` (`eb546d94ba` front port); `git branch -r --contains c27550a6bc` (B2_5_Release only); tree grep `temp.temp_double == 0` in src/jrd/btr.cpp: R2_5_0 0, R2_5_1 1, R3_0_0 1; `ls core_3547_test.py` + header `ISSUE: 3903`; `gh issue view 3903` (CLOSED COMPLETED, CORE3547); measured result is our 2026-12-05 run as the 2251-batch.md report describes it.

## #2149 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/2149#issuecomment-7491867767)

To complete the record for this one:

- **Fixed by:** `fea7c61d97` "Attempted to fix CORE-2440, CORE-5118 and CORE-5900 together", backported to 3.0 as `a74130019a`. For a gbak attachment the plan check no longer refuses an inactive index, so the restore goes on with a warning.
- **First released in:** 3.0.5 (and 4.0.0 on the master line).
- **Measured:** on master (6.0.0.2550), `gbak -b` then `gbak -c -i` of a database with a procedure and a trigger using explicit plans: the restore completes, both objects are there and the indices are inactive. Embedded, not a server. I didn't run a build from before the fix.
- **Test:** `bugs/core_1725_test.py`, which names the same two commits.

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat fea7c61d97` and `a74130019a` (same subject; restore.epp, opt.cpp, par.cpp); `git tag --contains a74130019a | sort -V` (R3_0_5 first), `git tag --contains fea7c61d97 | sort -V` (T4_0_0_Beta1, v4.0.0); `ls core_1725_test.py` + header `ISSUE: 2149`, lines 36-38 list both hashes; measured result from 2251-batch.md (#2149 section).

## #774 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/774#issuecomment-7491868579)

To complete the record for this one:

- **Fixed by:** `07c631f366` "Fixed CORE-3461: DDL operations fail after backup/restore", backported to 2.5 as `843dfc2c49`. After a restore, gbak sets `RDB$FIELD_NAME` and the other system generators from the highest existing `RDB$n` name, so a new implicit domain can't take a dropped one's name.
- **First released in:** 2.5.1.
- **Measured:** on master, isql and `gbak -b` / `gbak -c`, then `alter table t drop col1, add col2 integer` on the restored database: no error, the generator is at 4 and COL2 gets `RDB$5`. I don't have a build from before 2.5.1 to show it failing.
- **Test:** `core_0429_test.py`, now in [firebird-qa#50](https://github.com/FirebirdSQL/firebird-qa/pull/50).

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat 07c631f366` (restore.epp, +81); `git log upstream/B2_5_Release --grep=CORE-3461` (`843dfc2c49` backport); tree grep `fix_system_generators` in src/burp/restore.epp: R2_5_0 0, R2_5_1 3, R3_0_0 3; `ls core_429*` (none; core_4292.. are other issues) / `gh_774_*` (none); measured result from 735-batch.md.

## #813 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/813#issuecomment-7491869297)

To complete the record for this one:

- **Fixed by:** `cbc687dbe7` "Merge branch 'metacache'". Up to 5.x the DSQL metadata cache kept the old field lengths after ALTER DOMAIN; the merge brought in a per-transaction relation cache (`tra_cache_rels`, from `7bd84343cc`) that's cleared when the metadata version moves. I found this by reading the code, not by bisecting.
- **First released in:** not in a release yet; it's on master for 6.0. There's no 5.x backport.
- **Measured:** the script from the report, verbatim in one isql session: fails on 5.0.4 (at the `insert ... 'abc'`, "string right truncation, expected length 2, actual 3") and works on master (6.0.0.2550), all three rows returned. My first comment should have said that 5.0.4 still fails, so it's for you whether to close this or keep it open for 5.x.
- **Test:** `core_0467_test.py`, now in [firebird-qa#51](https://github.com/FirebirdSQL/firebird-qa/pull/51).

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat cbc687dbe7` (merge, 252 files); `git merge-base --is-ancestor 7bd84343cc cbc687dbe7`; `git show 7bd84343cc | grep -c tra_cache_rels` (5); `git branch -r --contains cbc687dbe7` (master only); `git tag --contains cbc687dbe7` (empty); `ls core_467*` / `gh_813_*` (none); red/green from 735-batch.md.

## #582 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/582#issuecomment-7491870084)


To complete the record - it's fixed for parameters a client sends, not yet for EXECUTE STATEMENT:

- **Fixed by:** `11d5d59243` "Fix for #8082 by making engine to use user buffers directly (#8145)". It removed `mapInOut()`, which copied each parameter into the server's own VARCHAR(10) descriptor and raised the truncation; the message format now comes from the client's metadata.
- **First released in:** not in a release yet; it's on master for 6.0.
- **Measured:** firebird-driver, a 13-character parameter sent as a 13-character VARCHAR against a `varchar(10)` column with `=`, `LIKE` and `CONTAINING`: 5.0.4 gives -303 string truncation, master (6.0.0.2550) returns 0 rows. Same driver both times, so it isn't hiding anything. My first comment should have said 5.0.4 still fails. A client that keeps the described VARCHAR(10) still can't send 13 bytes; `CAST(? AS VARCHAR(n))` stays the workaround there.
- **Test:** `core_0251_test.py`, now in [firebird-qa#52](https://github.com/FirebirdSQL/firebird-qa/pull/52).
- **Not fixed:** the same comparison through PSQL `execute statement ('... where name = ?') ('a_bigger_name')` still fails on master with "expected length 10, actual 13" - the engine's own path still uses the described VARCHAR(10). That's the CORE-251 root, which I've asked about on #1361.
- **Related:** #8082, #1361.

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat 11d5d59243`; `git show 11d5d59243 | grep -c '^-.*mapInOut'` (8 removed, 0 added); `git branch -r --contains` (master only); `git tag --contains` (empty); `gh issue view 8082` (CLOSED COMPLETED); `ls core_251_test.py` / `gh_582_*` (none); measured table from 735-batch.md.

## #1275 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/1275#issuecomment-7491870840)

To complete the record for this one:

- **Fixed by:** `f9b7195280` "Fixed CORE-1083 - engine silently ignored attempt to revoke privilege". It added the "is not grantor" error to revoke, which also handles roles.
- **First released in:** 2.1.0.
- **Measured:** isql, embedded, the report's setup: as U1 (role_2 without ADMIN OPTION) `revoke role_2 from u2` fails with "is not grantor" and the role stays granted, on 5.0.4 and on master (6.0.0.2550). The error says "not grantor" rather than "no admin option". I don't have a 2.0 build to show it failing.
- **Test:** `core_0882_test.py`, now in [firebird-qa#53](https://github.com/FirebirdSQL/firebird-qa/pull/53).

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat f9b7195280` (dyn.epp, messages2.sql); `git branch -r --contains` (B2_1_Release and later, not B2_0_Release); tree grep `bad_grantor` in src/jrd/dyn.epp: R2_0_7 0, R2_1_0 4; "is not grantor of" in src/msgs/messages2.sql: R2_1_0 1; `ls core_882*` / `gh_1275_*` (none); measured result from 735-batch.md.

## #4538 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/4538#issuecomment-7491871536)

To complete the record for this one:

- **Fixed by:** `11dec10f9f` "Fix both parts of #7924 (#7940)". `DDL_resolve_intl_type` only keeps the old column's charset and collation when the ALTER doesn't name new ones.
- **First released in:** not in a release yet; it's on master for 6.0.
- **Measured:** the report's ALTER, isql: the column stays ISO8859_1 on 3.0.14, 4.0.7 and 5.0.4 and becomes ISO8859_2 on master (6.0.0.2550). The #6086 script (`char(16)` to `character set octets`) gives the same split. My first comment should have said this is 6.0 only.
- **Test:** `bugs/gh_7924_1_test.py` (and `gh_7924_2_test.py`, with a rename).
- **Duplicate of:** #7924; #6086 was already closed as a duplicate of this one.

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat 11dec10f9f`; `git show 11dec10f9f | grep 'modifying && field->charSet.isEmpty() && field->collate.isEmpty()'`; `git branch -r --contains` (master only); `git tag --contains` (empty); `ls gh_7924_1_test.py gh_7924_2_test.py` + header issue 7924; `gh issue view 7924` and `6086` (both CLOSED COMPLETED); red/green from 4010-batch.md.

## #4719 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/4719#issuecomment-7491872188)

To complete the record for this one:

- **Fixed by:** `b24b380cfd` "a couple of spelling corrections from debian 3.0 supress → suppress priviledge → privilege" (the gpre switch help and the message text, as in the Debian patch).
- **First released in:** 3.0.0. The 2.5 line never got it: 2.5.9 still has both spellings.
- **Measured:** a source check, not a run: neither word is in `src` on master. (The unused `builds/misc/msg.gbak` still has both.)
- **Test:** there's no test; a spelling fix doesn't need one.

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat b24b380cfd` (gpreswi.h, msgs.h, messages2.sql, translations); `git branch -r --contains` (B3_0_Release, master, not B2_5_Release); tree grep: R2_5_4/R2_5_5/R2_5_6/R2_5_9 gpreswi.h `supress` 1, R2_5_9 msgs.h and messages2.sql `priviledge` 1 each, R3_0_0 `supress` 0 and `suppress QLI` 1. The audit's "in 2.5.5" came from the svn-era R2_5_5 tag and is wrong. msg.gbak note from 4010-batch.md.

## #2288 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/2288#issuecomment-7491872892)

To complete the record for this one:

- **Fixed by:** two commits. `3b8491a0bf` "Reject zero length identifiers in the scanner" stops `drop table ""` in the lexer. `cea9f33e96` "Feature #1113 - Add support for SQL Schemas" quotes the name in "Table ... does not exist", which is the other half of the report.
- **First released in:** 3.0.0 for the empty name; the quoting isn't in a release yet (master, for 6.0).
- **Measured:** isql. `drop table ""` gives "Zero length identifiers are not allowed" on 3.0.14 through master. `drop table "oli vier"` still says `Table oli vier does not exist` on 5.0.4; master says `Table "PUBLIC"."oli vier" does not exist`, and `"o""malley"` comes back doubled. A correction to my first comment: the empty-name part isn't new on master, it's been that way since 3.0.0, and the quoting part, which I didn't mention, is 6.0 only.
- **Test:** `core_1858_test.py`, now in [firebird-qa#54](https://github.com/FirebirdSQL/firebird-qa/pull/54).

Prepared with help from Claude (AI); I reviewed it.

checked: `git show 3b8491a0bf` (parse.y, `yyabandon(-104, isc_dyn_zero_len_id)`); `git branch -r --contains 3b8491a0bf` (B3_0_Release, master, not B2_5_Release); `git grep isc_dyn_zero_len_id R2_5_9 / R3_0_0 -- src/dsql` (R2_5_9 none, R3_0_0 Parser.cpp); `git show cea9f33e96 -- src/dsql/DdlNodes.epp` (toQuotedString next to `isc_dsql_table_not_found`, 2 hits); `git tag --contains cea9f33e96` (empty); `ls core_1858*` / `gh_2288_*` (none); measured results from 2227-batch.md.

## #2472 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/2472#issuecomment-7491873598)

To complete the record for this one:

- **Fixed by:** `44cf5c717b` "Fixed CORE-5089 - Metadata extration (ISQL -X): ...". It added `listRelationComputed`: `CREATE TABLE` gets `COMPUTED BY (NULL)`, and a later "Computed fields" section sets the real expression with `ALTER TABLE` once every table exists.
- **First released in:** 3.0.0.
- **Measured:** on master, `isql -x` of two tables where ORDERS has a computed column reading ORDER_ITEMS (ORDERS extracted first): the script replays into a fresh database and the column evaluates. I haven't run a build from before 3.0.
- **Test:** `core_2035_test.py`, now in [firebird-qa#55](https://github.com/FirebirdSQL/firebird-qa/pull/55).

Prepared with help from Claude (AI); I reviewed it.

checked: `git show --stat 44cf5c717b` (isql/extract, +191); `git show 44cf5c717b | grep listRelationComputed`, `/* Computed fields */`; `git branch -r --contains` (B3_0_Release, master); `git tag --contains | sort -V` (R3_0_0 first after dropping svn-era tags); `ls core_2035*` / `gh_2472_*` (none); measured result from 2227-batch.md.

## #2984 (follow-up) - posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/2984#issuecomment-7491874269)

To complete the record for this one:

- **Fixed by:** `1a9830ebd6` "Do not let SYSDBA modify structure of system tables". The ALTER on a system table is refused before the foreign key code runs, so the assert and the wrong error can't be reached.
- **First released in:** 3.0.0.
- **Measured:** isql as SYSDBA, the report's two statements: 3.0.14, 4.0.7 and 5.0.4 give `no permission for ALTER access to TABLE MON$STATEMENTS`, and master (6.0.0.2550) gives `Cannot CREATE/ALTER/DROP TABLE in SYSTEM schema`. A correction to my first comment: I put it down to the SYSTEM schema, but that's only the 6.0 wording; the refusal has been there since 3.0.0. Release builds only, which is enough here because the refusal comes first.
- **Test:** `core_2574_test.py`, now in [firebird-qa#56](https://github.com/FirebirdSQL/firebird-qa/pull/56).

Prepared with help from Claude (AI); I reviewed it.

checked: `git show 1a9830ebd6` (scl.epp: `!attachment->locksmith()` to `!attachment->isRWGbak()`); `git branch -r --contains` (B3_0_Release, master, not B2_5_Release); tree grep of the new line in src/jrd/scl.epp: R2_5_9 0, R3_0_0 1; `ls core_2574*` / `gh_2984_*` (none); measured results from 2227-batch.md.
