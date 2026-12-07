# Close-out audit - batch 2227 (auditor a3, 2026-12-07)

Issues: #2227 #2288 #2276 #2472 #2709 #2984. Engine: master slot `m` (6.0.0.2550, embedded, macOS arm64) and released images through `phoenix/qa/old-red.sh` (3.0.14, 4.0.7, 5.0.4, Linux embedded, UTF8 database). Scripts and output: `/private/tmp/claude-501/s/708443145185/scratchpad/audit-a3/` (`r*.sql`, `r*.out`). None of the six has a firebird-qa test (searched `tests/` for `gh_<n>`, `core_<m>` and the issue/CORE id in headers).

**Summary**

| # | Verdict | Commit |
|---|---|---|
| 2227 | WEAK | - (open sibling #8714) |
| 2288 | HOLDS-NEEDS-TEST | 3b8491a0bf + cea9f33e96 |
| 2276 | WEAK | - |
| 2472 | HOLDS-NEEDS-TEST | 44cf5c717b |
| 2709 | WRONG | - (regression e19bbc7846 hides the path) |
| 2984 | HOLDS-NEEDS-TEST | 1a9830ebd6 |

**Side finding (new bug, master only):** `StoreIndexNode::create` (src/dsql/DdlNodes.epp ~13620) runs `IDX_check_master_types` only `if (const auto relVer = partnerRelation->getVersioned(...))`. When the master table was created in the same, uncommitted transaction, that returns nothing and the type check is skipped: master accepts `create table d (fk integer references m (pk varchar))` and the #2709 UNICODE_FSS/WIN1251 pair with `autoddl off`, and a self-referencing `recreate table test(id date primary key, pid boolean references test)` (#8714's script). 3.0.14, 4.0.7, 5.0.4 and master-across-two-transactions all refuse with "partner index segment no 1 has incompatible data type". The guard came in e19bbc7846 (Dmitry Yemanov, 2026-10-13, "Move the relation locks back to the permanent part of the relation"), on top of the metacache merge cbc687dbe7. Worth its own issue - it is a lost validation, and it is what made #2709 (and #8714 on master) look fixed.

---

## #2227 - Object INDEX is in use & RECREATE TABLE [CORE1800]

**Verdict: WEAK**

- **Our claim:** fixed on master; second failing RECREATE gives the same key-size error, drop works.
- **Fixing commit:** none found. Searched `--grep` for CORE-1800/1800/#2227 (nothing), messages with recreate / "in use" before 3.0. Candidates only, unproven: 0b7c21172a (2010-07-26, asfernandes, refactor of CREATE/DROP/RECREATE TABLE into DdlNodes), 81d2999f35 (2014-02-11, CORE-4304, recreate table with FK after an error). The reporter's exact example is green on 3.0.14, 4.0.7, 5.0.4 and master (`r2227b.sql`, with `character set none` - the old-red UTF8 database otherwise stops at "Implementation limit exceeded" and never reaches the index), so the change is before 3.0; red would need 2.5.
- **Path:** isql, as the reporter. Our triage script used a NONE-charset database and varchar(9000) to reach the key-size error on a 6.0 page size - fine.
- **The question:** not answered. The complaint is "a failed RECREATE TABLE leaves the old table's index 'in use' until reconnect". #8714 (pavel-zotov, 2025-08, open) is that same symptom with a different failure (an FK type error): red on 3.0.14 and 5.0.4 here, `object INDEX "TEST_X" is in use` on drop index / drop table / recreate. On master #8714's script runs clean only because the FK type check is skipped (side finding above), so master isn't evidence either.
- **What would settle it:** a red on 2.5 and the commit between 2.5 and 3.0 for the key-size case; and #8714 fixed or its relation to #2227 stated by a maintainer. Until then the accurate comment is "the key-size example no longer leaves the index in use (3.0.14 to master); the same symptom is still open as #8714", linking the two, with no close suggestion.
- **firebird-qa test:** isql, `create table tab(id int, a varchar(100) character set none, constraint cu unique(a)); commit;` then the failing `recreate` twice, expecting "key size too big" both times, then `drop table tab; commit;` succeeding and `rdb$relations` count 0. Expected output differs by version (quoted names in 6.0).

## #2288 - Trivial error message issue when dropping table with quotes or zero-length identifiers [CORE1858]

**Verdict: HOLDS-NEEDS-TEST**

- **Fixing commits:** 3b8491a0bf (2009-11-22, asfernandes, "Reject zero length identifiers in the scanner", parse.y) - `drop table ""` stops in the lexer; green on 3.0.14 onward. Claudio's half (names unquoted in "Table oli vier does not exist") is fixed only in 6.0 by cea9f33e96 (2025-02-20, SQL schemas - `name.toQuotedString()` in the `isc_dsql_table_not_found` posts in DdlNodes.epp). 5.0.4 still prints `Table oli vier does not exist` / `Table o"malley does not exist`; master prints `Table "PUBLIC"."oli vier"` / `"PUBLIC"."o""malley"`.
- **Path:** isql, as the reporter. Dialect 3. Fine.
- **The question:** half answered. Our comment covered the empty name only and said "now", though it has been that way since 2.5/3.0; it didn't mention the quoting part, which is the part that changed recently and only for 6.0. The close-out still stands for 6.0 - a follow-up line naming both commits would make it accurate.
- **firebird-qa test:** isql, `drop table "";` expecting "Zero length identifiers are not allowed" (`>=3.0`), and `drop table "oli vier"; drop table "o""malley";` expecting the quoted names (`>=6.0`, `expected_stdout_6x`).

## #2276 - Blob not found in AFTER UPDATE trigger after two updates under a PSQL savepoint [CORE1847]

**Verdict: WEAK**

- **Fixing commit:** none found. Searched messages for CORE-1847/1847/#2276 (nothing); vio.cpp/blb.cpp history 2008-2016 for blob / update_in_place / savepoint / undo. `VIO_update_in_place` in 2.5.9 and master have the same blob GC (only for the system transaction), so the change is elsewhere. Candidates, unproven: 6ae3e2cbaf (2015-02-19, dimitr, CORE-4383 blob/index GC for update_in_place and undo rework), 1332ff27ac (2015-03-18, hvlad, CORE-4713 "BLOB not found" at rollback), 27395a0831 (2016-03-02, aafemt, savepoints refactoring). hvlad wrote "so far there is no fix" in the 2.x era.
- **Path:** isql with the reporter's script (AFTER UPDATE trigger, two updates in one EXECUTE BLOCK) - matches. Green on 3.0.14, 4.0.7, 5.0.4 and master: his_temp1 gets BLOB_0 and BLOB_1. SuperServer/embedded only; not tried in Classic.
- **The question:** answered as far as the example goes - the trigger reads `old.hvalue` of the intermediate version after an in-place update. Without the commit we can't say why.
- **What would settle it:** red on a 2.5 build with the same script, then the commit between 2.5 and 3.0 (bisect the candidates above), or a maintainer (hvlad is the reporter) confirming which change cured it.
- **firebird-qa test:** isql, the reporter's script verbatim, expecting two rows `BLOB_0`, `BLOB_1` and no error, `>=3.0`.

## #2472 - Dependent computed by fields not exported correctly [CORE2035]

**Verdict: HOLDS-NEEDS-TEST**

- **Fixing commit:** 44cf5c717b (2016-02-02, asfernandes, CORE-5089) - added `listRelationComputed`: CREATE TABLE gets `COMPUTED BY (NULL)` and a later `/* Computed fields */` section sets the real expression with `ALTER TABLE ... ALTER ... COMPUTED BY`. First in 3.0.0.
- **Path:** `isql -x`, the reporter's tool. Our tables ORDERS / ORDER_ITEMS extract in the reporter's order (ORDERS first), so the forward reference is exercised, and the script replays into a fresh database.
- **The question:** answered - the extracted script no longer references a table that doesn't exist yet. Not shown: red on a pre-3.0 build (old-red.sh runs scripts, not `isql -x` round trips).
- **firebird-qa test:** python_act or isql_act with `act.extract_meta()`: create the two tables and the dependent computed column, extract, recreate into a second database from the script, select the column. Expected: no errors and the computed value.

## #2709 - BUGCHECK on second attempt of COMMIT of DDL statements [CORE2283]

**Verdict: WRONG**

- **Our claim:** can't reproduce on master; the tables now commit without "partner index segment no 1 has incompatible data type", no bugcheck - "can be closed".
- **Fixing commit:** none for the bugcheck. hvlad's patch (dfw.epp `dfw_id` check) was never applied as written; dfw.epp/idx.cpp history from 2009-01 shows nothing named for it. On 3.0.14, 4.0.7 and 5.0.4 the reporter's script gives the type error on the first COMMIT, the same clean error on the second COMMIT, ROLLBACK works, no bugcheck (`r2709.out`) - so the bugcheck went away before 3.0, commit unknown.
- **Path:** isql with `autoddl off`, as the reporter - but on master the first COMMIT no longer fails, because the FK type check is skipped for a master table created in the same transaction (side finding, e19bbc7846). The UNICODE_FSS key and WIN1251 foreign key are accepted; so is an INTEGER FK on a VARCHAR key. Across two transactions master refuses both.
- **The question:** not answered. The bug is "a second COMMIT after a failed DDL COMMIT bugchecks"; our run never had a failed first COMMIT, and we reported a lost validation as the fix.
- **Draft correction:**

  > Sorry, I got this one wrong. On master the first COMMIT doesn't fail because the foreign key type check is skipped when both tables are created in the same transaction (an INTEGER column can reference a VARCHAR key that way too), so my script never reached the second-commit path this issue is about. On 3.0.14, 4.0.7 and 5.0.4 the second COMMIT fails cleanly with the same error and no bugcheck, but I haven't found the commit that changed that, so I withdraw the suggestion to close it.
  >
  > Prepared with help from Claude (AI); I reviewed it.

- **firebird-qa test (once master's type check is back):** isql, `set autoddl off;` the reporter's two tables, `commit; commit; rollback;` expecting "partner index segment no 1 has incompatible data type" twice, then a select proving the connection is alive and no TEST_CS tables exist. A guard line checking the check fires (`create table d(fk int references m(pk))` across two transactions) keeps it from passing for the wrong reason.

## #2984 - Silly FK attempt asserts in the DEV_BUILD and gives wrong error in RELEASE [CORE2574]

**Verdict: HOLDS-NEEDS-TEST**

- **Fixing commit:** 1a9830ebd6 (2015-04-20, alexpeshkoff, "Do not let SYSDBA modify structure of system tables", scl.epp). From 3.0 the ALTER is refused up front: 3.0.14, 4.0.7, 5.0.4 give `no permission for ALTER access to TABLE MON$STATEMENTS`; master gives `Cannot CREATE/ALTER/DROP TABLE in SYSTEM schema` (protectSystemSchema, from cea9f33e96). Our comment credited the SYSTEM schema - that's only the 6.0 wording; the behaviour changed in 3.0.
- **Path:** isql as SYSDBA, the reporter's two statements. Release build only - the DEV_BUILD assert can't be reached because the refusal comes before the FK code, so a debug build isn't needed to judge it.
- **The question:** answered - the engine handles the silly FK gracefully with an accurate error. The underlying "MON$ treated as persistent" path in the FK check is now unreachable from SQL.
- **firebird-qa test:** isql, `create table t(a int primary key); commit; alter table mon$statements add constraint z foreign key(mon$statement_id) references t(a);` expecting SQLSTATE 28000 with the 5.x and 6.x messages (`expected_stdout_5x` / `_6x`), `>=3.0`.
