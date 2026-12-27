# Issues to close - for Andre's review (2026-12-27)

Nothing here is posted. Every issue below was open on 2026-12-27, and every one was rerun that day on master `1e3faa8d16` ([recheck](recheck/README.md)); three needed a server and weren't (5696, 6441, 9251). The evidence is in [LOG.md](LOG.md) and the scripts it links.

## A. Ready to close - a maintainer's own words or a named fixing commit

| Issue | Title | Why it can be closed | Evidence |
|---|---|---|---|
| [#8969](https://github.com/FirebirdSQL/firebird/issues/8969) | Local temporary table in an uncommitted transaction | asfernandes on the issue: "fixed in 263e09d6c0" | measured on master, the issue's script works |
| [#9251](https://github.com/FirebirdSQL/firebird/issues/9251) | Remote IBatch: stream blob continuation decoded as segmented | fixed in `2f04ebd6ab`; pavel-zotov's QA note: covered by `test_ibatch_blob_split_drops_connection` | that test passes on master |
| [#8950](https://github.com/FirebirdSQL/firebird/issues/8950) | ALTER COLUMN TYPE VARCHAR on an indexed column | AlexPeshkoff on the issue: "closed by 1fcefc66ac", full fix `8b4093cd07` | measured on master; pavel-zotov still has a reconnect question for the QA test |
| [#6443](https://github.com/FirebirdSQL/firebird/issues/6443) | Wrong error checking for pread / pwrite | fixed by `ba516f68a8`: unix.cpp tests a signed `bytes < 0` | read in source, no build |
| [#6732](https://github.com/FirebirdSQL/firebird/issues/6732) | GRANT from a SQL SECURITY DEFINER procedure | fixed by PR #313, merged 2021 | measured on master |
| [#6645](https://github.com/FirebirdSQL/firebird/issues/6645) | gbak -se and a path with spaces | duplicate of CORE-6392 (dyemanov), fixed in 3.0.7 (pavel-zotov) | measured on master through service_mgr |
| [#6152](https://github.com/FirebirdSQL/firebird/issues/6152) | Numeric restrictions not checked by the engine | duplicate of CORE-2782 (dyemanov; the reporter agreed) | - |
| [#7681](https://github.com/FirebirdSQL/firebird/issues/7681) | Firebird 5 - wrong plan | dyemanov: "a duplicate of #1476" | - |
| [#8548](https://github.com/FirebirdSQL/firebird/issues/8548) | LPAD length from a column under NONE | hvlad: duplicate of #7592, which he is reworking | - |
| [#1043](https://github.com/FirebirdSQL/firebird/issues/1043) | Transaction independent of connection | linked as a duplicate of CORE-652 (pcisar) | - |
| [#3620](https://github.com/FirebirdSQL/firebird/issues/3620) | GROUP BY groups equal BLOBs if adjacent | linked as a duplicate of CORE-859 (dyemanov) | - |
| [#3621](https://github.com/FirebirdSQL/firebird/issues/3621) | LIST DISTINCT for BLOBs | linked as a duplicate of CORE-859 (dyemanov) | - |
| [#6177](https://github.com/FirebirdSQL/firebird/issues/6177) | REPLACE and the charset of its third parameter | mrotteveel: expected - a hex literal makes the string OCTETS | - |
| [#6478](https://github.com/FirebirdSQL/firebird/issues/6478) | Unable to alter an ON CONNECT trigger | by design (hvlad): a DATABASE trigger's type can't change; the reporter confirmed the workaround | the reporter asked for a docs note, so the close note can point at that |
| [#5955](https://github.com/FirebirdSQL/firebird/issues/5955), [#5956](https://github.com/FirebirdSQL/firebird/issues/5956) | Crashes on a table "renamed" in RDB$RELATIONS | can't happen any more: UPDATE of RDB$RELATIONS is refused since 3.0 | measured |
| [#1057](https://github.com/FirebirdSQL/firebird/issues/1057) | UDF adaptive return type | obsolete: UDFs deprecated in 4.0, `fbudf` no longer shipped | we already commented |
| [#3307](https://github.com/FirebirdSQL/firebird/issues/3307) | Domain CHECK gives "arithmetic overflow" on a UTF8 connection | dyemanov in 2010: not in 2.5 and 3.0 | measured: a validation error on 3.0.14, 4.0.7, 5.0.4, master |

## B. Doesn't reproduce on master, but no fixing commit named yet

By our own rule these aren't "fixed" until we name the commit. They're good to close once we have it. The other choice is a note that says "doesn't reproduce on master `<hash>`, commit not found" and stops short of asking for a close. 5.0 wasn't checked for most of them.

| Issue | Title | Filed | What master does |
|---|---|---|---|
| [#5106](https://github.com/FirebirdSQL/firebird/issues/5106) | Computed field source stored badly | 2015 | Fixed - both computed fields keep their full source. |
| [#5301](https://github.com/FirebirdSQL/firebird/issues/5301) | Comments after a view's last line lost | 2015 | Fixed - the trailing comments are in RDB$VIEW_SOURCE. |
| [#5240](https://github.com/FirebirdSQL/firebird/issues/5240) | Duplicates in RDB$FORMATS | 2015 | Fixed - the attached scripts, run three times with real type changes, leave formats 1 and 2 only. |
| [#5187](https://github.com/FirebirdSQL/firebird/issues/5187) | 'Malformed string' for long UTF8 RPAD | 2015 | **Fixed as the reporter asked** - on a real UTF8 connection 10,921 and 10,922 three-byte characters now both fail the same way when fetched (\"string right truncation, expected length 8191\"), 20,000 gives \"Implementation limit exceeded\"; no \"Malformed string\". Corrected 2026-12-27: the old row said all three work, from a test whose connection was NONE ([recheck](recheck/out/5187.out)). |
| [#5265](https://github.com/FirebirdSQL/firebird/issues/5265) | DROP TABLE while a package header references it | 2015 | Fixed - refused, also after ALTER PACKAGE drops the body. |
| [#5121](https://github.com/FirebirdSQL/firebird/issues/5121) | MERGE result depends on the plan | 2015 | Fixed - both plans raise "Multiple source records cannot match the same target". |
| [#5114](https://github.com/FirebirdSQL/firebird/issues/5114) | Error column inside a trailing comment | 2015 | Fixed - through the driver, "Unexpected end of command" now points at the last token (line 7, column 9), not into a comment. |
| [#5487](https://github.com/FirebirdSQL/firebird/issues/5487) | Recursive CTE with an alias equal to the root part | 2016 | Fixed - the issue's query returns 1, 2, 3. |
| [#5360](https://github.com/FirebirdSQL/firebird/issues/5360) | LPAD and RPAD in one statement | 2016 | Fixed - no "block size exceeds implementation restriction" (6.0's longer strings). |
| [#5630](https://github.com/FirebirdSQL/firebird/issues/5630) | Several COMPUTED columns in one CREATE TABLE | 2016 | Fixed - every RDB$COMPUTED_SOURCE is right, also several added in one ALTER TABLE. |
| [#5626](https://github.com/FirebirdSQL/firebird/issues/5626) | Exception parameter after numeric overflow | 2016 | Fixed - the failed assignment leaves the old value (33), no -32536. |
| [#2752](https://github.com/FirebirdSQL/firebird/issues/2752) | Trigger shows active, works inactive | 2009 | Fixed - after the failed COMMIT and ROLLBACK, all four triggers are active and T1_BU fires (F12 = 'F11 = 2'). The COMMIT error names the column `<unkn… |
| [#5352](https://github.com/FirebirdSQL/firebird/issues/5352) | Altered child procedure not seen by its parent | 2016 | Fixed - with an attachment holding a transaction open, every attachment sees TEST CHANGED right after the commit (6.0 metadata cache). |
| [#5366](https://github.com/FirebirdSQL/firebird/issues/5366) | User attributes limited to 32 octets | 2016 | Fixed - a first name of 32 two-byte characters (64 octets) is stored. |
| [#5371](https://github.com/FirebirdSQL/firebird/issues/5371) | Count on a table with a binary blob slow | 2016 | Fixed - 246,000 rows: 0.046 s with the blob, 0.051 s with VARCHAR. |
| [#5397](https://github.com/FirebirdSQL/firebird/issues/5397) | Older connection nulls a newly added column | 2016 | Fixed - the older attachment's UPDATE keeps the new column's value. |
| [#5538](https://github.com/FirebirdSQL/firebird/issues/5538) | Persian UPPER/LOWER in UTF8 | 2016 | Fixed - UPPER and LOWER of 'علی' return it unchanged (no case in Arabic script). |
| [#5552](https://github.com/FirebirdSQL/firebird/issues/5552) | SHOW PROCEDURE crashes isql | 2016 | Fixed - shows the procedure with its TYPE OF COLUMN parameters. |
| [#5566](https://github.com/FirebirdSQL/firebird/issues/5566) | CAST to VARCHAR follows the locale | 2016 | Fixed - under es_ES.UTF-8 DOUBLE, FLOAT and NUMERIC all cast with a dot. |
| [#5568](https://github.com/FirebirdSQL/firebird/issues/5568) | LPAD message length error | 2016 | Fixed - `lpad('', t_value, '-')` returns -, --, ---. |
| [#5575](https://github.com/FirebirdSQL/firebird/issues/5575) | Input parameter mismatch altering a recursive procedure | 2016 | Fixed - the ALTER with the new parameter succeeds in the same connection. |
| [#5627](https://github.com/FirebirdSQL/firebird/issues/5627) | Wrong line number in the call stack | 2016 | Fixed - the error points at line 13, the SELECT, counted from CREATE. |
| [#5650](https://github.com/FirebirdSQL/firebird/issues/5650) | No error fetching an untransliterable UTF8 blob | 2016 | Fixed - a WIN1252 connection gets "Cannot transliterate character between character sets" for the blob row. |
| [#5696](https://github.com/FirebirdSQL/firebird/issues/5696) | Restore fails while a trace session runs | 2016 | Fixed - with `action_trace_start` running, `gbak -rep` through the server succeeds (server built from upstream `36fcb9c344` plus the unrelated OVERLAY… |
| [#5823](https://github.com/FirebirdSQL/firebird/issues/5823) | Index on a column added with a domain default | 2017 | Fixed - through the index the 3 rows with the default are found, as by a scan. |
| [#5793](https://github.com/FirebirdSQL/firebird/issues/5793) | Result rows wider than 64 KB | 2017 | Fixed - rows of 10, 20 and 40 VARCHAR(4000) columns (up to about 160 KB) fetch intact through the server. |
| [#5882](https://github.com/FirebirdSQL/firebird/issues/5882) | DROP PROCEDURE with an RDB$FIELD_NAME parameter | 2017 | Fixed - the drop commits. |
| [#5918](https://github.com/FirebirdSQL/firebird/issues/5918) | Rolled-back function stays cached | 2017 | Fixed - the re-created function returns 2. |
| [#5946](https://github.com/FirebirdSQL/firebird/issues/5946) | Crash recreating master/detail with different character sets | 2017 | Fixed - no crash, the commit goes through. |
| [#6008](https://github.com/FirebirdSQL/firebird/issues/6008) | Index expression with a literal | 2018 | Fixed - `col || 0` no longer matches the `col || '00'` index (plan NATURAL, count 1). |
| [#6022](https://github.com/FirebirdSQL/firebird/issues/6022) | "context already in use" with a CTE and IN subquery | 2018 | Fixed - the issue's query and EXISTS/ANY variants work. |
| [#6014](https://github.com/FirebirdSQL/firebird/issues/6014) | isql CONNECT with a `--` comment | 2018 | Fixed - CONNECT and CREATE DATABASE with `--` or `/* */` work (new FrontendParser). |
| [#6087](https://github.com/FirebirdSQL/firebird/issues/6087) | CREATE USER ... TAGS (...) GRANT ADMIN ROLE | 2018 | Fixed - the statement parses and runs. |
| [#6109](https://github.com/FirebirdSQL/firebird/issues/6109) | Nested aggregation allowed | 2018 | Fixed - "Nested aggregate and window functions are not allowed". |
| [#6110](https://github.com/FirebirdSQL/firebird/issues/6110) | Crash after ALTER FUNCTION result type (UTF8) | 2018 | Fixed - no crash; the old connection gets "Statement format outdated", a new one recompiles and reports the real truncation (58 into CHAR(26)). |
| [#6123](https://github.com/FirebirdSQL/firebird/issues/6123) | UNICODE_CI crash on macOS | 2018 | Fixed - measured on macOS: database UTF8 COLLATION UNICODE_CI, =, DISTINCT and an index all work. |
| [#6181](https://github.com/FirebirdSQL/firebird/issues/6181) | CREATE OR ALTER FUNCTION over a legacy UDF keeps RDB$LEGACY_FLAG | 2018 | Fixed - the flag is 0 afterwards and the function runs. |
| [#6398](https://github.com/FirebirdSQL/firebird/issues/6398) | Computed column extracted before the column it reads | 2019 | Fixed - placeholders first, expressions at the end; the replay works. |
| [#6543](https://github.com/FirebirdSQL/firebird/issues/6543) | No dependency check on UDR parameter names | 2020 | Fixed - renaming GEN_ROWS's output N is refused, "cannot delete PARAMETER ... there are 1 dependencies", same as PSQL. |
| [#6685](https://github.com/FirebirdSQL/firebird/issues/6685) | SIMILAR TO looping | 2020 | Fixed - the report's query returns at once (re2 since 4.0; QA test exists). |
| [#6863](https://github.com/FirebirdSQL/firebird/issues/6863) | Compound index scans every row for `f2 = NULL` | 2021 | Fixed - 1,000,000 rows: `field1 = 'X' and field2 = null` takes 12 fetches on the compound index, as the single-column one does. |
| [#6946](https://github.com/FirebirdSQL/firebird/issues/6946) | Wrong error after a failed ALTER TABLE ADD | 2021 | Fixed - after the failed `add y int not null` and rollback, the INSERT reports the TEST_PK violation, and a valid INSERT works, no reconnect. |
| [#6962](https://github.com/FirebirdSQL/firebird/issues/6962) | View column size of concatenated literals | 2021 | Fixed - `'ab '||' ab '||' abcd'` is VARCHAR(12) in NONE and UTF8 databases. |
| [#7214](https://github.com/FirebirdSQL/firebird/issues/7214) | Uncommented line in fbSampleKeyHolder.conf | 2022 | Fixed - `examples/dbcrypt/fbSampleKeyHolder.conf` line 10 reads `# by the chain of sample key holders.` |
| [#7076](https://github.com/FirebirdSQL/firebird/issues/7076) | `IBatch::CURRENT_VERSION` in the docs but not the header | 2022 | Fixed - IdlFbInterfaces.h:2170 defines `IBatch::CURRENT_VERSION = VERSION1`. |
| [#7333](https://github.com/FirebirdSQL/firebird/issues/7333) | Silent truncation to a UNICODE_FSS column | 2022 | Fixed - with `-ch unicode_fss` the 15-byte, 16-byte and 6-byte values into CHAR(5) are all refused with "string right truncation". |
| [#7754](https://github.com/FirebirdSQL/firebird/issues/7754) | "No index ... with id 0" after DROP INDEX in the same transaction | 2023 | Fixed - the SELECT after dropping the expression index works (count 1). |
| [#7963](https://github.com/FirebirdSQL/firebird/issues/7963) | `SHOW;` lists SECURITY CLASses | 2024 | Fixed - `SHOW;` lists only SECCLAsses on master. |
| [#8031](https://github.com/FirebirdSQL/firebird/issues/8031) | ALTER DOMAIN wider, expression index on it | 2024 | Fixed - after `varchar(5)` -> `varchar(20)`, `update region set name = name || '67890'` works and the expression index finds the row, in the same and… |
| [#8132](https://github.com/FirebirdSQL/firebird/issues/8132) | LIKE with a boolean under RIGHT JOIN | 2024 | Fixed - the WHERE now keeps the row the select list says is true (1). mrotteveel: LIKE on booleans is questionable SQL anyway. |
| [#8471](https://github.com/FirebirdSQL/firebird/issues/8471) | RECREATE VIEW after backup/restore | 2025 | Fixed - on master the restored database recreates the view and selects from it. |

## C. Only partly settled - not ready

| Issue | What's left |
|---|---|
| [#1833](https://github.com/FirebirdSQL/firebird/issues/1833) | Fixed on 6.0 by the metacache merge `cbc687dbe7` (bisected, both built), still there on 3.0.14, 4.0.7, 5.0.4 |
| [#7342](https://github.com/FirebirdSQL/firebird/issues/7342) | hvlad: fixed in 4.0 by a larger refactoring; still there on 3.0 |
| [#8804](https://github.com/FirebirdSQL/firebird/issues/8804) | Not on 6.0; reported on 5.0.3, not checked there |
| [#9113](https://github.com/FirebirdSQL/firebird/issues/9113) | Not on 6.0; reported for 4.x and 5.x |
| [#6553](https://github.com/FirebirdSQL/firebird/issues/6553) | macOS checked, Linux not |
| [#7529](https://github.com/FirebirdSQL/firebird/issues/7529) | Piped isql works; the report is about the interactive console, not tested |
| [#6737](https://github.com/FirebirdSQL/firebird/issues/6737) | The truncation error is gone, but the cast still isn't the standard's shortest form |
| [#9056](https://github.com/FirebirdSQL/firebird/issues/9056) | Fixed upstream, then reopened for the XNET follow-up |
| [#6441](https://github.com/FirebirdSQL/firebird/issues/6441), [#5457](https://github.com/FirebirdSQL/firebird/issues/5457), [#5576](https://github.com/FirebirdSQL/firebird/issues/5576) | Not reproduced, but rebuilt from a description (5457) or a load test (6441), or the symptom just can't come up any more (5576) |
| [#2309](https://github.com/FirebirdSQL/firebird/issues/2309) | Bug 1 fixed in source; bug 2 is a comment in the code |
| [#5252](https://github.com/FirebirdSQL/firebird/issues/5252) | The deadlock is gone (the COMMIT says "cannot update read-only view"), but the report's script still stops: after the failed COMMIT, CREATE TRIGGER in the same transaction gets "Procedure unknown SP_DUMMY" though that transaction created it (measured 2026-12-27). Look at that first |
| [#9484](https://github.com/FirebirdSQL/firebird/issues/9484) | Fixed on master by `499ad34e9b` (bisected), not on 5.0: a backport question, not a close; comment drafted |

## Taken off the list by the recheck

| Issue | Why |
|---|---|
| [#5434](https://github.com/FirebirdSQL/firebird/issues/5434) | Still a bug: casts of text with more digits than 32 bits hold still fail when the rounded value fits; only the report's zero-padded examples work. Fix candidate. |
| [#6861](https://github.com/FirebirdSQL/firebird/issues/6861) | Still a bug: dropping both BOSS users in one transaction hangs at COMMIT on master, even through plain DSQL (SuperServer, measured on 2626 and 2561); our December pass was wrong. Fix candidate. |
| [#8692](https://github.com/FirebirdSQL/firebird/issues/8692) | Still a bug: the report's full case still prints "Missing arg #1" on master and 5.0.4; our old test left out the ON EXTERNAL half. Fix candidate. |

## Already done

We posted close-out comments on these in early December. They're still open, waiting on the maintainers: 1213, 1361, 1625, 1916, 2084, 2149, 2227, 2243, 2276, 2288, 2472, 2709, 2984, 3240, 3440, 3647, 3908, 4010, 4177, 4249, 4263, 4538, 4719, 4858, 5011.
