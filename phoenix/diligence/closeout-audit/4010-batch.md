# Close-out audit: 4010, 4177, 4249, 4263, 4538, 4719 (a5, 2026-12-07)

Six "fixed, I think this can be closed" comments posted 2026-12-05. Two don't stand (#4010, #4263), two are plausible but have no commit (#4177, #4249), two hold (#4538, #4719).

Engines used: master `phoenix-slots/m` (6.0.0.2550, embedded isql, macOS arm64) and the official Docker images already on this machine through `phoenix/qa/old-red.sh` (3.0.14, 4.0.7, 5.0.4, embedded isql, Linux). No images were pulled, so nothing older than 3.0.14 was run. Scripts and scratch databases: /private/tmp/claude-501/s/708443145185/scratchpad/audit-a5/ (databases removed).

firebird-qa: no test for any of the six under gh_<n>, core_<m>, `CORE-<m>` or `issues/<n>` in a header (checked /Users/mac/projects/firebird-qa/tests). #4538 is covered anyway, by gh_7924_1_test.py.

## #4010 [CORE3660] Can insert duplicate keys in a unique index

**Verdict: WRONG**

- **Fixing commit:** none, and none is possible: the behaviour our script shows never changed. The duplicate check in `src/jrd/idx.cpp` ignores a key only when *all* segments are NULL (`all_nulls`), so a second (1, 2, NULL) is a duplicate. R2_5_6's `check_duplicates` has the same `all_nulls` rule (idx.cpp:1218), and 3.0.14, 4.0.7, 5.0.4 and master all refuse the second row with the same error and find 1 row through the index. Searched: `--grep CORE-3660/CORE3660/#4010` (nothing), blame on the `all_nulls` loop (4a322b3b81, 2019, a CORE-6138 refactor; same rule before it).
- **Reporter's path:** different. The reporter couldn't reproduce it either ("I still can not simulate the problem"); he found duplicates already in FB 2.1 production databases, one key's NULL "not exactly null", index and natural scans disagreeing. hvlad answered "looks like corrupted index" and asked for `gfix -v -full`. Our script builds a fresh table and inserts, which is the path that always refused it.
- **Question answered:** no. The question is how duplicates got into existing databases and why the index and a natural scan disagree. A fresh insert being refused says nothing about that.
- **Draft correction:**

  > I said this was fixed, and I can't back that up. No commit changed it: 2.5's duplicate check already refused a second (1, 2, NULL), and 3.0, 4.0 and 5.0 do the same, so my script only shows what the engine always did. The report is about duplicates already in existing databases (hvlad suspected a damaged index), which a fresh script can't reach, so please disregard my suggestion to close it.
  >
  > Prepared with help from Claude (AI); I reviewed it.

- **firebird-qa test:** none worth writing. The only testable part (a second (1, 2, NULL) is refused; index and natural scans agree) is ordinary unique-constraint behaviour that other tests already pin down. The real report needs the damaged database.

## #4177 [CORE3835] Bugcheck when recreating a GTT with a self-referencing FK

**Verdict: WEAK**

- **Fixing commit:** not found. Searched `--grep CORE-3835/CORE3835/#4177` on master, B2_5_Release, B3_0_Release, v4.0-release, v5.0-release (nothing); GTT / self-ref / recreate commits 2012-04 to 2014-12; dfw.epp, idx.cpp, met.epp, btr.cpp, pag.cpp history for the same window. Candidates, none proven to be this path:
  - `cf4e7ecc0d` (hvlad, 2013-09-10) CORE-4212 "Dropping FK on GTT crashes server": `VIO_erase` looks the index up in the GTT's base pages, not the per-attachment ones. Also in B2_5_Release (`f6ba5b82a8`).
  - `3f794b6c9c` (hvlad, 2019-04-22) CORE-3925 (#4260) "Creating self-referential FK crashes database (bug-check)": releases pages before BUGCHECK 173/175 and skips half-created indexes in `scan_partners`. Backported to 3.0 as `9847e01823`. Its own repro is a permanent table with bad data, not a GTT recreate.
  - `81d2999f35` (asfernandes, 2014-02-11) CORE-4304 "Engine crashes when attempt to REcreate table with FK".
- **Red/green:** green on 3.0.14, 4.0.7, 5.0.4 and master (both constraints there). No red: the report was 2.5.2, and no older image is on this machine.
- **Reporter's path:** close. isql with his statements verbatim and autocommit DDL. His was Linux 2.5.2 local (Classic or embedded), plus TCP on Linux and Windows; ours is embedded on macOS and Linux. For a bugcheck in DDL the server mode could matter (the TCP run lost the connection with no core).
- **Question answered:** yes for his example; it's a crash report and the example is the whole question.
- **What would settle it:** the bugcheck number from his backtrace (`core_isql.zip`, a download, not opened), then a red/green bracket with `old-red.sh` on 3.0.x tags (e.g. 3.0.0 vs 3.0.4 vs 3.0.5 for the CORE-3925 backport; needs those images pulled). Also run it under `ServerMode = Classic`.
- **firebird-qa test:** isql: `recreate global temporary table ttt$t1(id int); commit; recreate global temporary table ttt$t1(id int primary key, ref_id int, constraint ttt$fk foreign key (ref_id) references ttt$t1(id)); commit;` then list the PK and FK from `rdb$relation_constraints`; expect both rows and no error. Version `>=3.0`.

## #4249 [CORE3914] Index with 17 segments breaks later index creation

**Verdict: WEAK**

- **Fixing commit:** not found. `--grep CORE-3914/#4249` on all release branches finds nothing. In 2.5 the "too many keys" check lived in the DFW stage of `create_index` (dfw.epp, `EXE_unwind` then `ERR_post`), and the follow-up "cannot create index RDB$2" is the `!relation` branch of the same function, so the bad state was left behind there. `-G'idx_key_err'` on dfw.epp/DdlNodes.epp only shows the 6.0 metadata-cache moves (b933e6b7a0 2024 and later), but 3.0.14 is already green, so the fix is somewhere between 2.5.2 and 3.0.14 and these aren't it.
- **Red/green:** green on 3.0.14, 4.0.7, 5.0.4 and master: the 17-segment key is refused, then `create table t2 (x int unique)` works as the next DDL. Also checked Damyan Ivanov's variant from the comments (PK table, uncommitted rows, then an FK table): master gives "object TABLE P is in use" for the FK table, and the next `create table c2 (x int unique)` works.
- **Reporter's path:** matches. isql, fresh database, his DDL verbatim.
- **Question answered:** yes. The complaint is about the next index creation, and that's what we check.
- **What would settle it:** a red on 2.5 and a bracket over 3.0.x tags with `old-red.sh` to find the release, then the commit in that range (likely in `DFW`'s `create_index` cleanup or the 3.0 DDL-node rewrite of index creation).
- **firebird-qa test:** isql: the 17-segment `recreate table t (... unique(f1..f17))`, expect SQLSTATE 54011 "too many keys defined for index"; then `create table t2 (x int unique); commit;` and select `T2` from `rdb$relations`; expect it there and no "cannot create index". Expected output needs `_6x` names (`"PUBLIC"."RDB$1"`).

## #4263 [CORE3928] `ci_ai_field collate unicode = 'c'` is case-insensitive

**Verdict: WRONG**

- **Fixing commit:** none, because it isn't fixed. `--grep CORE-3928/#4263` finds nothing.
- **Reporter's path:** missed. When he reopened it, the reporter said it only fails when the database is created with `default character set utf8 collation unicode_ci_ai`. Our script used `default character set utf8` without the collation, and the embedded isql default connection charset. asfernandes's original "cannot reproduce" used `isql -ch utf8`.
- **Re-run with his conditions** (database default `UTF8 COLLATION UNICODE_CI_AI`, `isql -ch UTF8`, rows 'c' and 'C'):

  | engine | `collate unicode = 'c'` | `collate unicode like 'c'` |
  |---|---|---|
  | 3.0.14 | 2 (wrong) | 1 |
  | 5.0.4 | 2 (wrong) | 1 |
  | master 6.0.0.2550 | 2 (wrong) | 1 |

  With a plain UTF8 default, or with the connection charset NONE, all three give 1 and 1. So the default collation *and* a UTF8 connection are both needed. That's why our test passed.
- **Question answered:** no. We answered the example asfernandes already couldn't reproduce in 2012, not the condition that made him reopen it.
- **Theory (not checked in code):** in a UTF8 connection the literal 'c' takes the database's default collation (UNICODE_CI_AI), and the `=` comparison uses the literal's collation instead of the explicit `COLLATE UNICODE` on the other side; LIKE doesn't.
- **Draft correction:**

  > I was wrong to call this fixed. My test missed the condition given when this was reopened: with the database created as `default character set utf8 collation unicode_ci_ai` and isql connected with `-ch utf8`, `ci_ai_field collate unicode = 'c'` still finds both 'c' and 'C' while `like 'c'` finds one. That's on master (6.0.0.2550) and on 3.0.14 and 5.0.4, so this is still open.
  >
  > Prepared with help from Claude (AI); I reviewed it.

- **firebird-qa test (red today):** `db_factory(charset='utf8')` with `init` / `create database ... default character set utf8 collation unicode_ci_ai`, `isql_act` connected as UTF8; table with a `unicode_ci_ai` column, rows 'c' and 'C'; expect `count(*) where f collate unicode = 'c'` = 1 and the LIKE count = 1. Fails on 3.0 to 6.0 now, so it belongs with a fix, not as a close-out.

## #4538 [CORE4213] ALTER COLUMN TYPE ignores a new character set

**Verdict: HOLDS**

- **Fixing commit:** `11dec10f9f` (Dimitry Sibiryakov, 2024-01-22) "Fix both parts of #7924 (#7940)". In `DDL_resolve_intl_type` (src/dsql/ddl.cpp) the old column's charset and collation are only reused when the ALTER doesn't name a new charset or collation (`if (modifying && field->charSet.isEmpty() && field->collate.isEmpty())`), and the database default is no longer forced onto a modified field. Found by diffing `modifyField`/`updateRdbFields` (identical in 5.0.4 and master) and then `ddl.cpp` between v5.0.4 and master. Master only: no release tag contains it.
- **Red/green:** red on 3.0.14, 4.0.7 and 5.0.4 (ISO8859_1 stays ISO8859_1; the CORE5825/#6086 duplicate `char(16)` -> `character set octets` stays UTF8), green on master (ISO8859_2, OCTETS). Same script on each.
- **Reporter's path:** matches. isql, his DDL verbatim, catalog check through `rdb$fields`. Also ran the #6086 duplicate's script.
- **Question answered:** yes. He asked for the new charset or a syntax error; the charset now changes.
- **Duplicate:** #7924 (closed), same bug reported in 2024; #6086 [CORE5825] was already closed as a duplicate of this one.
- **firebird-qa:** gh_7924_1_test.py already alters `f01 varchar(10) character set win1252` to `win1250` (and two more) and checks `show table`, `>=6.0`; gh_7924_2 does it with a rename. No new test needed.
- **Comment follow-up:** our comment should name the fix: "fixed by 11dec10f9f (#7924 / PR #7940) in 6.0; 5.0.4 still keeps the old charset; covered by firebird-qa gh_7924_1". It's 6.0 only, so "fixed" holds for master, not for the 5.0 line.

## #4719 [CORE4397] "supress" / "priviledge" spelling

**Verdict: HOLDS**

- **Fixing commit:** `b24b380cfd` (mapopa, 2015-06-07) "a couple of spelling corrections from debian 3.0 supress → suppress priviledge → privilege". It changes the gpre `NOQLI` switch help (gpreswi.h) and the `exception_sigsegv` message (msgs.h, messages2.sql, translations), which are what the reporter's Debian patch touched. Found with `git log -S'supress QLI' -- src/gpre/gpreswi.h`. Tags R2_5_5 and R3_0_0 contain it.
- **Reporter's path:** a source check is the right path for spelling. One gap in our wording: "neither word is left anywhere" is true for `src` only; the unused binary `builds/misc/msg.gbak` (last touched 2014, not referenced by the build) still has both words. The message text users see comes from `src/include/firebird/impl/msg/*.h`, which is clean.
- **Question answered:** yes.
- **firebird-qa test:** not needed; a spelling fix doesn't need a regression test.
- **Comment follow-up (optional):** name `b24b380cfd` (fixed in 2.5.5 and 3.0.0).
