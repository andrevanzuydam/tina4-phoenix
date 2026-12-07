# Close-out audit, batch a1: 735 774 724 813 582 1275

Audited 2026-12-07 against whats-needed "Before saying this can be closed" and references/firebird.md.
Engines: master slot m (`6.0.0.2550`, copied to scratch so its security db wasn't touched), and the released **5.0.4.1812** from `~/.local/firebird/server` (copied to scratch) as the "before" reference. All runs were embedded (isql, gsec, firebird-driver via `DYLD_LIBRARY_PATH`). Scratch and scripts: `/private/tmp/claude-501/s/708443145185/scratchpad/audit-a1/scripts/`. No servers started.

| Issue | Verdict | Commit |
|---|---|---|
| #735 (CORE-392) | WEAK | e92f494e72 (+ e0eda0c873) |
| #774 (CORE-429) | HOLDS-NEEDS-TEST | 07c631f366 |
| #724 (CORE-381) | WEAK | e0db5f3ecd (likely, not proven) |
| #813 (CORE-467) | HOLDS-NEEDS-TEST | cbc687dbe7 (metacache merge; not bisected) |
| #582 (CORE-251) | HOLDS-NEEDS-TEST | 11d5d59243 |
| #1275 (CORE-882) | HOLDS-NEEDS-TEST | f9b7195280 |

None of the six has a firebird-qa test under its own number (searched `tests/bugs` for gh_<n>, core_<m> and the issue URL/Jira id in headers). Related tests that exist: core_3461 and core_3733 (system generators after restore), core_1083 (revoke by non-grantor, privileges not roles).

Two of these (#813, #582) are fixed in 6.0 only: both still fail on 5.0.4. Our comments said "can't reproduce on 6.0", which is accurate, but a maintainer closing them should know 5.x still has the bug.

---

## #735 - Services API must attach to security db with unicode - WEAK

**Fixing commit:** `e92f494e72` (alexpeshkoff, 2012-03-16, 3.0): "Finished with conversions of all strings in both kinds of SPBs (attach/start) to UTF8". `IntlSpbStart` converts `isc_spb_sec_firstname/middlename/lastname` (and the user name and password) from the client's system charset to UTF-8 on the client side and flags the SPB as UTF-8. The server side is `e0eda0c873` (2012-03-15) "Fixed use of UTF8 strings in services". The SRP plugin still attaches to the security db with no `lc_ctype` (SrpManagement.cpp:254); the reporter's proposal wasn't done literally, the conversion moved to the client.
**Path:** our test ran gsec and the driver from a **UTF-8 terminal**, so the bytes were already UTF-8 and the conversion never did anything. The report is about a client in a non-UTF-8 charset (2005: IBOConsole/gsec on Windows).
**Audit re-run (master, gsec, embedded):**
- Latin-1 bytes in an `en_US.ISO8859-1` locale: stored as correct UTF-8 (`Müller Ångström`, 18 bytes). This is the reporter's case on POSIX, and it works.
- UTF-8 bytes in a UTF-8 locale: same, works.
- Latin-1 bytes in a UTF-8 locale, or any non-ASCII in the C locale: clear error `Bad international character in tag isc_spb_sec_firstname`. That's correct behaviour for a client lying about its charset.
- `gsec -display` in a Latin-1 locale prints the full name as UTF-8 bytes, not converted back (minor; robocop's 2005 note said the full name showed empty).
**Question:** the reporter's question (non-ASCII names through the Services API from a non-UTF-8 client) is answered on POSIX by the audit run, not by our posted test. Windows uses a different branch (`ISC_systemToUtf8`, `CP_ACP` in isc_file.cpp) and can't be checked on a Mac.
**What would settle it:** a follow-up on the issue naming `e92f494e72` and the Latin-1 locale result, saying Windows wasn't tested. With that it becomes HOLDS-NEEDS-TEST.
**firebird-qa test:** python_act with gsec (or `srv.user.add`) under a non-UTF-8 client charset, adding a user with first/middle/last names outside ASCII, then `select sec$first_name ... from sec$users` over a UTF8 connection and compare.

## #774 - ALTER TABLE DROP col, ADD col after restore - HOLDS-NEEDS-TEST

**Fixing commit:** `07c631f366` (alexpeshkoff, 2011-06-01, 2.5.1/3.0): "Fixed CORE-3461: DDL operations fail after backup/restore". It added `fix_system_generators()` to restore: after restore, `RDB$FIELD_NAME` and the other system generators are set from the highest existing `RDB$n` name, so a new implicit domain can't reuse the dropped one's name. Backup still skips system generators (`write_generators ... WITH X.RDB$SYSTEM_FLAG NE 1`), so the fix is the restore-side recount. Follow-up `fb91147616` (CORE-3733) fixed a gap in it.
**Red/green:** green on master (our run). No pre-2.5.1 build is available to show red.
**Path:** isql + gbak `-b`/`-c`, then the reporter's statement on the restored database: the reporter's path.
**Question:** answered. The report's cause was the generator starting at 0 after restore, and the test shows it at 4 and the new domain named `RDB$5`.
**firebird-qa test:** isql_act + gbak: create `t(col1 int)`, back up and restore, run `alter table t drop col1, add col2 integer`, commit, and expect no error and `RDB$FIELD_SOURCE` of COL2 different from COL1's old one. core_3461 covers other DDL after restore but not this statement.

## #724 - Slow second UPDATE after ALTER TABLE ADD - WEAK

**Fixing commit:** none found that targets it. dimitr (2004) called it "a design pitfall". The issue links CORE-1575 (memory blow-up on repeated updates in one transaction), fixed by `e0db5f3ecd` (dimitr, 2008-10-14, 2.5): the undo log split, which bounds update-in-place memory. That's the likely change, but I couldn't show red on an old build. Searched: `--grep` for CORE-381/CORE1575/SF id, the CORE-1575 commit.
**Path differs:** our script (Python, `con.commit()` after every UPDATE) ran each update in its own transaction. The report doesn't say they committed, and dimitr's "design pitfall" and the CORE-1575 link point to repeated updates in **one** transaction.
**Audit re-run (isql, 500,000 rows, reporter's table and UPDATE):**
- commit after each update, master: 1.47 s, 1.77 s, 1.74 s (flat, as we said).
- same transaction, master: 1.42, 3.26, 5.14, 5.15, 5.21 s. 5.0.4: 1.11, 3.18, 4.87 s.
So in one transaction the second update is still about 2.3x slower and the third about 3.6x, then it levels off. Memory stays about 100 MB. The 1.5 report was 50 s then 8-18 minutes (10-20x).
**Question:** partly answered. The pathological growth is gone, but the shape of the complaint (a re-run update is much slower) still shows in a single transaction, and our comment didn't test that path.
**What would settle it:** a red/green run of the same-transaction script on 2.1 vs 2.5 to tie it to `e0db5f3ecd`, or a maintainer saying the remaining 3-4x in one transaction is expected (update-in-place keeps the undo record). A follow-up on the issue should add the same-transaction numbers; we shouldn't claim more than "commit-per-update is flat".
**Optional follow-up note (not a correction):**
> One thing I didn't test before: running the update three times in the same transaction. On master that still slows down, 1.4 s, 3.3 s, 5.1 s, then it levels off at about 5.2 s, so the 2004 slowdown is much smaller now but not gone. I think the bounded part comes from the undo-log split for CORE-1575 (e0db5f3ecd), but I haven't shown that on an older build.
>
> Prepared with help from Claude (AI); I reviewed it.

**firebird-qa test:** not a good fit (timing). If wanted, a ratio check: same-transaction second update time / first update time below some bound, on a smaller table.

## #813 - Widening a domain, then insert/select in the same session - HOLDS-NEEDS-TEST

**Fixing commit:** `cbc687dbe7` (AlexPeshkoff, 2026-02-21) "Merge branch 'metacache'" - identified by code reading, not bisected. robocop's 2004 diagnosis: the DSQL metadata cache (METD) kept the old field lengths after ALTER DOMAIN. Up to 5.x METD cached relations per attachment (`dbb_relations`), and ALTER DOMAIN didn't invalidate them. On the metacache branch that cache was removed; `7bd84343cc` (2026-02-13) made it per transaction (`tra_cache_rels`), cleared when the shared metadata cache version moves. The merge brought this into master. No 5.x backport.
**Red/green:** red on **5.0.4** and green on master, both with our `813.sql` (commits between) and with the reporter's script verbatim (no commits, `-ch NONE` and `-ch UTF8`). On 5.0.4 the failure now comes at the `insert ... 'abc'` with "string right truncation, expected length 2, actual 3" instead of at the select. Same cause.
**Path:** isql in one session, the reporter's path (robocop: commits don't matter, a second isql session works).
**Question:** answered for 6.0. Still broken in 5.0.4.
**Follow-up worth adding to the comment:** it's fixed in 6.0 by the metadata-cache rework, and 5.0.4 still fails, so it's for the maintainers whether to close it or keep it open for 5.x.
**firebird-qa test:** isql_act with the reporter's script verbatim (single connection), expecting three rows and no error; `@pytest.mark.version('>=6.0')`.

## #582 - Parameter longer than VARCHAR(n) in =, LIKE, CONTAINING - HOLDS-NEEDS-TEST

**Fixing commit:** `11d5d59243` (Dimitry Sibiryakov, 2025-05-07, 6.0): "Fix for #8082 by making engine to use user buffers directly (#8145)". It removed `mapInOut()`, which used to `MOVD_move` each client parameter into the server's own parameter descriptor (VARCHAR(10) here), raising "string right truncation, expected length 10, actual 13". `DsqlDmlRequest::metadataToFormat()` now builds the message format from the client's metadata, so a wider parameter is compared as sent.
**Was the driver hiding it (the #1361 trap)?** firebird-driver does retype string parameters (`_pack_input` sets `SQLDataType.TEXT` with the value's length). It did **not** hide this one: the same driver run against 5.0.4 fails all three cases with SQL -303 string truncation, the reporter's Zeos error.
**Audit re-run with the described metadata** (`p582.py`, driver low-level: prepare, take the input metadata the server describes, send it as described or with only the length widened, the way an XSQLDA client changes `sqllen`):

| | described type | as described, 13 chars | length widened to 13 |
|---|---|---|---|
| 5.0.4, NONE / WIN1252 | VARCHAR(10) | client can't fit it | -303 string truncation |
| 5.0.4, UTF8 | VARCHAR(40 bytes) | string truncation, expected 10 actual 13 | (same) |
| master, NONE / WIN1252 | VARCHAR(10) | client can't fit it | 0 rows |
| master, UTF8 | VARCHAR(40 bytes) | 0 rows | 0 rows |

A client that keeps the described single-byte VARCHAR(10) still can't send 13 bytes. That's the API, and CAST(? AS VARCHAR(n)) stays the workaround there.
**Question:** answered. The reporter wanted a longer parameter to simply not match, and on master it doesn't, through LIKE and CONTAINING too. 6.0 only; 5.0.4 still errors. Related CORE3559/CORE4663 likely share the fix.
**firebird-qa test:** python_act: `varchar(10)` column, `select count(*) ... where name = ?` / `like ?` / `containing ?` with a 13-character value sent as a 13-character VARCHAR parameter, expect 0 and no error; `>=6.0`.

## #1275 - REVOKE role without admin option raised nothing - HOLDS-NEEDS-TEST

**Fixing commit:** `f9b7195280` (alexpeshkoff, 2007-04-28, 2.1): "Fixed CORE-1083 - engine silently ignored attempt to revoke privilege". It added `bad_grantor` and msg 246 "@1 is not grantor of @2 on @3 to @4" to `revoke_permission`, which also handles role revokes (privilege 'M'). Today the check is in DdlNodes.epp (the role-to-user branch allows the grantor, the role owner, a user with ADMIN option, or GRANT_REVOKE_ON_ANY_OBJECT; anything else raises 246). Not in 2.0 (msg 246 absent on B2_0_Release), present on B2_1_Release.
**Red/green:** green on master and on 5.0.4 (audit isql run). No 2.0 build to show red.
**Path:** our test used firebird-driver `execute_immediate` as the second user. No parameters are involved, so the driver can't hide anything. The audit repeated it in isql (embedded) with the same result.
**Question:** answered. The revoke now raises an error and the role stays granted. The error says "not grantor", not "no admin option", which is a wording difference. A user who was the original grantor can still revoke without ADMIN option; that's by design, and not what was reported.
**firebird-qa test:** isql_act with the reporter's script: role_1 with admin to u1, role_2 to u1 and u2 by SYSDBA, connect as u1, `revoke role_2 from u2` expects "REVOKE failed ... is not grantor", and `rdb$user_privileges` still shows role_2 for u2. core_1083 covers table privileges only, and core_1815 notes that role revoke by non-SYSDBA isn't covered.
