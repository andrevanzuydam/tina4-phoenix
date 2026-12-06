# Triage log

Open upstream issues, oldest first, checked on the 6.0.0.2535 snapshot (`d361290`, SuperServer, macOS arm64). Each issue we touched has its own `triage/<n>` branch with the script, its output and the draft comment. Nothing here has been posted upstream.

| Issue | Filed | Type | Result | Branch | Draft |
|---|---|---|---|---|---|
| [#791](https://github.com/FirebirdSQL/firebird/issues/791) GPRE bug with dialect 3 database | 2002 | bug | **Still reproduces.** Upper-case gpre keywords in C strings break dialect 3. Fix candidate. | `triage/791` | yes |
| [#1064](https://github.com/FirebirdSQL/firebird/issues/1064) DROP TABLE CASCADE | 2002 | feature | Not shipped. `DROP SCHEMA ... CASCADE` (6.0) covers part of the use case. | `triage/1064` | no |
| [#735](https://github.com/FirebirdSQL/firebird/issues/735) Services API and unicode | 2003 | bug | **Can't reproduce.** Non-ASCII names round-trip through gsec and the driver. | `triage/735` | yes |
| [#550](https://github.com/FirebirdSQL/firebird/issues/550) isc_seek_blob 2GB limit | 2003 | improvement | Not shipped. `IBlob::seek` still takes an `int` offset. | - | no |
| [#774](https://github.com/FirebirdSQL/firebird/issues/774) ALTER TABLE DROP/ADD after restore | 2003 | bug | **Can't reproduce.** The generator survives restore; no name reuse. | `triage/774` | yes |
| [#547](https://github.com/FirebirdSQL/firebird/issues/547) Bad error messages on SELECT ? | 2003 | bug | **Partly still there.** (2) and (3) still fail, with different messages. | `triage/547` | yes |
| [#1204](https://github.com/FirebirdSQL/firebird/issues/1204) Server needs to detect disconnects | 2003 | improvement | Fixed for TCP in 2008 (`3c35320`); the rest is Windows-only, not testable here. | - | no |
| [#1028](https://github.com/FirebirdSQL/firebird/issues/1028) Short parameter/variable syntax | 2003 | feature | Not shipped. | `triage/1028` | no |
| [#1043](https://github.com/FirebirdSQL/firebird/issues/1043) Transaction independent of connection | 2003 | feature | Not shipped; duplicate of #1018. | - | no |
| [#1057](https://github.com/FirebirdSQL/firebird/issues/1057) UDF adaptive return type | 2003 | feature | **Obsolete.** UDFs deprecated in 4.0, `fbudf` no longer shipped. | `triage/1057` | yes |
| [#1036](https://github.com/FirebirdSQL/firebird/issues/1036) Constants | 2003 | feature | **Mostly shipped** as package constants (#8916); not in `DEFAULT` clauses. | `triage/1036` | yes |

## Batch 2 (2026-12-04)

From #1090 onwards, oldest first. Same snapshot (`d361290`, SuperServer, macOS arm64). The 2003 feature requests in this stretch (#1090, #1093, #1000, #1002, #1162, #1103, #1109, #1011, #1018, #1022, #1016, #1088, #1019, #1077, #1071, #1060, #1082, #1059, #1015, #1017) are design talk for firebird-devel and weren't checked one by one.

| Issue | Filed | Type | Result | Branch | Draft |
|---|---|---|---|---|---|
| [#1139](https://github.com/FirebirdSQL/firebird/issues/1139) Increase size of metadata update counter | 2003 | improvement | **Still there.** 255 formats per table, then "too many versions". | `triage/1139` | yes |
| [#1067](https://github.com/FirebirdSQL/firebird/issues/1067) Cobol support for other platforms | 2003 | bug | Not checked - no COBOL toolchain here. | - | no |
| [#768](https://github.com/FirebirdSQL/firebird/issues/768) GBAK should validate data during backup | 2003 | bug | Not checked yet - a request for new gbak behaviour. | - | no |
| [#1073](https://github.com/FirebirdSQL/firebird/issues/1073) Respect case when creating/restoring a database | 2004 | bug | Windows only - not testable here. | - | no |
| [#739](https://github.com/FirebirdSQL/firebird/issues/739) Stack overflow on large arithmetics in select | 2004 | bug | **Crashes the server.** A 20,000-term `1+1+...` select kills the SuperServer process on macOS: stack overflow in `ArithmeticNode::pass2`. #8255 guards only Windows. **Fix candidate - high value.** | `triage/739` | yes |
| [#558](https://github.com/FirebirdSQL/firebird/issues/558) ORDER BY wrong with COLLATION CS_CZ | 2004 | bug | **Still there** for `CS_CZ`; an ICU collation with `LOCALE=cs_CZ` sorts correctly. | `triage/558` | yes |
| [#567](https://github.com/FirebirdSQL/firebird/issues/567) Precision and scale not checked in domain definition | 2004 | bug | **Still there.** The CHECK bounds don't fit `NUMERIC(16,5)` and every insert fails, even `1.00`. Fix candidate. | `triage/567` | yes |
| [#724](https://github.com/FirebirdSQL/firebird/issues/724) Slow updates after first UPDATE | 2004 | bug | **Can't reproduce.** 500,000 rows, three updates after ALTER: 2.4, 2.6, 2.6 s. | `triage/724` | yes |

## Batch 3 (2026-12-05)

The first open issues filed after #724, oldest first. Same snapshot (`d361290`, SuperServer, macOS arm64). Feature requests in this stretch (#1025, #1012, #1032, #1040, #1099, #1045, #1146, #1126, #1091, #1086, #1058, #1119, #1158, #1027, #1208, #1176, #1155, #1159, #1150, #1046, #1115, #1118, #1114, #1112, #1270, #1280, #1317) are firebird-devel material and weren't checked one by one; so are the improvement requests (#1209, #1145, #1006, #545, #1070, #1195, #1216, #1269, #1312, #1337).

| Issue | Filed | Type | Result | Branch | Draft |
|---|---|---|---|---|---|
| [#816](https://github.com/FirebirdSQL/firebird/issues/816) Check constraints don't operate in system context | 2004 | bug | Not checked - a design question (a CHECK with a subquery sees its own snapshot); upstream comments call such checks bad practice. | - | no |
| [#1194](https://github.com/FirebirdSQL/firebird/issues/1194) INTERSECT and EXCEPT | 2004 | feature | **Not shipped** - both are still "Token unknown" on 6.0. | - | no |
| [#813](https://github.com/FirebirdSQL/firebird/issues/813) Increasing domain varchar size causes 335544321 | 2004 | bug | **Can't reproduce.** The widened domain takes `'abc'` and the select returns all rows. | `triage/813` | yes |
| [#582](https://github.com/FirebirdSQL/firebird/issues/582) Params and fieldlength? | 2004 | bug | **Fixed.** A parameter longer than the VARCHAR(10) column matches nothing instead of raising, with `=`, `LIKE` and `CONTAINING`. | `triage/582` | yes |
| [#332](https://github.com/FirebirdSQL/firebird/issues/332) Indexes with low selectivity kill the select | 2006 | bug | Not checked - an optimizer report from 2006 without a recipe that still applies. | - | no |
| [#1249](https://github.com/FirebirdSQL/firebird/issues/1249) Sorting is allowed for blobs | 2006 | bug | **Still there.** `ORDER BY` and `GROUP BY` on a blob both prepare and run. | `triage/1249` | yes |
| [#1275](https://github.com/FirebirdSQL/firebird/issues/1275) No exception on revoking role without admin-option | 2006 | bug | **Fixed.** REVOKE now fails ("is not grantor") and the role stays granted. | `triage/1275` | yes |
| [#1315](https://github.com/FirebirdSQL/firebird/issues/1315) Engine not preventing changes based on dependency of a trigger | 2006 | bug | **Still there.** Adding a NOT NULL column to the table a trigger inserts into (no column list) is accepted; the trigger fails later with a validation error. | `triage/1315` | yes |

## Found while grouping fixes

Pulled in out of order because they share a root cause with a fix brief in `phoenix/fixes/`. Checked on the same snapshot.

| Issue | Filed | Result | Brief |
|---|---|---|---|
| [#2251](https://github.com/FirebirdSQL/firebird/issues/2251) Data type unknown with CASE | 2008 | **Fixed.** Both parameters in `update … set b = case … then ? else ? end` are typed as blob. | parameter types |
| [#5748](https://github.com/FirebirdSQL/firebird/issues/5748) Parameter type inference with CAST around CASE | 2017 | **Still fails** - Data type unknown; the same `CASE` without the `CAST` prepares. | parameter types |
| [#6432](https://github.com/FirebirdSQL/firebird/issues/6432) Parameter length depends on COALESCE | 2019 | **Still there** - `coalesce(?, '')` types the parameter as `CHAR(0)`. | parameter types |
| [#4581](https://github.com/FirebirdSQL/firebird/issues/4581) gpre.cpp:1815 possible bad if test | 2013 | **Looks fixed** - the dialect switch test now reads `inp < 1 \|\| inp > 3`. Not related to the gpre quote bug. | - |

Next batch starts with the first open issue filed after #1337 (2006-09-19), oldest first.

## Batch 4 (2026-12-05)

Open bugs filed after #1337, oldest first, checked on master `9ee1900666` (6.0.0.2548, embedded, macOS arm64). Scripts in `triage/repro/<n>.sql`; the ones that `connect` expect the database from the script before them (`1509.sql` creates it).

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#1496](https://github.com/FirebirdSQL/firebird/issues/1496) Procedure keeps the old field default | 2006 | **Still there.** After `alter ... set default 2` and a commit, the cached procedure still inserts 1. asfernandes: all compiled statements, and constraints too. | Metadata cache work - firebird-devel |
| [#1497](https://github.com/FirebirdSQL/firebird/issues/1497) DDL accepts default '' for a date | 2007 | **Still there.** | **Fixed** on `fix/default-type-check` |
| [#1509](https://github.com/FirebirdSQL/firebird/issues/1509) Error messages for ROWS | 2007 | **Still there.** Errors name FETCH/FIRST/OFFSET/SKIP; `rows 2 to 1` gives 0 rows but `rows 3 to 1` and `rows 0 to 5` raise. ROWS is rewritten to FIRST/SKIP in the parser, so a ROWS-specific message needs that rewrite to change. | Candidate, needs a design |
| [#1560](https://github.com/FirebirdSQL/firebird/issues/1560) Message for a view's CHECK OPTION | 2007 | **Still there.** "CHECK constraint  on view or table" with an empty name. | **Fixed** on `fix/view-check-option` |
| [#1625](https://github.com/FirebirdSQL/firebird/issues/1625) Subquery in CASE | 2007 | **Can't reproduce.** The reported query (literals for the parameters) runs and returns both rows. | Close-out posted |
| [#1739](https://github.com/FirebirdSQL/firebird/issues/1739) Changing procedure parameters ignores dependents | 2007 | **Still there.** `ALTER` drops an input the caller passes; the caller fails with "Statement format outdated", stays `RDB$VALID_BLR = 1`, and **the backup doesn't restore** ("Parameter mismatch", "wrong number of arguments"). The input-parameter check in `delete_parameter` is commented out by hvlad pending a proper design. | firebird-devel - refuse vs. mark invalid + let gbak restore it |
| [#1923](https://github.com/FirebirdSQL/firebird/issues/1923) Column aliases missing | 2007 | **Partly fixed.** Negated constants and NULL are named CONSTANT; `-gen_id(...)` and `-char_length(...)` are still unnamed. The code comment asks whether they should be. | Naming choice, not a bug fix |
| [#1916](https://github.com/FirebirdSQL/firebird/issues/1916) Index of many unicode characters | 2007 | **Can't reproduce.** 63,454 single code points through an indexed UNICODE column, and U+FDFA up to six times. | Close-out posted |
| [#2157](https://github.com/FirebirdSQL/firebird/issues/2157) Unknown SYSTEM context variable | 2008 | **Still there**, arguably by design: SYSTEM raises, USER_SESSION returns NULL. | Leave |
| [#2243](https://github.com/FirebirdSQL/firebird/issues/2243) Double minus zero in indices | 2008 | **Can't reproduce.** `-0e0` and `0e0` match both ways through an index; a unique index refuses the pair. | Close-out posted |

## Batch 5 (2026-12-05)

Open bugs from #2084 on, oldest first, same master `9ee1900666`, embedded. Scripts in `triage/repro/<n>.sql`.

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#2084](https://github.com/FirebirdSQL/firebird/issues/2084) Error position in a derived table | 2007 | **Fixed** - line 4, column 8 as asked. | Close-out posted |
| [#2149](https://github.com/FirebirdSQL/firebird/issues/2149) Restore with inactive indices and explicit plans | 2008 | **Fixed** - restore warns and completes, PSQL kept. | Close-out posted |
| [#2227](https://github.com/FirebirdSQL/firebird/issues/2227) Object INDEX in use after RECREATE | 2008 | **Fixed** - the same error twice, DROP works. | Close-out posted |
| [#2288](https://github.com/FirebirdSQL/firebird/issues/2288) Zero-length identifier on DROP | 2008 | **Fixed** - "Zero length identifiers are not allowed". | Close-out posted |
| [#2591](https://github.com/FirebirdSQL/firebird/issues/2591) MAX over a float column with NaN | 2008 | **Still there, and wider**: MIN wrong too, WHERE differs with an index, NaN prints as `an`. | **Fixed** on `fix/nan-compare` |
| [#2264](https://github.com/FirebirdSQL/firebird/issues/2264) INTO assigns the same variable twice | 2008 | **Still there** (`into :n, :n` gives the last). Rejecting it would break the common "into :dummy, :dummy" idiom. | Design - leave unless a maintainer wants a warning |
| [#2857](https://github.com/FirebirdSQL/firebird/issues/2857) LIST delimiter from a column | 2009 | Not checked: asfernandes and dyemanov call a per-row delimiter valid since 2.5. | Leave |
| [#3140](https://github.com/FirebirdSQL/firebird/issues/3140) LPAD truncates a longer string | 2009 | Documented behaviour, same as Oracle, PostgreSQL and MySQL. | Leave |
| [#1625](https://github.com/FirebirdSQL/firebird/issues/1625), [#1902](https://github.com/FirebirdSQL/firebird/issues/1902), [#2008](https://github.com/FirebirdSQL/firebird/issues/2008) | 2007 | #1625 can't reproduce (batch 4). #1902 (DISTINCT with ORDER BY on another column) and #2008 (VARCHAR arrays in the slice API) are behaviour and API changes. | firebird-devel material |

## Batch 6 (2026-12-05)

Open bugs from #2264 to #2841, oldest first, same master `9ee1900666`, embedded.

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#2276](https://github.com/FirebirdSQL/firebird/issues/2276) Blob not found in an AFTER UPDATE trigger under a PSQL savepoint | 2008 | **Fixed** - both updates run, his_temp1 gets BLOB_0 and BLOB_1. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/2276#issuecomment-7436524486) |
| [#2309](https://github.com/FirebirdSQL/firebird/issues/2309) Problem at string_to_datetime | 2008 | **Bug 1 fixed in source** (`*p != '\0'`). Bug 2 is a doc comment (`MM:DD[:YY` vs what's parsed). | Close-out, from source |
| [#2391](https://github.com/FirebirdSQL/firebird/issues/2391) WHEN doesn't undo the block's work | 2008 | **Still the same**; dyemanov: intentional since the start. | Leave |
| [#2472](https://github.com/FirebirdSQL/firebird/issues/2472) isql -x and dependent computed fields | 2008 | **Fixed** - created as `COMPUTED BY (NULL)`, real expression set after all tables; the script replays. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/2472#issuecomment-7436524814) |
| [#2709](https://github.com/FirebirdSQL/firebird/issues/2709) BUGCHECK on the second COMMIT of failed DDL | 2009 | **Can't reproduce** - the FK across charsets commits, no bugcheck. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/2709#issuecomment-7436525156) |
| [#2827](https://github.com/FirebirdSQL/firebird/issues/2827) isql -x semicolon and line comment | 2009 | **Still there, and wider** - views, procedures, functions, triggers, packages, CHECKs. | **Fixed** on `fix/isql-extract-line-comment` |
| [#2667](https://github.com/FirebirdSQL/firebird/issues/2667), [#2679](https://github.com/FirebirdSQL/firebird/issues/2679), [#2752](https://github.com/FirebirdSQL/firebird/issues/2752), [#2841](https://github.com/FirebirdSQL/firebird/issues/2841) | 2008-09 | Checked 2026-12-06 (batch 17): #2667 fixed on `fix/derived-volatile-column`; #2752 fixed on master; #2841 a design question; #2679 needs the attached backup. | See batch 17 |

## Batch 7 (2026-12-05)

Open bugs #2856 to #3133, same master `9ee1900666`, embedded.

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#2856](https://github.com/FirebirdSQL/firebird/issues/2856) System domains blocking dropping of objects | 2009 | **Still there** - a procedure or function with a `TYPE OF RDB$n` parameter can never be dropped or altered. Columns and variables are fine. | **Fixed** on `fix/drop-shared-implicit-domain` |
| [#2984](https://github.com/FirebirdSQL/firebird/issues/2984) FK from a MON$ table | 2009 | **Fixed** - "Cannot CREATE/ALTER/DROP TABLE in SYSTEM schema". | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/2984#issuecomment-7437264076) |
| [#3076](https://github.com/FirebirdSQL/firebird/issues/3076) ALTER VIEW breaks dependent views | 2009 | **Still there** - the view on top keeps VARCHAR(1) and truncates. Same gap as #1739/#1496. | Added to `fixes/stale-dependents.md` |
| [#3129](https://github.com/FirebirdSQL/firebird/issues/3129) ALTER VIEW makes a view cycle | 2009 | **Still there** - `alter view v1 as select a from v2` (v2 on v1) is accepted; SELECT fails with "Too many Contexts". | **Fixed** on `fix/view-cycle` |
| [#3133](https://github.com/FirebirdSQL/firebird/issues/3133) Engine should stop useless views | 2009 | Not checked - a request for new checks. | firebird-devel |

## Batch 8 (2026-12-05)

Open bugs #3144 to #3440, same master `9ee1900666`, embedded.

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#3191](https://github.com/FirebirdSQL/firebird/issues/3191) WITH CHECK OPTION on a view of a procedure | 2010 | **Worse: crashes the engine** (SIGSEGV in `PASS1_make_context`). | **Fixed** on `fix/view-check-option-procedure` |
| [#3242](https://github.com/FirebirdSQL/firebird/issues/3242) Long string to double | 2010 | **Still there** - anything past 128 characters is "string right truncation". | **Fixed** on `fix/long-string-to-double` |
| [#3240](https://github.com/FirebirdSQL/firebird/issues/3240) Computed fields depending on computed fields | 2010 | **Fixed** - eight levels of CASE on CASE compute, no "request size limit exceeded". | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/3240#issuecomment-7437262568) |
| [#1213](https://github.com/FirebirdSQL/firebird/issues/1213) BIN_AND argument type mismatch | 2010 | **Fixed** - `bin_and(2, 2 + 4)` works. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/1213#issuecomment-7437262896) |
| [#3352](https://github.com/FirebirdSQL/firebird/issues/3352) ACOS argument out of range | 2010 | **Fixed** - the report's query returns 0. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/3352#issuecomment-7437263241) |
| [#3440](https://github.com/FirebirdSQL/firebird/issues/3440) ALTER VIEW of related views in one transaction | 2010 | **Fixed** - both ALTERs commit. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/3440#issuecomment-7437263595) |
| [#3151](https://github.com/FirebirdSQL/firebird/issues/3151) rand() in a subquery | 2009 | Uncorrelated subqueries are now evaluated once, so every row gets the same `rand()` with or without the derived table. By design since v3. | Leave |

## Batch 9 (2026-12-05)

Open bugs #3327 to #3551, same master `9ee1900666`.

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#3386](https://github.com/FirebirdSQL/firebird/issues/3386) isql doesn't show some SET options | 2010 | **Still there** - HELP SET misses EXEC_PATH_DISPLAY, LOCAL_TIMEOUT, SQLDA_DISPLAY, WARNINGS; SET misses the dialect. | **Fixed** on `fix/isql-help-set` |
| [#3441](https://github.com/FirebirdSQL/firebird/issues/3441) Leading spaces in gbak messages 200 and 265 | 2010 | **Still there**, but gbak prints `ERROR:` with no space after it, so that space is the only separator. Removing it gives `ERROR:missing...`. | Leave - comment if asked |
| [#3540](https://github.com/FirebirdSQL/firebird/issues/3540) Record size with computed fields | 2010 | **Fixed** - `select *` over three VARCHAR(25000) computed columns works; backup and restore succeed. | Close-out to draft |
| [#3442](https://github.com/FirebirdSQL/firebird/issues/3442) "Use CONNECT or CREATE DATABASE" with -input | 2010 | By design; hvlad: use `-quiet`. | Leave |
| [#3490](https://github.com/FirebirdSQL/firebird/issues/3490) Error codes differ for the same "doesn't exist" | 2010 | A design discussion (DSQL vs DYN codes). | firebird-devel |
| [#3327](https://github.com/FirebirdSQL/firebird/issues/3327), [#3361](https://github.com/FirebirdSQL/firebird/issues/3361), [#3551](https://github.com/FirebirdSQL/firebird/issues/3551) | 2010 | Intermittent (#3327), Java client attachment (#3361), client-side cursor code (#3551) - no plain recipe. | Not checked |

## Batch 10 (2026-12-05)

Open bugs #3580 to #3874, same master `9ee1900666`, embedded.

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#3646](https://github.com/FirebirdSQL/firebird/issues/3646) Blob vs non-blob comparisons | 2010 | **Still there** - blob and VARCHAR disagree against numbers, dates, booleans. | **Fixed** on `fix/blob-compare-priority` |
| [#3643](https://github.com/FirebirdSQL/firebird/issues/3643) WHEN ANY runs after a WHEN that matched | 2010 | **Still there** - both handlers run (`BlockNode::execute` doesn't stop at the first match). dyemanov: possibly Borland's intent, people may rely on it. | firebird-devel - a one-line `break`, but a semantics change |
| [#3647](https://github.com/FirebirdSQL/firebird/issues/3647) Can't drop a table with an AFTER INSERT trigger updating it | 2010 | **Fixed** - the table drops. | Close-out to draft |
| [#3790](https://github.com/FirebirdSQL/firebird/issues/3790) Can't widen a column used in a constraint | 2011 | **Still there** - "Cannot update index segment used by an Integrity Constraint". An engine restriction (votes 7). | firebird-devel |
| [#3771](https://github.com/FirebirdSQL/firebird/issues/3771) View with ORDER BY is read-only | 2011 | **Still there** - by the updatable-view rules. | Leave |
| [#3842](https://github.com/FirebirdSQL/firebird/issues/3842) Unknown alias reported as unknown column | 2011 | **Still there** - "Column unknown Z.RDB$RELATION_ID". Message wording. | Leave |
| [#3616](https://github.com/FirebirdSQL/firebird/issues/3616), [#3620](https://github.com/FirebirdSQL/firebird/issues/3620), [#3621](https://github.com/FirebirdSQL/firebird/issues/3621) | 2010 | Expression index on a subquery, and DISTINCT/GROUP BY on blobs - design, the last two duplicates of CORE-859. | firebird-devel |
| [#3732](https://github.com/FirebirdSQL/firebird/issues/3732) `select 1from rdb$database` | 2011 | asfernandes: fine, as other parsers do. | Leave |

## Batch 11 (2026-12-05)

Open bugs #3877 to #4070, same master `9ee1900666`, embedded.

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#4070](https://github.com/FirebirdSQL/firebird/issues/4070) FOR UPDATE OF with qualified columns | 2012 | **Still there** - "Token unknown" at the dot. No upstream PR. | **Fixed** on `fix/for-update-of-qualified` |
| [#1361](https://github.com/FirebirdSQL/firebird/issues/1361) LIKE/SIMILAR TO patterns longer than the field | 2011 | **Fixed** - long LIKE, SIMILAR TO, STARTING, CONTAINING and = parameters give answers, not truncation errors. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/1361#issuecomment-7438032623) |
| [#3879](https://github.com/FirebirdSQL/firebird/issues/3879) SIMILAR TO % with quantifiers | 2011 | **Fixed** (consistent) - `%?`, `%*`, `%+` and `%{1,2}` are all refused now. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/3879#issuecomment-7438033006) |
| [#3908](https://github.com/FirebirdSQL/firebird/issues/3908) isql aborts on NULL + 2 | 2011 | **Fixed** - the update leaves NULL, no abort. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/3908#issuecomment-7438033384) |
| [#3647](https://github.com/FirebirdSQL/firebird/issues/3647), [#3540](https://github.com/FirebirdSQL/firebird/issues/3540) | 2010 | **Fixed** (batches 9-10). | Close-outs posted: [#3647](https://github.com/FirebirdSQL/firebird/issues/3647#issuecomment-7438033733), [#3540](https://github.com/FirebirdSQL/firebird/issues/3540#issuecomment-7438034153) |

## Batch 12 (2026-12-05)

Open bugs #4087 to #4465, master `9ee1900666` (upstream moved to `5a3023e640` during the batch; nothing in it touches these).

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#4107](https://github.com/FirebirdSQL/firebird/issues/4107) Expression index reading its own table | 2012 | **Worse: crashes the engine** on the next insert. | **Fixed** on `fix/index-expression-self-read` |
| [#4214](https://github.com/FirebirdSQL/firebird/issues/4214) isc_decode_timestamp sets tm_isdst = 0 | 2012 | **Still there** - summer times an hour out through mktime(). | **Fixed** on `fix/decode-timestamp-isdst` |
| [#4332](https://github.com/FirebirdSQL/firebird/issues/4332) gbak usage text incomplete | 2012 | **Still there** - 18 switches don't name their value. | **Fixed** on `fix/gbak-usage-params` |
| [#4388](https://github.com/FirebirdSQL/firebird/issues/4388) CI_AI collation: GROUP BY, DISTINCT, = disagree | 2013 | **Still there, wrong results** - 3 rows into a unique key, rebuilding it fails, DISTINCT 2, GROUP BY 3, = matches only itself. Key building and compare disagree on expansions (Ü/UE) in `lc_narrow.cpp`. | **Fixed** on `fix/ci-ai-expansion-compare` (batch 17) |
| [#4206](https://github.com/FirebirdSQL/firebird/issues/4206) Array compare message mentions BLOB | 2012 | **Still there** - wording; a fix needs a new message number, already contested by #1560/#3129. | Later |
| [#4010](https://github.com/FirebirdSQL/firebird/issues/4010) Duplicate keys with NULLs in a unique index | 2011 | **Fixed** - the duplicate is refused; index and natural scan agree. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/4010#issuecomment-7441477869) |
| [#4067](https://github.com/FirebirdSQL/firebird/issues/4067) "cannot create index RDB$PRIMARYn" after a failed CREATE TABLE | 2012 | **Worse: crashes the engine** (rechecked). With AUTODDL on it's fixed; with `SET AUTODDL OFF` - dyemanov's guess on the issue - a failed CREATE TABLE (unknown domain, duplicate column, record too big) then the same name again in that transaction kills isql (exit 139). | **Fixed** on `fix/create-table-retry` |
| [#4177](https://github.com/FirebirdSQL/firebird/issues/4177) GTT recreate with self FK bugchecks | 2012 | **Fixed** - recreates, FK shown. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/4177#issuecomment-7441478416) |
| [#4249](https://github.com/FirebirdSQL/firebird/issues/4249) Index with 17 segments blocks later indexes | 2012 | **Fixed** - the next CREATE TABLE with a PK works. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/4249#issuecomment-7441479007) |
| [#4263](https://github.com/FirebirdSQL/firebird/issues/4263) `collate unicode =` on a CI_AI field is case-insensitive | 2013 | **Fixed** - case-sensitive now (0 rows for 'c' vs 'C'). | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/4263#issuecomment-7441479521) |
| [#3951](https://github.com/FirebirdSQL/firebird/issues/3951) Trailing spaces through an updatable view | 2011 | CHAR padding: the view column comes from `rdb$user` (CHAR). By design. | Leave |
| [#4420](https://github.com/FirebirdSQL/firebird/issues/4420), [#4465](https://github.com/FirebirdSQL/firebird/issues/4465) | 2013 | Lexer splits tokens without spaces (by design); status vector limit (dyemanov: design). | Leave |

## Batch 13 (2026-12-05)

Open bugs #4494 to #4726, upstream master `36fcb9c344`, embedded. Most of this stretch is improvements and feature requests.

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#4722](https://github.com/FirebirdSQL/firebird/issues/4722) MERGE sets ROW_COUNT to 1 | 2014 | **Still there** - 10 updated + 40 inserted gives ROW_COUNT 1 (the request's record counts say 50). No upstream PR. | **Fixed** on `fix/merge-row-count` |
| [#4538](https://github.com/FirebirdSQL/firebird/issues/4538) ALTER COLUMN TYPE ignores a new character set | 2013 | **Fixed** - ISO8859_1 to ISO8859_2 changes the column's character set (id 21 to 22). | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/4538#issuecomment-7441480023) |
| [#4719](https://github.com/FirebirdSQL/firebird/issues/4719) Spelling: "supress", "priviledge" | 2014 | **Fixed** - neither word is left anywhere in `src`. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/4719#issuecomment-7441480488) |
| [#4602](https://github.com/FirebirdSQL/firebird/issues/4602) LIKE on CHAR doesn't ignore padding | 2013 | By design per dyemanov (pattern match, padding significant); reporter agreed. | Leave |
| [#4522](https://github.com/FirebirdSQL/firebird/issues/4522) SQL error -206 | 2013 | A support question per dyemanov ("Column unknown VCST" - a string read as a name). | Leave |
| [#4618](https://github.com/FirebirdSQL/firebird/issues/4618) HAVING query "crashes" | 2013 | A slow IN subquery, not a crash, per dyemanov and Sean Leyne. | Leave |
| [#4631](https://github.com/FirebirdSQL/firebird/issues/4631) FK to a table without REFERENCES | 2013 | Privilege design discussion. | firebird-devel |
| [#4611](https://github.com/FirebirdSQL/firebird/issues/4611) DDL in autonomous transaction asserts | 2013 | Debug-build assert only (dyemanov); our builds are release. | Not checked |
| [#4712](https://github.com/FirebirdSQL/firebird/issues/4712), [#4721](https://github.com/FirebirdSQL/firebird/issues/4721) | 2014 | Invalid trigger left in cache (needs the reporter's database); optimizer plan with 1.2m rows. | Not checked yet |

## Batch 14 (2026-12-05)

Open bugs #4734 to #5099, upstream master `36fcb9c344`, embedded.

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#4852](https://github.com/FirebirdSQL/firebird/issues/4852) DB_KEY lookups through a concatenation | 2014 | **Still there, wrong results** - 6 conditions find 0 rows where a row-by-row check finds 1. No upstream PR. | **Fixed** on `fix/dbkey-concatenation` |
| [#5099](https://github.com/FirebirdSQL/firebird/issues/5099) SHOW TABLE and `isql -x` lose an FK's explicit index | 2015 | **Still there** - `-x` writes the FK with no `USING DESCENDING INDEX TEST_PID_DESC_FK`, so a restore from the script builds a different index. | **Fixed** on `fix/isql-fk-index` |
| [#4858](https://github.com/FirebirdSQL/firebird/issues/4858) UPDATE ... RETURNING rdb$db_key needs an alias | 2014 | **Fixed** - the procedure compiles and runs without the alias. | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/4858#issuecomment-7441480959) |
| [#5011](https://github.com/FirebirdSQL/firebird/issues/5011) CTE: final alias matching an earlier part | 2015 | **Fixed** - `select * from y as x` returns 1, no "cyclic dependencies". | [Close-out posted](https://github.com/FirebirdSQL/firebird/issues/5011#issuecomment-7441481557) |
| [#4734](https://github.com/FirebirdSQL/firebird/issues/4734) `order by f asc, f desc` | 2014 | asfernandes: an artificial check; behaviour is correct. | Leave |
| [#5031](https://github.com/FirebirdSQL/firebird/issues/5031), [#5036](https://github.com/FirebirdSQL/firebird/issues/5036), [#5078](https://github.com/FirebirdSQL/firebird/issues/5078) | 2015 | CHECK OPTION by select list (asfernandes assigned), UTF8 to NONE capacity, `-x` with a view-updating procedure. | Not checked yet |

## Batch 15 (2026-12-05)

Open bugs #5101 to #5310, master `9ee1900666` embedded (`num-base`), fixes cut from upstream `36fcb9c344`.

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#5250](https://github.com/FirebirdSQL/firebird/issues/5250) Incorrect result with VIEW and COALESCE | 2015 | **Still there, wrong results** - a view's COALESCE, CASE, IIF or `IS NULL` column keeps a value under an outer join that finds no row; a derived table gives NULL. No upstream PR. | **Fixed** on `fix/view-outer-join-expr` |
| [#5248](https://github.com/FirebirdSQL/firebird/issues/5248) FK with some NULL fields doesn't cascade | 2015 | **Still there** - a parent (1, NULL) can't be updated or deleted while a child is (1, NULL), though a child (5, NULL) needs no parent. firebird-qa pins this rule on purpose (after #8598). | Fixed on `fix/fk-null-parent-key`, **firebird-devel first** |
| [#5140](https://github.com/FirebirdSQL/firebird/issues/5140) CREATE OR ALTER VIEW and a generated domain | 2015 | **Still there** - a view on a view whose column is `cast(null as domain)` or a UNION blocks CREATE OR ALTER of the first: "cannot delete DOMAIN RDB$1, there are 1 dependencies". hvlad: no quick solution. | **Fixed** on `fix/view-shared-implicit-domain` (batch 17) |
| [#5106](https://github.com/FirebirdSQL/firebird/issues/5106) Computed field source stored badly | 2015 | **Fixed** - both computed fields keep their full source. | Close-out to draft |
| [#5301](https://github.com/FirebirdSQL/firebird/issues/5301) Comments after a view's last line lost | 2015 | **Fixed** - the trailing comments are in RDB$VIEW_SOURCE. | Close-out to draft |
| [#5114](https://github.com/FirebirdSQL/firebird/issues/5114) Error column inside a trailing comment | 2015 | isql answers first ("Expected end of statement"); the engine's position needs a driver prepare. | Not checked yet |
| [#5310](https://github.com/FirebirdSQL/firebird/issues/5310) UNION of NULL, date, number and string | 2015 | dyemanov quoted the standard's result-type rules. | Leave |
| [#5148](https://github.com/FirebirdSQL/firebird/issues/5148), [#5130](https://github.com/FirebirdSQL/firebird/issues/5130) | 2015 | Condition order is the optimizer's (asfernandes); literal checked at run time (asfernandes). | Leave |
| [#5262](https://github.com/FirebirdSQL/firebird/issues/5262) SET/DROP DEFAULT rebuilds the column's indices | 2015 | **Still there** - 100,000 rows: about 105,000 fetches per SET DEFAULT on an indexed column, 850 without the index. | **Fixed** on `fix/default-no-index-rebuild` |
| [#5240](https://github.com/FirebirdSQL/firebird/issues/5240) Duplicates in RDB$FORMATS | 2015 | **Fixed** - the attached scripts, run three times with real type changes, leave formats 1 and 2 only. | Close-out to draft |
| [#5187](https://github.com/FirebirdSQL/firebird/issues/5187) 'Malformed string' for long UTF8 RPAD | 2015 | **Fixed** - 10,921, 10,922 and 20,000 three-byte characters all work (6.0's longer strings). | Close-out to draft |
| [#5252](https://github.com/FirebirdSQL/firebird/issues/5252) Deadlock on DDL with AUTODDL OFF | 2015 | **Fixed** - the COMMIT now gives the real reason, "cannot update read-only view", no deadlock. | Close-out to draft |
| [#5265](https://github.com/FirebirdSQL/firebird/issues/5265) DROP TABLE while a package header references it | 2015 | **Fixed** - refused, also after ALTER PACKAGE drops the body. | Close-out to draft |
| [#5121](https://github.com/FirebirdSQL/firebird/issues/5121) MERGE result depends on the plan | 2015 | **Fixed** - both plans raise "Multiple source records cannot match the same target". | Close-out to draft |
| [#5110](https://github.com/FirebirdSQL/firebird/issues/5110) gbak and cyclic views | 2015 | Still accepted on master; `fix/view-cycle` (#3129) refuses the cycle. | Covered by #3129 |
| [#5277](https://github.com/FirebirdSQL/firebird/issues/5277), [#5317](https://github.com/FirebirdSQL/firebird/issues/5317) | 2015 | REFERENCES granted by default (robocop: compatibility) - with #4631; HASH differs by character set (Sean: expected). | firebird-devel; Leave |
| [#5169](https://github.com/FirebirdSQL/firebird/issues/5169) Excessive reads when filtering a derived table's evaluated column | 2015 | **Still there** - the `abs()` query takes 875 fetches, the plain one 82; filter above the LEFT JOIN. | **Fixed** on `fix/derived-expr-pushdown` (143 fetches, same plan as the plain query) |
| [#5114](https://github.com/FirebirdSQL/firebird/issues/5114) Error column inside a trailing comment | 2015 | **Fixed** - through the driver, "Unexpected end of command" now points at the last token (line 7, column 9), not into a comment. | Close-out to draft |
| [#5143](https://github.com/FirebirdSQL/firebird/issues/5143), [#5293](https://github.com/FirebirdSQL/firebird/issues/5293) | 2015 | Client version 6.3 kept for IB compatibility (AlexPeshkoff); gstat values correct (hvlad). | Leave |
| [#5327](https://github.com/FirebirdSQL/firebird/issues/5327) USING column hides the index | 2015 | **Still there** - 204,661 fetches through the USING column, 69,001 qualified; dyemanov: as designed. | **Fixed** on `fix/using-join-column` (68,215) |
| [#5267](https://github.com/FirebirdSQL/firebird/issues/5267) Unioned view, condition against a singleton subquery | 2015 | **Still there** - both union branches read NATURAL with `v.x = (select ...)`, the literal uses both indices. | **Fixed** on `fix/union-subquery-pushdown` (205,894 to 3,480 fetches on 200,000 rows) |
| [#5217](https://github.com/FirebirdSQL/firebird/issues/5217) Union view put first in the join order | 2015 | dyemanov: complex sources go first by design. | Leave |

## Batch 16 (2026-12-06)

Open bugs #5311 onwards, master `9ee1900666` embedded (`num-base`), fixes cut from upstream `36fcb9c344`.

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#5509](https://github.com/FirebirdSQL/firebird/issues/5509) BIN_SHL and BIN_SHR with a shift of 64 or more | 2016 | **Still there** - `bin_shr(120, 64)` gives 120, `bin_shl(1, 65)` 2; a count past 32 bits is cut, also on INT128. No upstream PR. | **Fixed** on `fix/bin-shift-width` |
| [#5487](https://github.com/FirebirdSQL/firebird/issues/5487) Recursive CTE with an alias equal to the root part | 2016 | **Fixed** - the issue's query returns 1, 2, 3. | Close-out to draft |
| [#5434](https://github.com/FirebirdSQL/firebird/issues/5434) Cast of text with more than nine digits to integer | 2016 | **Fixed** - `cast('25992.90000' as integer)` gives 25993, and to DECIMAL(9,2) with 15 digits works. | Close-out to draft |
| [#5360](https://github.com/FirebirdSQL/firebird/issues/5360) LPAD and RPAD in one statement | 2016 | **Fixed** - no "block size exceeds implementation restriction" (6.0's longer strings). | Close-out to draft |
| [#5630](https://github.com/FirebirdSQL/firebird/issues/5630) Several COMPUTED columns in one CREATE TABLE | 2016 | **Fixed** - every RDB$COMPUTED_SOURCE is right, also several added in one ALTER TABLE. | Close-out to draft |
| [#5529](https://github.com/FirebirdSQL/firebird/issues/5529) INSERT RETURNING through a view with a trigger | 2016 | asfernandes: views with triggers run user logic; the engine can only read the original source. | Leave |
| [#5646](https://github.com/FirebirdSQL/firebird/issues/5646) Cursor field computed by a subquery read twice | 2016 | **Still there** - "context already in use" on the second `c.id_1`; asfernandes thought a new BLR verb was needed. | **Fixed** on `fix/cursor-subquery-field` (renumbered contexts, no new verb) |
| [#5626](https://github.com/FirebirdSQL/firebird/issues/5626) Exception parameter after numeric overflow | 2016 | **Fixed** - the failed assignment leaves the old value (33), no -32536. | Close-out to draft |
| [#5679](https://github.com/FirebirdSQL/firebird/issues/5679) Trailing CR compares differently with an index | 2016 | **Still there** - `c1 <= 'C1#'` finds rows 1,4 natural, 1 through the index: index keys drop trailing blanks, so CR sorts after them. | firebird-devel - key format |
| [#5483](https://github.com/FirebirdSQL/firebird/issues/5483) UPPER of WIN1252 0x83 | 2016 | **Still there** - "Cannot transliterate character between character sets"; LOWER works. | Fix candidate |
| [#5578](https://github.com/FirebirdSQL/firebird/issues/5578) CASE of string literals gives CHAR | 2016 | dyemanov: the standard's result-type rules. | Leave |

## Batch 17 (2026-12-06) - oldest open first

The issues left "not checked" or "fix candidate" in earlier batches, oldest first. Master `9ee1900666` embedded (`num-base`), fixes cut from upstream `36fcb9c344`.

| Issue | Filed | Result | Next |
|---|---|---|---|
| [#2667](https://github.com/FirebirdSQL/firebird/issues/2667) GEN_ID in a derived table | 2009 | **Still there, wrong results** - `select f, f` gives 2 and 1; also NEXT VALUE, RAND, GEN_UUID, CTEs; `where mod(f, 2) = 0` returns odd values. | **Fixed** on `fix/derived-volatile-column` |
| [#2752](https://github.com/FirebirdSQL/firebird/issues/2752) Trigger shows active, works inactive | 2009 | **Fixed** - after the failed COMMIT and ROLLBACK, all four triggers are active and T1_BU fires (F12 = 'F11 = 2'). The COMMIT error names the column `<unknown>` (in UNREPORTED.md). | Close-out to draft |
| [#2841](https://github.com/FirebirdSQL/firebird/issues/2841) ROW_COUNT after EXECUTE STATEMENT | 2009 | Still 0; hvlad: not sure a dynamic statement should set it, use EXECUTE BLOCK. A design question. | firebird-devel |
| [#5031](https://github.com/FirebirdSQL/firebird/issues/5031) CHECK OPTION depends on the select list | 2015 | **Still there, wrong results** - a view of `n1` only refuses `n1 - 1` then `n1 + 1`, which a view of `id, n1` accepts. The check trigger finds the base row by matching OLD's view columns, so with `n1` alone it also checks other rows with the same `n1`. Matching by `OLD.RDB$DB_KEY` doesn't work: in the system trigger it isn't the base row's key (tried, violations then passed). asfernandes assigned. | Design-heavy - the check trigger needs the base row's identity |
| [#5036](https://github.com/FirebirdSQL/firebird/issues/5036) UTF8 column to fewer bytes of NONE | 2015 | **Still there, data lost** - the ALTER is accepted, then a 16-byte row can't be read. | **Fixed** on `fix/charset-none-capacity` |
| [#5078](https://github.com/FirebirdSQL/firebird/issues/5078) `isql -x` and a procedure writing to a trigger-updatable view | 2015 | **Still there** - the script fails: "cannot update read-only view". | **Fixed** on `fix/isql-extract-bodies-after-triggers` |
| [#4388](https://github.com/FirebirdSQL/firebird/issues/4388) CI_AI collation: =, GROUP BY, DISTINCT, keys disagree | 2013 | **Still there, wrong results** - keys treat Ü = UE, the comparison's expansion tie-breaker doesn't; PK rebuild fails, indexed `=` misses a row. | **Fixed** on `fix/ci-ai-expansion-compare` |
| [#2679](https://github.com/FirebirdSQL/firebird/issues/2679) | 2008 | Needs the reporter's attached backup - a download, so it waits for Andre's OK. | Waiting |
| [#5140](https://github.com/FirebirdSQL/firebird/issues/5140) CREATE OR ALTER VIEW and a generated domain | 2015 | **Still there** - "cannot delete DOMAIN RDB$1, there are 1 dependencies"; also the UNION shape. ALTER VIEW erased the old implicit domain while a view on it still used it. | **Fixed** on `fix/view-shared-implicit-domain` |
| [#5330](https://github.com/FirebirdSQL/firebird/issues/5330), [#5332](https://github.com/FirebirdSQL/firebird/issues/5332), [#5333](https://github.com/FirebirdSQL/firebird/issues/5333) | 2015 | Client key holders, page sanity checks, crypt plugin loading under the header lock - open design arguments between aafemt, hvlad and AlexPeshkoff; aafemt rolled his own change back. | Leave |
| [#5338](https://github.com/FirebirdSQL/firebird/issues/5338) Korean host name | 2015 | hvlad: non-ASCII host names aren't supported in the connection string; use the IP. | Leave |
| [#5352](https://github.com/FirebirdSQL/firebird/issues/5352) Altered child procedure not seen by its parent | 2016 | **Fixed** - with an attachment holding a transaction open, every attachment sees TEST CHANGED right after the commit (6.0 metadata cache). | Close-out to draft |
| [#5356](https://github.com/FirebirdSQL/firebird/issues/5356) rc script `daemon` call | 2016 | **Still in the template** - `firebird.init.d.mandrake.in` (RedHat family) has the same `daemon --user=... "export ...; $GUARDIAN ..."` line; the reporter's fix is `--check="$GUARDIAN"`. Needs EL6 initscripts to prove (end of life). | Fix candidate - untested environment |
| [#5366](https://github.com/FirebirdSQL/firebird/issues/5366) User attributes limited to 32 octets | 2016 | **Fixed** - a first name of 32 two-byte characters (64 octets) is stored. | Close-out to draft |
| [#5371](https://github.com/FirebirdSQL/firebird/issues/5371) Count on a table with a binary blob slow | 2016 | **Fixed** - 246,000 rows: 0.046 s with the blob, 0.051 s with VARCHAR. | Close-out to draft |
| [#5376](https://github.com/FirebirdSQL/firebird/issues/5376) Sweep starts twice after a restart | 2016 | Needs the reporter's attached database (Next - OIT > 11 million) - a download, so it waits for Andre's OK. | Waiting |
| [#5379](https://github.com/FirebirdSQL/firebird/issues/5379) `isql -x` view on a view not yet created | 2016 | Still fails on master, but the schema is a cycle (V2 reads V1, V1 is altered to read V2): `fix/view-cycle` (#3129) refuses the ALTER. | Covered by #3129 |
| [#5380](https://github.com/FirebirdSQL/firebird/issues/5380) COMPUTED BY declared BLOB loses subtype and charset | 2016 | Works as declared - plain `BLOB` is SUB_TYPE BINARY; the implicit columns keep TEXT and the character set. | Leave |
| [#5383](https://github.com/FirebirdSQL/firebird/issues/5383), [#5390](https://github.com/FirebirdSQL/firebird/issues/5390), [#5400](https://github.com/FirebirdSQL/firebird/issues/5400) | 2016 | Shutdown under many ES/EDS attachments, slow ISQL exit at shutdown (2.5 only), an intermittent gbak error on a customer machine. | Leave - need the reporter's environment |
| [#5392](https://github.com/FirebirdSQL/firebird/issues/5392) Cached field privileges after a column GRANT | 2016 | **Still there** - after `grant update(i) on t to test` a procedure compiled before still says "no permission for COLUMN T.I"; a fresh process runs it. PR #81 (romansimakov) was closed in 2025 as aimed at 2.5. | **Fixed** on `fix/column-security-class-cache` |
| [#5397](https://github.com/FirebirdSQL/firebird/issues/5397) Older connection nulls a newly added column | 2016 | **Fixed** - the older attachment's UPDATE keeps the new column's value. | Close-out to draft |
| [#5398](https://github.com/FirebirdSQL/firebird/issues/5398) Blob variables grow the database | 2016 | asfernandes: needs a blob API (as DBMS_LOB) - design. | Leave |
| [#5416](https://github.com/FirebirdSQL/firebird/issues/5416) RDB$FIELD_LENGTH of system CHAR/VARCHAR | 2016 | dyemanov: identifiers are limited in bytes, the length is right. | Leave |
| [#5435](https://github.com/FirebirdSQL/firebird/issues/5435) Cancelling a fetch | 2016 | A remote protocol design proposal. | Leave |
| [#5454](https://github.com/FirebirdSQL/firebird/issues/5454) False FK on the 7th iteration | 2016 | Needs the attached script (.7z) - a download, so it waits for Andre's OK. | Waiting |
| [#5457](https://github.com/FirebirdSQL/firebird/issues/5457) Flow after an exception raised in an inner handler | 2016 | **Looks fixed** - rebuilt from the description (the test case is an attached .7z): start > inner > handler1 > outer > end, nothing after the raise runs. | Close-out to draft, saying it's rebuilt |
| [#5471](https://github.com/FirebirdSQL/firebird/issues/5471) isql SHOW CHECK | 2016 | **Still there** - `show check` is a "Command error", a constraint's name is taken for a table's. | **Fixed** on `fix/isql-show-check` |
| [#5459](https://github.com/FirebirdSQL/firebird/issues/5459) Dates before year 100 from 2.0 | 2016 | dyemanov: there's no switch; support question. | Leave |
| [#5478](https://github.com/FirebirdSQL/firebird/issues/5478) Segfault when the process exits with a sweep thread starting | 2016 | AlexPeshkoff's own issue with six commits; a startup/exit race. | Leave - core developer's |
| [#5483](https://github.com/FirebirdSQL/firebird/issues/5483) UPPER of WIN1252 0x83 | 2016 | **Still there** - "Cannot transliterate": the generic UPPER goes through UTF-16 and U+0191 has no WIN1252 code. | **Fixed** on `fix/upper-unmappable-char` |
| [#5490](https://github.com/FirebirdSQL/firebird/issues/5490) `isql -x` and an exception message's character set | 2016 | **Still there** - a WIN1251 message extracted with `-ch utf8` comes out as mojibake: RDB$EXCEPTIONS keeps the creating connection's bytes. aafemt: system text should be UTF8 - an ODS question. | firebird-devel |
| [#5493](https://github.com/FirebirdSQL/firebird/issues/5493) UPDATE OR INSERT after its PK moves | 2016 | **Still there, new symptom** - after dropping the PK on U and adding one on V, the cached procedure fails with "index unexpectedly deleted" (`BTR_find_page`, msg 260): its UPDATE part keeps the old index id. A cached SELECT or INSERT in the same situation recompiles and is right. In the 6.0 metadata cache, which upstream is still working on. | firebird-devel - with the new symptom |
| [#5530](https://github.com/FirebirdSQL/firebird/issues/5530) fbsvcmgr repeats the log's last line | 2016 | 2.5 only, per the title. | Leave |
| [#5535](https://github.com/FirebirdSQL/firebird/issues/5535) SHOW of nothing is an error under BAIL | 2016 | **Still there** - "There are no domains" ends a BAIL script with exit 1. Making it a warning changes isql's error contract that scripts and firebird-qa read. | firebird-devel |
| [#5538](https://github.com/FirebirdSQL/firebird/issues/5538) Persian UPPER/LOWER in UTF8 | 2016 | **Fixed** - UPPER and LOWER of 'علی' return it unchanged (no case in Arabic script). | Close-out to draft |
| [#5539](https://github.com/FirebirdSQL/firebird/issues/5539), [#5541](https://github.com/FirebirdSQL/firebird/issues/5541) | 2016 | Auth plugin names' case (aafemt: up to core developers); external procedure without inputs (asfernandes' own). | Leave |
| [#5542](https://github.com/FirebirdSQL/firebird/issues/5542) gbak and spaces in the file name | 2016 | Works on macOS through the service manager; the report is Windows-only (gbak's own argument handling there), not checked here. | Windows check needed |
| [#5550](https://github.com/FirebirdSQL/firebird/issues/5550) COMMIT after DROP DATABASE stops the script | 2016 | **Still there** - under BAIL the script ends with exit 1, silently under `-q`. | **Fixed** on `fix/isql-commit-without-db` |
| [#5552](https://github.com/FirebirdSQL/firebird/issues/5552) SHOW PROCEDURE crashes isql | 2016 | **Fixed** - shows the procedure with its TYPE OF COLUMN parameters. | Close-out to draft |
| [#5558](https://github.com/FirebirdSQL/firebird/issues/5558) GRANT after a grant to a package | 2016 | **Still there, worse** - "bad ACL (293)"; on 6.0 embedded the process aborts (exit 134). `squeeze_acl` has no case for `id_package`. | **Fixed** on `fix/grant-package-acl` |
| [#5561](https://github.com/FirebirdSQL/firebird/issues/5561) EDS pool compares connection strings by local FS rules | 2016 | Windows client against a Linux server - not testable here. | Leave |
| [#5565](https://github.com/FirebirdSQL/firebird/issues/5565) RETURNING a blob of a row deleted in its own transaction | 2016 | With a commit before the DELETE it works; within one transaction "BLOB not found" - aafemt: expected (the blob goes with its only record version). | Leave |
| [#5566](https://github.com/FirebirdSQL/firebird/issues/5566) CAST to VARCHAR follows the locale | 2016 | **Fixed** - under es_ES.UTF-8 DOUBLE, FLOAT and NUMERIC all cast with a dot. | Close-out to draft |
| [#5568](https://github.com/FirebirdSQL/firebird/issues/5568) LPAD message length error | 2016 | **Fixed** - `lpad('', t_value, '-')` returns -, --, ---. | Close-out to draft |
| [#5571](https://github.com/FirebirdSQL/firebird/issues/5571) COMMIT RETAINING transactions disappear | 2016 | Not reproducible by the reporter either. | Leave |
| [#5575](https://github.com/FirebirdSQL/firebird/issues/5575) Input parameter mismatch altering a recursive procedure | 2016 | **Fixed** - the ALTER with the new parameter succeeds in the same connection. | Close-out to draft |
| [#5576](https://github.com/FirebirdSQL/firebird/issues/5576) Empty name in "object PROCEDURE \"\" is in use" | 2016 | **Gone** - on 6.0 the ALTER succeeds while another attachment runs the procedure (versioned metadata cache), so the message doesn't come up. | Close-out to draft |
| [#5587](https://github.com/FirebirdSQL/firebird/issues/5587), [#5592](https://github.com/FirebirdSQL/firebird/issues/5592), [#5625](https://github.com/FirebirdSQL/firebird/issues/5625) | 2016 | Plan choice on the reporter's data (attachments); EXECUTE BLOCK parameters are DSQL parameters (dyemanov: by design, wider issue); dates from 2.1 with bad time parts (support). | Leave |
| [#5627](https://github.com/FirebirdSQL/firebird/issues/5627) Wrong line number in the call stack | 2016 | **Fixed** - the error points at line 13, the SELECT, counted from CREATE. | Close-out to draft |
| [#5629](https://github.com/FirebirdSQL/firebird/issues/5629) OVERLAY on a binary blob | 2016 | **Still there, data corruption** - the first row comes back as dots. | **Fixed** on `fix/overlay-binary-blob` |
| [#5631](https://github.com/FirebirdSQL/firebird/issues/5631) No error on prepare after execute (P13) | 2016 | Client protocol behaviour; mrotteveel asked whether it's an optimisation. | Leave |
| [#5642](https://github.com/FirebirdSQL/firebird/issues/5642) BETWEEN in a subselect slow | 2016 | Needs the attached data (zip). | Waiting |
| [#5650](https://github.com/FirebirdSQL/firebird/issues/5650) No error fetching an untransliterable UTF8 blob | 2016 | **Fixed** - a WIN1252 connection gets "Cannot transliterate character between character sets" for the blob row. | Close-out to draft |
| [#5669](https://github.com/FirebirdSQL/firebird/issues/5669), [#5670](https://github.com/FirebirdSQL/firebird/issues/5670) | 2016 | An assert in a custom debug build under the reporter's test suite; UPDATE of RDB$INDICES refused since 3.0 by design. | Leave |
| [#5682](https://github.com/FirebirdSQL/firebird/issues/5682) isql drops non-UTF8 stdin under a UTF-8 locale | 2016 | **Still there** (seen today on macOS, in UNREPORTED.md until found here) - AlexPeshkoff: editline's behaviour, set the locale to match the input. | Leave - design |
| [#5686](https://github.com/FirebirdSQL/firebird/issues/5686), [#5693](https://github.com/FirebirdSQL/firebird/issues/5693) | 2016 | fbsvcmgr info on 2.5 Classic; stopping the service after a consistency check (Windows service). | Leave |
| [#5696](https://github.com/FirebirdSQL/firebird/issues/5696) Restore fails while a trace session runs | 2016 | **Fixed** - with `action_trace_start` running, `gbak -rep` through the server succeeds (server built from upstream `36fcb9c344` plus the unrelated OVERLAY fix). | Close-out to draft |
| [#5711](https://github.com/FirebirdSQL/firebird/issues/5711) `'01-01-' || (extract(year ...) - 1)` truncation | 2017 | **Fixed** - returns 01-01-2025. | Close-out to draft |
| [#5717](https://github.com/FirebirdSQL/firebird/issues/5717) DROP CONSTRAINT c, DROP column in one ALTER | 2017 | **Still there** - "CONSTRAINT C_FOO does not exist" for a CHECK or UNIQUE on the column. While testing: dropping a column removes every CHECK of the table (not reported, 6.0 only). | **Fixed** on `fix/drop-constraint-and-column`; the CHECK loss on `fix/drop-column-check-cleanup` |
| [#5724](https://github.com/FirebirdSQL/firebird/issues/5724), [#5730](https://github.com/FirebirdSQL/firebird/issues/5730), [#5732](https://github.com/FirebirdSQL/firebird/issues/5732) | 2017 | ALTER DOMAIN CHECK slow on a domain used in 300 tables (hvlad: dependency rebuild); a corrupt customer database (hvlad: pointer pages); "request depth exceeded" fixed in 2.5.6 (dyemanov). | Leave |
| [#5748](https://github.com/FirebirdSQL/firebird/issues/5748) Parameter type through CAST around CASE | 2017 | Fixed on `fix/parameter-types-in-expressions`, claim already posted. | Covered |
| [#5761](https://github.com/FirebirdSQL/firebird/issues/5761), [#5782](https://github.com/FirebirdSQL/firebird/issues/5782) | 2017 | NOT NULL FK on a populated table (workaround documented); DROP EXTERNAL FUNCTION "TRIM" (AlexPeshkoff: not reproduced). | Leave |
| [#5775](https://github.com/FirebirdSQL/firebird/issues/5775) Column privileges after a rename | 2017 | **Still there, worse** - RDB$USER_PRIVILEGES keeps the old name: `isql -x` replay fails, and after a later GRANT a new column of the old name is granted while REVOKE on the renamed one doesn't take. | **Fixed** on `fix/rename-column-privileges` |
| [#5789](https://github.com/FirebirdSQL/firebird/issues/5789) gbak -se exit code | 2017 | **Still there, not only Windows** - a truncated backup through the service manager exits 0 on macOS. | **Fixed** on `fix/gbak-service-exit-code` |
| [#5792](https://github.com/FirebirdSQL/firebird/issues/5792), [#5842](https://github.com/FirebirdSQL/firebird/issues/5842) | 2017 | REVOKE on the reporter's database (attachment); isql crash with a UTF-8 Windows console. | Leave |
| [#5823](https://github.com/FirebirdSQL/firebird/issues/5823) Index on a column added with a domain default | 2017 | **Fixed** - through the index the 3 rows with the default are found, as by a scan. | Close-out to draft |
| [#5778](https://github.com/FirebirdSQL/firebird/issues/5778) gbak "table id is not defined" under concurrent DDL | 2017 | Active with hvlad (repro attached by the reporter). | Leave - upstream active |
| [#5793](https://github.com/FirebirdSQL/firebird/issues/5793) Result rows wider than 64 KB | 2017 | **Fixed** - rows of 10, 20 and 40 VARCHAR(4000) columns (up to about 160 KB) fetch intact through the server. | Close-out to draft |
| [#5821](https://github.com/FirebirdSQL/firebird/issues/5821), [#5849](https://github.com/FirebirdSQL/firebird/issues/5849) | 2017 | fbudf on 2.5.7, not reproducible; TRA_detach_request crash - hvlad's workaround committed, waiting on the user. | Leave |
| [#5882](https://github.com/FirebirdSQL/firebird/issues/5882) DROP PROCEDURE with an RDB$FIELD_NAME parameter | 2017 | **Fixed** - the drop commits. | Close-out to draft |
| [#5899](https://github.com/FirebirdSQL/firebird/issues/5899) Computed column keeps its type after the source column grows | 2017 | **Still there** - also for a plain `computed by (f1)` on the same table: VARCHAR(6) stays after f1 becomes VARCHAR(8), reading truncates. asfernandes: an explicit type shouldn't change. Recomputing implicit types is new behaviour. | firebird-devel |
| [#5918](https://github.com/FirebirdSQL/firebird/issues/5918) Rolled-back function stays cached | 2017 | **Fixed** - the re-created function returns 2. | Close-out to draft |
| [#5946](https://github.com/FirebirdSQL/firebird/issues/5946) Crash recreating master/detail with different character sets | 2017 | **Fixed** - no crash, the commit goes through. | Close-out to draft |
| [#5955](https://github.com/FirebirdSQL/firebird/issues/5955), [#5956](https://github.com/FirebirdSQL/firebird/issues/5956) Crash on a table "renamed" in RDB$RELATIONS | 2017 | Can't happen any more - UPDATE of RDB$RELATIONS is refused since 3.0. | Close-out to draft |
| [#5988](https://github.com/FirebirdSQL/firebird/issues/5988) Malformed string for a non-ASCII EXCEPTION message | 2018 | **Still there** on a NONE connection. | **Fixed** on `fix/exception-message-none` |
| [#6008](https://github.com/FirebirdSQL/firebird/issues/6008) Index expression with a literal | 2018 | **Fixed** - `col || 0` no longer matches the `col || '00'` index (plan NATURAL, count 1). | Close-out to draft |
| [#6022](https://github.com/FirebirdSQL/firebird/issues/6022) "context already in use" with a CTE and IN subquery | 2018 | **Fixed** - the issue's query and EXISTS/ANY variants work. | Close-out to draft |
| [#6011](https://github.com/FirebirdSQL/firebird/issues/6011) UPDATE hangs | 2018 | Needs the reporter's backup (.7z). | Waiting |
| [#6014](https://github.com/FirebirdSQL/firebird/issues/6014) isql CONNECT with a `--` comment | 2018 | **Fixed** - CONNECT and CREATE DATABASE with `--` or `/* */` work (new FrontendParser). | Close-out to draft |
| [#6037](https://github.com/FirebirdSQL/firebird/issues/6037), [#6055](https://github.com/FirebirdSQL/firebird/issues/6055) | 2018 | Identity RESTART corruption (attached scripts/db, hvlad split it in two); a support question. | Waiting / Leave |
| [#6060](https://github.com/FirebirdSQL/firebird/issues/6060) Extra calls of a user function with GROUP BY | 2018 | Non-deterministic stored functions per reference - the "not covered" part of #2667. | firebird-devel |
| [#6061](https://github.com/FirebirdSQL/firebird/issues/6061) WHERE on a GEN_ID derived column | 2018 | **Still there** on master (3, 5, 7...). | **Fixed** by `fix/derived-volatile-column` (#2667): 2, 4, 6, 8, 10 |
| [#6065](https://github.com/FirebirdSQL/firebird/issues/6065) ROW_COUNT across positioned UPDATEs | 2018 | **Still there** - 1, 2, 3. | **Fixed** on `fix/positioned-row-count` |
| [#6074](https://github.com/FirebirdSQL/firebird/issues/6074) Procedure BLR keeps a domain's old size | 2018 | **Still there** - after ALTER DOMAIN to VARCHAR(2), the procedure's CASE still truncates to 1. Recompiling dependants on a domain change is design. | firebird-devel |
| [#6087](https://github.com/FirebirdSQL/firebird/issues/6087) CREATE USER ... TAGS (...) GRANT ADMIN ROLE | 2018 | **Fixed** - the statement parses and runs. | Close-out to draft |
| [#6109](https://github.com/FirebirdSQL/firebird/issues/6109) Nested aggregation allowed | 2018 | **Fixed** - "Nested aggregate and window functions are not allowed". | Close-out to draft |
| [#6110](https://github.com/FirebirdSQL/firebird/issues/6110) Crash after ALTER FUNCTION result type (UTF8) | 2018 | **Fixed** - no crash; the old connection gets "Statement format outdated", a new one recompiles and reports the real truncation (58 into CHAR(26)). | Close-out to draft |
| [#6123](https://github.com/FirebirdSQL/firebird/issues/6123) UNICODE_CI crash on macOS | 2018 | **Fixed** - measured on macOS: database UTF8 COLLATION UNICODE_CI, =, DISTINCT and an index all work. | Close-out to draft |
| [#6136](https://github.com/FirebirdSQL/firebird/issues/6136) Garbage in a descending compound index | 2018 | Not measured yet - 6.0 gstat output needs reading differently. | Not checked yet |
| [#6152](https://github.com/FirebirdSQL/firebird/issues/6152), [#6177](https://github.com/FirebirdSQL/firebird/issues/6177) | 2018 | Duplicate of CORE-2782 (dyemanov); a hex literal makes the string OCTETS (mrotteveel: expected). | Leave |
| [#6159](https://github.com/FirebirdSQL/firebird/issues/6159) GROUP BY an expression with a subquery | 2018 | **Still there** - "Invalid expression in the select list" for GROUP BY 2 (or the full expression) when it holds any subquery; a derived table works. RseNode::dsqlMatch compares contexts, and the check was reversed once already (CORE-4084). | firebird-devel - matching subqueries |
| [#6181](https://github.com/FirebirdSQL/firebird/issues/6181) CREATE OR ALTER FUNCTION over a legacy UDF keeps RDB$LEGACY_FLAG | 2018 | **Fixed** - the flag is 0 afterwards and the function runs. | Close-out to draft |
| [#6182](https://github.com/FirebirdSQL/firebird/issues/6182) UNION columns of functions have no name | 2018 | **Still there** - empty name and alias for RDB$GET_CONTEXT, UPPER, CAST, ADD, CASE... | **Fixed** on `fix/union-column-names` |
| [#6186](https://github.com/FirebirdSQL/firebird/issues/6186) Reverse LIKE with '%' | 2018 | Needs the attached database (.7z). | Waiting |
| [#6193](https://github.com/FirebirdSQL/firebird/issues/6193) USAGE vs ALTER on sequences | 2018 | A privilege design question (romansimakov, mrotteveel, sim1984 discussing). | firebird-devel |
| [#6196](https://github.com/FirebirdSQL/firebird/issues/6196) ORDER BY a CI column, then another | 2018 | **Still there** - a1, a3, A2. | **Fixed** on `fix/sort-ci-multi-key` |
| [#6197](https://github.com/FirebirdSQL/firebird/issues/6197) ALTER of a missing trigger with OLD | 2018 | **Still there** - "Column unknown OLD.I". | **Fixed** on `fix/alter-missing-trigger` |
| [#6242](https://github.com/FirebirdSQL/firebird/issues/6242), [#6244](https://github.com/FirebirdSQL/firebird/issues/6244), [#6352](https://github.com/FirebirdSQL/firebird/issues/6352) | 2019 | Concurrent CREATE TABLE (attached batch files); trigger-alter crash on a custom build (stack trace only); gfix shutdown crash (stack trace only). | Waiting / Leave |
| [#6255](https://github.com/FirebirdSQL/firebird/issues/6255) UPDATE overwrites its own trigger's changes | 2019 | Stable cursor: dyemanov, asfernandes and hvlad call it undefined behaviour to update the same table from its trigger. | firebird-devel |
| [#6343](https://github.com/FirebirdSQL/firebird/issues/6343) Predicate copied across text fields of different collations | 2019 | **Still there, wrong results** - outer join loses T_CS's half for LIKE or =, inner join loses the row. | **Fixed** on `fix/distribute-equalities-collation` |
| [#6351](https://github.com/FirebirdSQL/firebird/issues/6351) Missing isc_lock_timeout | 2019 | Needs two contending attachments; not checked yet. | Not checked yet |
| [#6355](https://github.com/FirebirdSQL/firebird/issues/6355), [#6360](https://github.com/FirebirdSQL/firebird/issues/6360), [#6397](https://github.com/FirebirdSQL/firebird/issues/6397), [#6423](https://github.com/FirebirdSQL/firebird/issues/6423) | 2019 | Needs the attached db; isql's SET TRANSACTION scope is per transaction by design; 2.5 only; CURRENT_USER named USER (historical alias, mrotteveel unsure). | Leave |
| [#6382](https://github.com/FirebirdSQL/firebird/issues/6382) `isql -x` and computed columns with a collation | 2019 | The script now replays, but the copy's computed columns lose their collation. | **Fixed** on `fix/isql-computed-collation` |
| [#6398](https://github.com/FirebirdSQL/firebird/issues/6398) Computed column extracted before the column it reads | 2019 | **Fixed** - placeholders first, expressions at the end; the replay works. | Close-out to draft |
| [#6415](https://github.com/FirebirdSQL/firebird/issues/6415) GROUP BY on an outer field in a subquery | 2019 | Still "Cannot use an aggregate or window function in a GROUP BY clause"; the message is misleading but the query is invalid either way. | Leave - message wording |
| [#6432](https://github.com/FirebirdSQL/firebird/issues/6432) | 2019 | Covered by `fix/parameter-types-in-expressions` (#547/#5748/#6432). | Covered |

| [#6441](https://github.com/FirebirdSQL/firebird/issues/6441) Crash with full shutdown and looping attaches (3.0 SS) | 2019 | **Not reproduced** on upstream `36fcb9c344` SuperServer, macOS: 8 parallel isql loops, 7,175 refused attaches over 4 minutes, with and without the report's firebird.conf settings - server alive, nothing in firebird.log. | Close-out to draft |
| [#6443](https://github.com/FirebirdSQL/firebird/issues/6443) Wrong error checking for pread / pwrite | 2019 | **Fixed** by ba516f68a8 (in master); unix.cpp checks a signed `bytes < 0` now. | Close-out to draft |
| [#6447](https://github.com/FirebirdSQL/firebird/issues/6447) External table names not converted to the OS character set | 2019 | Read in source: `ext.cpp` hands the stored UTF-8 name to `fopen` unconverted, where database names go through `ISC_utf8ToSystem`. Shows on Windows only (macOS names are UTF-8); on a Unix server in a C locale the conversion would refuse names that work today. Needs a Windows build to prove. | Brief - Windows |
| [#6467](https://github.com/FirebirdSQL/firebird/issues/6467) Crash on a too-long expression | 2019 | CORE-6223, the duplicate of #739 - covered by `fix/deep-expression-crash`; its PR now names #6467 too. | Covered |
| [#6469](https://github.com/FirebirdSQL/firebird/issues/6469) Database becomes inaccessible | 2019 | No repro, no version past 3.0.4; hvlad asked for 3.0.5 and a dump, no reply since. | Leave |
| [#6470](https://github.com/FirebirdSQL/firebird/issues/6470) nbackup header gives a dead e-mail address | 2019 | **Still there** - `skidder@bssys.com` in the header. | **Fixed** on `fix/nbackup-header-email` |
| [#6478](https://github.com/FirebirdSQL/firebird/issues/6478) ALTER of an ON CONNECT trigger with ON CONNECT | 2020 | By design: hvlad - a DATABASE trigger's type can't change, so ALTER doesn't take ON CONNECT; `alter trigger t active as ...` works, the reporter confirmed. | Close-out to draft |
| [#6491](https://github.com/FirebirdSQL/firebird/issues/6491) UPDATE through a view WITH CHECK OPTION needs all columns granted | 2020 | **Still there** - "no permission for UPDATE access to COLUMN V_TEST2.ID"; any view with triggers, at prepare. | **Fixed** on `fix/view-trigger-column-grant` |
| [#6499](https://github.com/FirebirdSQL/firebird/issues/6499) TYPE OF COLUMN on a view keeps a deleted domain | 2020 | **Still there, crashes** - AA_EXT names a deleted RDB$n; selecting from it in a new connection kills the engine (SIGSEGV). Also via ALTER TABLE under a view. | **Fixed** on `fix/type-of-view-column-source` |
| [#6500](https://github.com/FirebirdSQL/firebird/issues/6500) Cannot alter or drop procedure - "there are x dependencies" | 2020 | **Still there, crashes** - the #6499 fault through ALTER VIEW: Q's TYPE OF COLUMN parameters keep GL_USER's domains, ALTER GL_USER deletes them, Q kills the engine from a new connection. | **Fixed** on `fix/type-of-view-column-source` (with #6499) |
| [#6509](https://github.com/FirebirdSQL/firebird/issues/6509) A CTE reading an outer alias | 2020 | Unchanged on master: `with z as (select u.d ...)` errors (Column unknown U.D) when Z is unused, and resolves U when Z is expanded inside a correlated EXISTS. hvlad: the error is right, unsure about the other half. Rejecting it always would break queries that run today. | firebird-devel |
| [#6535](https://github.com/FirebirdSQL/firebird/issues/6535) `isql -x` and a hex external body | 2020 | **Still there** - `as x'000100'` extracts as `AS ''`. | **Fixed** on `fix/isql-external-body-hex` |
| [#6540](https://github.com/FirebirdSQL/firebird/issues/6540) CREATE SEQUENCE instead of CREATE GENERATOR in `isql -x` | 2020 | Unchanged - still `CREATE GENERATOR PUBLIC.S1 START WITH 1`. An improvement (Sean retyped it); the change itself is one word, but firebird-qa's expected extracts would all move. | firebird-devel |
| [#6563](https://github.com/FirebirdSQL/firebird/issues/6563), [#6568](https://github.com/FirebirdSQL/firebird/issues/6568) NULL IN (...) is FALSE, not NULL | 2020 | asfernandes' upstream PR #269 (draft, open) fixes both. | Upstream PR - leave |
| [#6479](https://github.com/FirebirdSQL/firebird/issues/6479), [#6486](https://github.com/FirebirdSQL/firebird/issues/6486), [#6539](https://github.com/FirebirdSQL/firebird/issues/6539), [#6556](https://github.com/FirebirdSQL/firebird/issues/6556), [#6567](https://github.com/FirebirdSQL/firebird/issues/6567), [#6771](https://github.com/FirebirdSQL/firebird/issues/6771) | 2020 | Default firebird.conf values, DECFLOAT SUM accuracy, a domain CHECK message, nbackup restore to stdout, the date for TIME WITH TIME ZONE, docs in the installer - improvements and settings choices, not bugs. | firebird-devel / Leave |
| [#6488](https://github.com/FirebirdSQL/firebird/issues/6488), [#6489](https://github.com/FirebirdSQL/firebird/issues/6489) | 2020 | MinGW build question; glibc-2.31 failure in the cmake build (AlexPeshkoff: cmake isn't the official build, autoconf works). | Leave |
| [#6503](https://github.com/FirebirdSQL/firebird/issues/6503), [#6582](https://github.com/FirebirdSQL/firebird/issues/6582) | 2020 | A missing UDF module (support question, dyemanov); dead TCP attachments on 2.5.4 after a router restart, asked to try 3.0, no reply. | Leave |
| [#6512](https://github.com/FirebirdSQL/firebird/issues/6512) gbak restore with the FB/Java plugin | 2020 | Needs the attached database and the Java plugin. | Waiting |
| [#6515](https://github.com/FirebirdSQL/firebird/issues/6515), [#6517](https://github.com/FirebirdSQL/firebird/issues/6517) | 2020 | EXECUTE STATEMENT ON EXTERNAL and AuthClient from databases.conf (Windows, Legacy_Auth); EDS reusing the attachment's password - AlexPeshkoff disagrees for network attachments. | Not checked yet / firebird-devel |
| [#6541](https://github.com/FirebirdSQL/firebird/issues/6541) COALESCE(?, '') parameter length | 2020 | dyemanov: duplicate of CORE-6187, which is #6432 - covered by `fix/parameter-types-in-expressions`. | Covered |
| [#6543](https://github.com/FirebirdSQL/firebird/issues/6543) No dependency check on UDR parameter names | 2020 | **Fixed** - renaming GEN_ROWS's output N is refused, "cannot delete PARAMETER ... there are 1 dependencies", same as PSQL. | Close-out to draft |
| [#6553](https://github.com/FirebirdSQL/firebird/issues/6553) Binaries linking libncurses | 2020 | On macOS only isql links a terminal library (otool); configure's `AC_CHECK_LIB` with an action doesn't add it to LIBS. Linux not checked here. | Close-out to draft - Linux unverified |
| [#6574](https://github.com/FirebirdSQL/firebird/issues/6574) DECLARE EXTERNAL FUNCTION doesn't check the module | 2020 | asfernandes and livius2: defining it without the library should stay allowed; AlexPeshkoff: no engine change for UDFs, deprecated in 4.0. | Leave |
| [#6605](https://github.com/FirebirdSQL/firebird/issues/6605) IDENTITY INCREMENT BY below -2147483648 | 2020 | Still refused by the grammar (even -2147483648, which fits). Anything lower can't be stored: RDB$GENERATOR_INCREMENT is INTEGER. mrotteveel: an edge case. | Leave |
| [#6620](https://github.com/FirebirdSQL/firebird/issues/6620) Recompiling by nulling RDB$PROCEDURE_SOURCE | 2020 | AlexPeshkoff: writing system tables directly was removed in 3.0 (release notes). | Leave - by design |
| [#6622](https://github.com/FirebirdSQL/firebird/issues/6622) REVOKE of a role named SYSDBA left from 1.5 | 2020 | A stale RDB$USER_PRIVILEGES row from an old upgrade; can't be created on 6.0 to test. hvlad suggested an embedded REVOKE. | Leave |
| [#6654](https://github.com/FirebirdSQL/firebird/issues/6654) NULL in a column just set NOT NULL | 2020 | **Still there on 6.0** (dyemanov: fixed in 4.0 with CORE-6382; pavel-zotov saw 4.0.0.2225 right). Measured on master `9ee1900666`: a trigger or procedure compiled by the attachment *before* `alter ... set not null` still inserts NULL after it, with the statement cache off too; a direct INSERT is refused, and a new attachment (embedded or SuperServer) is refused. The attachment's compiled routine keeps its old NOT NULL validations - 6.0's versioned metadata cache doesn't drop it on a null-flag change. Needs AlexPeshkoff's metadata cache, not a local patch. | Brief - firebird-devel |
| [#6685](https://github.com/FirebirdSQL/firebird/issues/6685) SIMILAR TO looping | 2020 | **Fixed** - the report's query returns at once (re2 since 4.0; QA test exists). | Close-out to draft |
| [#6617](https://github.com/FirebirdSQL/firebird/issues/6617), [#6643](https://github.com/FirebirdSQL/firebird/issues/6643), [#6690](https://github.com/FirebirdSQL/firebird/issues/6690) | 2020 | Rare field failures with no repro: a Classic server on a custom AIO build (hvlad found an `off_t` bug in the reporter's own code); lock manager error and doubled RDB$PROCEDURE_PARAMETERS under 400 users (hvlad asked how to reproduce); nbackup page SCN changed during backup, twice a year (hvlad: state went to merge mid-backup). | Leave |
| [#6645](https://github.com/FirebirdSQL/firebird/issues/6645) gbak -se and a path with spaces | 2020 | **Fixed** (dup of CORE-6392, fixed in 3.0.7): on master, backup and restore through service_mgr to `.../sp ace é/bk é.fbk` both exit 0 under a UTF-8 locale. Under the C locale non-ASCII names are refused - the #5682 locale behaviour, not this. | Close-out to draft |
| [#6647](https://github.com/FirebirdSQL/firebird/issues/6647) PLG$SRP not a system object | 2020 | AlexPeshkoff: needs embedded, SYSDBA-like access, where anything is possible anyway; lowered to minor. | Leave |
| [#6757](https://github.com/FirebirdSQL/firebird/issues/6757) Comments on procedure parameters lost by `isql -x` | 2021 | mrotteveel: parameters are rebuilt from metadata, only the body is stored, so comments there were never kept; aafemt would keep them. A design choice. | firebird-devel |
| [#6762](https://github.com/FirebirdSQL/firebird/issues/6762) WITH CHECK OPTION and a computed column | 2021 | **Still there, and worse than reported.** Measured on master `9ee1900666`: `insert into v_comp (2, 3)` is refused although `calc = 5` holds; `update v_comp set n2 = 4` (calc becomes 6) **passes**. Read in source: `createCheckTrigger` gives NEW only the view's columns; a base computed column the view doesn't expose becomes NULL on INSERT (`CTX_view_with_check_store`) and falls through to the stored OLD row on UPDATE. A fix has to expand the computed expression over NEW in DSQL. The UPDATE half isn't in the report. | Brief - firebird-devel |
| [#6824](https://github.com/FirebirdSQL/firebird/issues/6824) HELP SET missing commands | 2021 | Same as #3386 - covered by `fix/isql-help-set`, which adds LOCAL_TIMEOUT, SQLDA_DISPLAY, WARNINGS and EXEC_PATH_DISPLAY; its PR now names #6824 too. | Covered |
| [#6712](https://github.com/FirebirdSQL/firebird/issues/6712), [#6725](https://github.com/FirebirdSQL/firebird/issues/6725) | 2021 | Dialect 1 NUMERIC division described as DOUBLE vs its CAST text; the two-digit-year window in string_to_datetime (asfernandes: odd in 1990 too, needs a decision before 2100). | firebird-devel |
| [#6732](https://github.com/FirebirdSQL/firebird/issues/6732) GRANT from a SQL SECURITY DEFINER procedure | 2021 | **Fixed** (PR #313, merged 2021): user US runs the definer procedure and the grant lands, grantor SYSDBA. | Close-out to draft |
| [#6737](https://github.com/FirebirdSQL/firebird/issues/6737) CAST of a float to a short string | 2021 | The truncation error is gone: `cast(0e0 as varchar(5))` gives `0.00`. Still not the standard's shortest form (`0E0`). | Close-out or firebird-devel |
| [#6763](https://github.com/FirebirdSQL/firebird/issues/6763) 10,000 ORs crash the server | 2021 | dyemanov: duplicate of CORE-6223 / CORE395 (#6467 / #739); covered by `fix/deep-expression-crash`. Measured: 20,000 ORs run on master and the fix; 100,000 ORs segfault master (isql exit 139) and give "stack size insufficient to execute current request" on the fix. | Covered |
| [#6829](https://github.com/FirebirdSQL/firebird/issues/6829) No index for BIGINT = INT128 / DECFLOAT | 2021 | dyemanov and AlexPeshkoff are still settling which mixed-type comparisons may use an index safely. | firebird-devel |
| [#6839](https://github.com/FirebirdSQL/firebird/issues/6839) String comparison with an index and a line feed | 2021 | **Still there**: with a primary key, `c0 <= 'a'` and `c0 > 'a'` both find nothing for 'a'+LF+'b'; without one, `<=` finds it. Comparison pads with spaces (LF < space), index keys drop the padding and compare bytes. A fix changes how index keys order such strings (on-disk format). | Brief - firebird-devel |
| [#6843](https://github.com/FirebirdSQL/firebird/issues/6843) UDR used by the garbage collector | 2021 | **Still there, crashes** - SuperServer SIGSEGV with the issue's stack. | **Fixed** on `fix/udr-system-attachment` |
| [#6862](https://github.com/FirebirdSQL/firebird/issues/6862) `isql -x` and TYPE OF COLUMN on a view | 2021 | **Still there** - the header names the view before CREATE VIEW; the replay stops. Functions too. | **Fixed** on `fix/isql-type-of-view-column` |
| [#6846](https://github.com/FirebirdSQL/firebird/issues/6846), [#6867](https://github.com/FirebirdSQL/firebird/issues/6867), [#6870](https://github.com/FirebirdSQL/firebird/issues/6870) | 2021 | SUM of DECIMAL(15,2) is INT128 since 4.0 (dyemanov: DataTypeCompatibility for old drivers); NUMERIC(15,2) to (15,4) refused by design, a USING-style conversion discussed; select-list aliases in WHERE/HAVING, a feature request. | Leave / firebird-devel |
| [#6851](https://github.com/FirebirdSQL/firebird/issues/6851) CONTAINING and some UTF-8 characters | 2021 | Needs the attached database; asfernandes: same root as #5534, not the same bug. | Waiting |
| [#6863](https://github.com/FirebirdSQL/firebird/issues/6863) Compound index scans every row for `f2 = NULL` | 2021 | **Fixed** - 1,000,000 rows: `field1 = 'X' and field2 = null` takes 12 fetches on the compound index, as the single-column one does. | Close-out to draft |
| [#6868](https://github.com/FirebirdSQL/firebird/issues/6868) Orphan security classes after DROP | 2021 | **Still there** for RDB$SECURITY_CLASSES (SQL$DEFAULTn); RDB$USER_PRIVILEGES comes back to its count on 6.0. | **Fixed** on `fix/drop-relation-default-class` |
| [#6890](https://github.com/FirebirdSQL/firebird/issues/6890) LIKE ESCAPE under a CI collation | 2021 | **Still there** - `'%a' collate unicode_ci like 'Z%a' escape 'z'` is true and `'Za' ... like 'Z%a' escape 'z'` false. Read in source: LikeMatcher works on canonical text, where Z and z are one character; a fix has to find escape positions in the original pattern and carry them over, charset-aware. Raised by asfernandes himself. | Brief - firebird-devel |
| [#6861](https://github.com/FirebirdSQL/firebird/issues/6861) Dropping two admin users of one name hangs | 2021 | **Fixed** - on SuperServer `36fcb9c344` BOSS (Srp, admin) and BOSS (Legacy_UserManager, admin) drop in one transaction, isql finishes, server alive, no BOSS left. | Close-out to draft |
| [#6901](https://github.com/FirebirdSQL/firebird/issues/6901), [#6969](https://github.com/FirebirdSQL/firebird/issues/6969) FOR EXECUTE STATEMENT cursors aren't stable | 2021 | **Still there** - the issue's two loops give 3 (FOR SELECT) and 2 (FOR EXECUTE STATEMENT). #6969 is the same (dyemanov). Raised by dyemanov; the internal statement would need the outer request's snapshot at open. | Brief - firebird-devel |
| [#6946](https://github.com/FirebirdSQL/firebird/issues/6946) Wrong error after a failed ALTER TABLE ADD | 2021 | **Fixed** - after the failed `add y int not null` and rollback, the INSERT reports the TEST_PK violation, and a valid INSERT works, no reconnect. | Close-out to draft |
| [#6962](https://github.com/FirebirdSQL/firebird/issues/6962) View column size of concatenated literals | 2021 | **Fixed** - `'ab '||' ab '||' abcd'` is VARCHAR(12) in NONE and UTF8 databases. | Close-out to draft |
| [#7002](https://github.com/FirebirdSQL/firebird/issues/7002), [#7005](https://github.com/FirebirdSQL/firebird/issues/7005) | 2021 | COALESCE(INTEGER, NUMERIC(6,1)) typed INTEGER (dyemanov: a type change upsets static binders, v5 at most); a BLOB variable keeps the blob id, not its content, after DELETE (dyemanov, aafemt: as designed; `c = c || ''` copies). | firebird-devel / Leave |
| [#7145](https://github.com/FirebirdSQL/firebird/issues/7145) Index lookups fail after a NUMERIC scale decrease | 2022 | **Still there, wider than reported.** Measured on master `9ee1900666`: after `numeric(5,2)` to `(5,1)` (INT-backed) or `(15,4)` to `(15,2)` (BIGINT-backed) the indexed `= 1.2` finds nothing, unindexed finds the row; `alter index ... inactive/active` and even a *new* index after the ALTER also find nothing. Read in source: `FieldNode::execute` moves an old-format value to the current format (CORE-1432), `IndexKey::compose` calls `EVL_field` and keys the stored value (1.23). A fix needs the format move in compose, a rebuild of existing indexes on a value-changing ALTER, and GC removing the same keys - 6.0's index state machinery. Raised by dyemanov from firebird-devel. | Brief - firebird-devel |
| [#7190](https://github.com/FirebirdSQL/firebird/issues/7190) TRIM under UNICODE_CI_AI cuts characters | 2022 | asfernandes: the data is in NFD; the CI_AI path re-encodes and the length shifts. Workaround (send NFC) confirmed by the reporter. Needs the attached database to measure. | Waiting / firebird-devel |
| [#7214](https://github.com/FirebirdSQL/firebird/issues/7214) Uncommented line in fbSampleKeyHolder.conf | 2022 | **Fixed** - `examples/dbcrypt/fbSampleKeyHolder.conf` line 10 reads `# by the chain of sample key holders.` | Close-out to draft |
| [#7076](https://github.com/FirebirdSQL/firebird/issues/7076) `IBatch::CURRENT_VERSION` in the docs but not the header | 2022 | **Fixed** - IdlFbInterfaces.h:2170 defines `IBatch::CURRENT_VERSION = VERSION1`. | Close-out to draft |
| [#7117](https://github.com/FirebirdSQL/firebird/issues/7117) Duplicate 01.create.pas | 2022 | Still two byte-identical copies. `examples/readme` and Using_OO_API.md point readers at interfaces/ next to 01.create.cpp; object_pascal/makefile builds its own copy. Which goes is the maintainers' call. | Leave - ask |
| [#7146](https://github.com/FirebirdSQL/firebird/issues/7146), [#7182](https://github.com/FirebirdSQL/firebird/issues/7182) | 2022 | Index corruption after a long update sequence (needs the attached database; ilya071294 traced a page split); 10 master rows missing after sweeps with pointer page warnings (hvlad: likely unclean shutdowns, will recheck the swept-flag logic). | Waiting / Leave |
| [#7240](https://github.com/FirebirdSQL/firebird/issues/7240), [#7266](https://github.com/FirebirdSQL/firebird/issues/7266) | 2022 | MON$ATTACHMENT_NAME too short for 500-character paths (aafemt: ANSI file API, 253 max); a BEFORE DELETE trigger on the detail sees the master gone during CASCADE (aafemt: intended). | Leave |
| [#7300](https://github.com/FirebirdSQL/firebird/issues/7300) SHOW VERSION's "without database connection" | 2022 | Not reproduced: stopping the server under a connected isql makes SHOW VERSION fail earlier, with the real network error ("Error reading data from the connection"); I found no way to make `getFbVersion` itself fail on a live attachment, so a change there would be unproven. | Leave - needs a case |
| [#7315](https://github.com/FirebirdSQL/firebird/issues/7315) `isql -x`: ALTER CHARACTER SET before CREATE COLLATION | 2022 | **Still there** - the replay stops and the default collations are lost. | **Fixed** on `fix/isql-collations-before-charsets` |
| [#7342](https://github.com/FirebirdSQL/firebird/issues/7342) Foreign keys broken after a check violation in a selectable procedure | 2022 | hvlad: savepoints after SUSPEND, already fixed in 4.0 by a larger refactoring; 3.0 only. | Close-out to draft |
| [#7453](https://github.com/FirebirdSQL/firebird/issues/7453) "no reserve" after restoring a read-only database | 2022 | Unchanged: restored copy gets `force write, no reserve, read only`. Deliberate - restore.epp adds `isc_dpb_no_reserve` for a read-only restore to fill data pages. Dropping it or warning is a choice. | firebird-devel |
| [#7319](https://github.com/FirebirdSQL/firebird/issues/7319), [#7483](https://github.com/FirebirdSQL/firebird/issues/7483), [#7490](https://github.com/FirebirdSQL/firebird/issues/7490) | 2022 | Restore of wide computed columns hits the 64KB record limit (dyemanov: restored as regular fields first, may go once the limit is raised); CREATE OR ALTER DOMAIN, a feature; non-ASCII `-y` log path on Windows (aafemt: ANSI file API). | firebird-devel / Leave |
| [#7333](https://github.com/FirebirdSQL/firebird/issues/7333) Silent truncation to a UNICODE_FSS column | 2022 | **Fixed** - with `-ch unicode_fss` the 15-byte, 16-byte and 6-byte values into CHAR(5) are all refused with "string right truncation". | Close-out to draft |
| [#7458](https://github.com/FirebirdSQL/firebird/issues/7458) A derived constant passes `IS NOT NULL` on unmatched LEFT JOIN rows | 2023 | **Still there** on master and on `fix/view-outer-join-expr`. Measured matrix (`left join (select agg(a) a_list, 1 f from G group by n) r on r.a_list = l.a where r.f is not null`): wrong when G is a UNION of literals (3 rows where 2, and 3 where 0, are right); right when G reads a table, and right in the select list (f is NULL there). Simpler shapes (ON 1 = 0, no UNION) are right. | Brief - firebird-devel |
| [#7307](https://github.com/FirebirdSQL/firebird/issues/7307) RDB$ERROR after an error inside EXECUTE STATEMENT | 2022 | **Still there** - WIN1251 connection: "Cannot transliterate character between character sets"; UTF8 and the direct call work. | **Fixed** on `fix/es-error-charset` |
| [#7392](https://github.com/FirebirdSQL/firebird/issues/7392), [#7414](https://github.com/FirebirdSQL/firebird/issues/7414) | 2022 | A parse error with a status overflow in one customer's procedure (aafemt: full text to firebird-support); op_info_database table counts sent as 4 or 8 bytes with no length (mrotteveel) - a wire format decision. | Leave / firebird-devel |
| [#7523](https://github.com/FirebirdSQL/firebird/issues/7523), [#7616](https://github.com/FirebirdSQL/firebird/issues/7616), [#7625](https://github.com/FirebirdSQL/firebird/issues/7625) | 2023 | gbak's exit code after a restore with warnings; DECFLOAT exponent parsing in decNumber (mrotteveel: must keep subnormals and traps per speleotrove); ALTER SESSION RESET closing an open cursor. | firebird-devel |
| [#7529](https://github.com/FirebirdSQL/firebird/issues/7529) Emoji terminator | 2023 | Piped to isql on master an emoji terminator works (`set term 💢;` then `select 1 ...💢` runs). The report is the interactive console (AlexPeshkoff confirmed on 4.0); not tested here. | Close-out to draft - interactive unverified |
| [#7585](https://github.com/FirebirdSQL/firebird/issues/7585) Server crash on a huge OR chain | 2023 | Covered by `fix/deep-expression-crash` (#739): 100,000 ORs crash master and give the stack error on the fix (measured for #6763). | Covered |
| [#7588](https://github.com/FirebirdSQL/firebird/issues/7588) gbak -buffers 0 | 2023 | **Still there** - "expected page buffers, encountered 0". | **Fixed** on `fix/gbak-buffers-zero` |
| [#7592](https://github.com/FirebirdSQL/firebird/issues/7592) RPAD length under charset NONE | 2023 | Unchanged: VARCHAR(65533) under NONE, 32764 under UTF8. hvlad meant to re-apply a patch; asfernandes would settle it in v6. | firebird-devel |
| [#7595](https://github.com/FirebirdSQL/firebird/issues/7595) libtommath.bsc in the decNumber project | 2023 | **Still there**, six entries. | **Fixed** on `fix/decnumber-vcxproj-bsc` |
| [#7601](https://github.com/FirebirdSQL/firebird/issues/7601), [#7681](https://github.com/FirebirdSQL/firebird/issues/7681) | 2023 | DECODE described as CHAR but returning the chosen value unpadded (a type change - devel); a 5.0 plan from LEFT->INNER conversion (dyemanov: duplicate of #1476). | firebird-devel / Duplicate |
| [#7898](https://github.com/FirebirdSQL/firebird/issues/7898) CRC32 byte order | 2024 | **Still there** - byte-swapped on little-endian; platform-dependent. Fix changes stored values. | **Fixed** on `fix/crc32-byte-order` - compatibility call for maintainers |
| [#7825](https://github.com/FirebirdSQL/firebird/issues/7825) EXECUTE STATEMENT's preparser and CALL | 2023 | **Still there** with #9204 in: `call sp(:a, :b, ?, ?)` - "Column unknown A". | **Fixed** on `fix/es-preparse-call` |
| [#7699](https://github.com/FirebirdSQL/firebird/issues/7699) `isql -x` and an external procedure without outputs | 2023 | **Still there** - header `BEGIN SUSPEND; END`, the replay fails. | **Fixed** on `fix/isql-external-proc-no-outputs` |
| [#7704](https://github.com/FirebirdSQL/firebird/issues/7704), [#7705](https://github.com/FirebirdSQL/firebird/issues/7705) | 2023 | Charset of a TIME ZONE value's text, and the transliteration error for a non-ASCII zone name; mrotteveel: IANA names are ASCII. A character set choice. | firebird-devel |
| [#7733](https://github.com/FirebirdSQL/firebird/issues/7733) SET NAMES as an identifier in CREATE DATABASE | 2023 | **Still there** for the bare name; the string and delimited forms work. | **Fixed** on `fix/create-db-set-names-ident` |
| [#7754](https://github.com/FirebirdSQL/firebird/issues/7754) "No index ... with id 0" after DROP INDEX in the same transaction | 2023 | **Fixed** - the SELECT after dropping the expression index works (count 1). | Close-out to draft |
| [#7799](https://github.com/FirebirdSQL/firebird/issues/7799) FIRST ROWS into a CTE's GROUP BY | 2023 | dyemanov: the cost bug is fixed (sim1984: fast since build 1246); he keeps it open to stop FIRST ROWS going into the CTE. | Leave |
| [#7721](https://github.com/FirebirdSQL/firebird/issues/7721), [#7753](https://github.com/FirebirdSQL/firebird/issues/7753), [#7841](https://github.com/FirebirdSQL/firebird/issues/7841) | 2023 | A constant OR branch stops index use (dyemanov: by design, constant pruning would be new work); a role granted without DEFAULT (AlexPeshkoff: roles behave as designed); a restore warning about a plan's DESC index (dyemanov: harmless, related to #7499). | firebird-devel / Leave |
| [#7774](https://github.com/FirebirdSQL/firebird/issues/7774), [#7862](https://github.com/FirebirdSQL/firebird/issues/7862) | 2023 | **Fixed** - with firebird-driver on master, an `int[3,4]` and a `varchar(5)[2]` column round-trip (insert, select) embedded and through SuperServer over inet4; the driver reads the bounds with isc_array_lookup_bounds for that. | Close-out to draft |
| [#7803](https://github.com/FirebirdSQL/firebird/issues/7803) `gbak -se -y` and errors | 2023 | **Still there** - the error on the console, the log empty. | **Fixed** on `fix/gbak-service-log-errors` |
