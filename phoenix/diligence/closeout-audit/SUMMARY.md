# Close-out audit - summary for decisions, 2026-12-07

We posted 34 "this can be closed" comments on 2026-12-05. Two maintainers showed two were wrong (#3352, #1361; both corrected in public). This audit checked the other 32 plus #3879 (closed by asfernandes after our comment) against the `whats-needed` standard: the fixing commit, red before and green after, the reporter's path, the reporter's question. Released versions through the official Docker images (`old-red.sh`).

| Verdict | Count | What it means | Proposed action |
|---|---|---|---|
| Wrong | 7 (+2 already corrected) | still broken on master | post the drafted correction; the issue goes back on our fix list |
| Weak | 9 | doesn't reproduce, but no fixing commit or wrong path | follow-up saying exactly what was and wasn't checked; no close suggestion |
| Holds, needs a test | 10 | fixed (commit found), no firebird-qa test | write the test (our core_/gh_ branch), then a follow-up in the standard shape |
| Holds | 7 | fixed, commit found, covered | follow-up in the standard shape (commit, release, duplicate, existing test) |

**Found along the way:** a 6.0 regression - with both tables in one transaction, master accepts an INTEGER foreign key on a VARCHAR key (3.0, 4.0, 5.0 refuse it). Read in source: `e19bbc7846` wrapped the type check in `if (relVer)`. Being proven by building that commit and its parent. It's why #2709 looked fixed and #8714's script passes on master.

| Issue | Verdict | Fixing commit | Finding |
|---|---|---|---|
| [#1213](https://github.com/FirebirdSQL/firebird/issues/1213) | WRONG | - | we tested dialect 3; issue says dialect 1, where bin_and(2, 2 + 4) still errors on master (also BIN_OR, BIN_SHL with +/-) |
| [#1916](https://github.com/FirebirdSQL/firebird/issues/1916) | WRONG | - | reporter's order (data first, then CREATE INDEX) still fails on master: one U+FDFA in VARCHAR(6) UTF8 UNICODE -> key size exceeds implementation restriction; we indexed first |
| [#2709](https://github.com/FirebirdSQL/firebird/issues/2709) | WRONG | - | master skips the FK type check when the master table is in the same uncommitted transaction (regression e19bbc7846), so the path never ran |
| [#3440](https://github.com/FirebirdSQL/firebird/issues/3440) | WRONG | - | our script stopped before the failing second ALTER VIEW pair; full script still fails on master (cannot delete DOMAIN RDB$3) |
| [#3540](https://github.com/FirebirdSQL/firebird/issues/3540) | WRONG | c63a3ede6d | only the record limit moved 64 KB -> 1 MB (#7332); a computed-only table over 1 MB still won't restore: gbak counts computed fields |
| [#4010](https://github.com/FirebirdSQL/firebird/issues/4010) | WRONG | - | the same insert was already refused in 2.5 and since; the report was about existing (possibly damaged) data, not a fresh insert |
| [#4263](https://github.com/FirebirdSQL/firebird/issues/4263) | WRONG | - | still broken on 3.0.14, 5.0.4 and master with default collation UNICODE_CI_AI and a UTF8 connection |
| [#724](https://github.com/FirebirdSQL/firebird/issues/724) | WEAK | e0db5f3ecd? | our test committed after each update; in one transaction it still slows 1.4s->3.3s->5.1s |
| [#735](https://github.com/FirebirdSQL/firebird/issues/735) | WEAK | e92f494e72 | client-side SPB-to-UTF-8 fix found, but our test only used UTF-8 bytes; Latin-1 from ISO8859-1 locale stores correctly on master (audit); Windows CP_ACP branch untestable here |
| [#2084](https://github.com/FirebirdSQL/firebird/issues/2084) | WEAK | - | no commit found; likely 1d7038499a (CORE-6385); 3.0.6 vs 3.0.7 isql would settle it (old-red.sh) |
| [#2227](https://github.com/FirebirdSQL/firebird/issues/2227) | WEAK | - | key-size example fine since 3.0; the same in-use-until-reconnect symptom is open as #8714 (pavel-zotov) - link it, don't suggest closing |
| [#2276](https://github.com/FirebirdSQL/firebird/issues/2276) | WEAK | - | green on 3.0.14 to master, no commit found, needs a 2.5 red |
| [#3647](https://github.com/FirebirdSQL/firebird/issues/3647) | WEAK | - | triage used one session; two-process rerun's control didn't hold (drop succeeds even mid-statement), so green proves nothing; 6.0 replaced the area (shared metadata cache cbc687dbe7) |
| [#3908](https://github.com/FirebirdSQL/firebird/issues/3908) | WEAK | - | no code change; report's insert has an unbalanced quote, "ugly message" never given; wording should be can't-reproduce not fixed |
| [#4177](https://github.com/FirebirdSQL/firebird/issues/4177) | WEAK | - | green on 3.0.14 to master; no commit found; needs the backtrace and older-tag runs |
| [#4249](https://github.com/FirebirdSQL/firebird/issues/4249) | WEAK | - | green from 3.0.14 on; fix between 2.5.2 and 3.0.14, commit not found |
| [#582](https://github.com/FirebirdSQL/firebird/issues/582) | HOLDS-NEEDS-TEST | 11d5d59243 | mapInOut removal (#8082); 6.0 only, fails on 5.0.4 through the same driver - comment should say so |
| [#774](https://github.com/FirebirdSQL/firebird/issues/774) | HOLDS-NEEDS-TEST | 07c631f366 | restore resets RDB$FIELD_NAME generator (CORE-3461); isql+gbak test matches reporter |
| [#813](https://github.com/FirebirdSQL/firebird/issues/813) | HOLDS-NEEDS-TEST | cbc687dbe7 | metadata-cache merge fixes it in 6.0 only; still fails on 5.0.4 - comment should say so |
| [#1275](https://github.com/FirebirdSQL/firebird/issues/1275) | HOLDS-NEEDS-TEST | f9b7195280 | CORE-1083 added the not-grantor error on revoke; green on 5.0.4 and master |
| [#2251](https://github.com/FirebirdSQL/firebird/issues/2251) | HOLDS-NEEDS-TEST | 828c4017be | searched-CASE refactor passes the SET target type to both parameters; no firebird-qa test; our comment said SuperServer but test.py ran embedded |
| [#2288](https://github.com/FirebirdSQL/firebird/issues/2288) | HOLDS-NEEDS-TEST | 3b8491a0bf+cea9f33e96 | empty name blocked since 2.5/3.0; name quoting fixed in 6.0 only; our comment credited master |
| [#2472](https://github.com/FirebirdSQL/firebird/issues/2472) | HOLDS-NEEDS-TEST | 44cf5c717b | isql -x writes COMPUTED BY (NULL) first and the ALTER later (3.0) |
| [#2984](https://github.com/FirebirdSQL/firebird/issues/2984) | HOLDS-NEEDS-TEST | 1a9830ebd6 | system table ALTER refused since 3.0, not because of the SYSTEM schema; our comment credited master |
| [#3240](https://github.com/FirebirdSQL/firebird/issues/3240) | HOLDS-NEEDS-TEST | bf77761d84 | simple CASE evaluates its operand once; searched CASE still hits the limit by design; no firebird-qa test |
| [#3879](https://github.com/FirebirdSQL/firebird/issues/3879) | HOLDS-NEEDS-TEST | 28e18749ff | re2 rewrite in 4.0.0 refuses all four bare % quantifiers (3.0.14 still splits); closed by asfernandes with fix-version 6.0 Alpha 1 label, but it shipped in 4.0.0; no firebird-qa test (core_3522) |
| [#1625](https://github.com/FirebirdSQL/firebird/issues/1625) | HOLDS | e54682efa0 | fixed as CORE-1343 (#1762), duplicate; core_1343_test covers it; follow-up naming commit + duplicate |
| [#2149](https://github.com/FirebirdSQL/firebird/issues/2149) | HOLDS | fea7c61d97 | core_1725_test.py exists; follow-up naming the commit |
| [#2243](https://github.com/FirebirdSQL/firebird/issues/2243) | HOLDS | c27550a6bc | fixed as CORE-3547 (#3903), duplicate; core_3547_test pins it; follow-up naming commit + duplicate |
| [#4538](https://github.com/FirebirdSQL/firebird/issues/4538) | HOLDS | 11dec10f9f | #7924 fix, 6.0 only (5.0.4 still red); firebird-qa gh_7924_1 covers it |
| [#4719](https://github.com/FirebirdSQL/firebird/issues/4719) | HOLDS | b24b380cfd | mapopa's 2015 Debian spelling fix, in 2.5.5 and 3.0.0 |
| [#4858](https://github.com/FirebirdSQL/firebird/issues/4858) | HOLDS | 94e9cc985f | CORE-4774 fix, duplicate of #5073; follow-up naming commit + duplicate; PSQL returning-into form has no firebird-qa test |
| [#5011](https://github.com/FirebirdSQL/firebird/issues/5011) | HOLDS | b9c1f9fee1 | CORE-5667 fix, duplicate of #5933; core_5667_test.py already runs this query; follow-up naming commit + duplicate |

Reports per batch: `*-batch.md` in this folder. Drafted corrections: `phoenix/triage/CLAIMS.md`, "Corrections (audit, 2026-12-07)".

**#3352 (corrected earlier):** asfernandes replied "Wrong" at 2026-12-06 23:22 and opened [#9412](https://github.com/FirebirdSQL/firebird/pull/9412) "Fix #3352" at 23:32 - ACOS/ASIN treat a few-ULP overshoot of ±1 as ±1; AlexPeshkoff approved 2026-12-07. No test in the PR; we offer `core_2970_test.py`.
