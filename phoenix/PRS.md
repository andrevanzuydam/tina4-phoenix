# Pull requests to upstream

Every fix that's heading for FirebirdSQL/firebird, from fork branch to merged. `phoenix/prs.sh` checks the live state - fork CI, firebird-qa, and our open and closed PRs upstream - so this page only has to hold what a script can't know: the decisions and the links.

Nothing in the "Upstream" columns is posted until Andre has read it.

Each issue with a proven fix also gets a "fixed, PR on its way" comment (with the fetch to take it early); drafts and posted links in [triage/CLAIMS.md](triage/CLAIMS.md).

| Fix | Issues | Branch (tip) | Fork CI | firebird-qa | Issue comment | Upstream PR | State |
|---|---|---|---|---|---|---|---|
| [gpre quoted keywords](fixes/gpre-quoted-keywords.md) | #791 | `fix/gpre-quoted-keywords` (`6c2136c3f3`) | [green, 23/23](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47127542344) | [baseline, done](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47306377351): 2,832 passed, 222 failed, 182 skipped, 8 errors (doubles as #791's) | drafted on `triage/791` | drafted in [PR.md](fixes/gpre-quoted-keywords/PR.md) | **waiting on Andre** to post |
| [Parameter types in expressions](fixes/parameter-types-in-expressions.md) | #547, #5748, #6432 | `fix/parameter-types-in-expressions` (`e18c594953`) | [22/23 + local arm64](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47336830914) | matches master, 77 each ([comparison](fixes/parameter-types-in-expressions/qa-2026-12-04.md)) | - | drafted in [PR.md](fixes/parameter-types-in-expressions/PR.md) | **waiting on Andre** |
| [Remote profiler hang on macOS](fixes/remote-profiler-hang.md) | none open (gh_8176 test) | `fix/remote-profiler-hang` (`e7a185deb3`) | [green, 23/23](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47330193682) | gh_8176 passes 6/6 locally | - | [#9407](https://github.com/FirebirdSQL/firebird/pull/9407), 2026-12-04 | **in review** |
| [Deep expression crashes the server](fixes/deep-expression-crash.md) | #739 | `fix/deep-expression-crash` (`236902e3ee`) | [22/23 + local arm64](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47382459593) | matches master at `5d98ffcee2`, 82 each | drafted on `triage/739` | drafted in [PR.md](fixes/deep-expression-crash/PR.md) | **ready to post** - text approved, CI green (arm64 local) |
| [Numbers of different scales overflow when compared](fixes/numeric-compare-scale.md) | #567 | `fix/numeric-compare-scale` (`d0138b91cb`) | [green, 23/23](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47482806417) | matches master `9ee1900666` ([comparison](fixes/numeric-compare-scale/qa-2026-12-05.md)) | drafted on `triage/567` | drafted in [PR.md](fixes/numeric-compare-scale/PR.md) | **proven, waiting on Andre's read** |
| [Nested parentheses: quadratic parser memory](fixes/parser-trial-memory.md) | none upstream | `fix/parser-trial-memory` (`855d6cf410`) | [green, 23/23](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47487201163) | matches master ([comparison](fixes/parser-trial-memory/qa-2026-12-05.md)); Linux checked | - | drafted in [PR.md](fixes/parser-trial-memory/PR.md) | **proven, waiting on Andre's read** |
| [DEFAULT not checked against its type](fixes/default-type-check.md) | #1497, #4455 | `fix/default-type-check` (`f353324c16`) | [23/23](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47505467499) | second run matches master apart from the 2 updated tests ([notes](fixes/default-type-check/qa-2026-12-05.md)); firebird-qa fork `fix/default-type-check` (`4e220e59`) | - | drafted in [PR.md](fixes/default-type-check/PR.md) | **proven** - tests 56/56, restore checked, QA and CI |
| [View CHECK OPTION names an empty constraint](fixes/view-check-option.md) | #1560 | `fix/view-check-option` (`4b82b8465d`) | [green, 23/23](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47501088231) | matches master apart from the 2 pinned tests (pass with firebird-qa fork `fix/check-option-message`, `8a503ad1`) and `gh_9192` (CPU timing: fix 2/3, master 3/3 on alternating reruns) | - | drafted in [PR.md](fixes/view-check-option/PR.md) | **proven, waiting on Andre's read** (message number shared with #3129) |
| [Floating-point NaN compares inconsistently](fixes/nan-compare.md) | #2591 | `fix/nan-compare` (`d102b72f37`) | [running](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47503194741) | matches master ([comparison](fixes/nan-compare/qa-2026-12-05.md); core_3323 flaky on both) | - | drafted in [PR.md](fixes/nan-compare/PR.md) | **proving** - Android CI job hit Maven Central 429 twice (10 fork CI runs at once); rerun when quieter |
| [isql -x breaks on a trailing line comment](fixes/isql-extract-line-comment.md) | #2827 | `fix/isql-extract-line-comment` (`ca0db3a816`) | 23/23 | matches master (80 failed, nothing new; core_4880 and gh_8219 passed this time) | - | drafted in [PR.md](fixes/isql-extract-line-comment/PR.md) | **proven** - tests 14/14, QA and CI |
| [A routine using a column's generated domain can't be dropped](fixes/drop-shared-implicit-domain.md) | #2856 | `fix/drop-shared-implicit-domain` (`113c55911f`) | 22/23 (Android: Maven 429, rerun) | matches master (82 failed) | - | drafted in [PR.md](fixes/drop-shared-implicit-domain/PR.md) | **proving** - tests 14/14 |
| [ALTER VIEW makes views select from each other](fixes/view-cycle.md) | #3129 | `fix/view-cycle` (`59386b80e0`) | 23/23 | matches master (81 failed; gh_8219 timing noise) | - | drafted in [PR.md](fixes/view-cycle/PR.md) | **proven** - tests 20/20, QA and CI |
| [WITH CHECK OPTION on a view of a procedure crashes the engine](fixes/view-check-option-procedure.md) | #3191 | `fix/view-check-option-procedure` (`6dadd4c278`) | 23/23 | matches master (83 failed; gh_9072 caught another test's late firebird.log line, passes 3/3 alone) | - | drafted in [PR.md](fixes/view-check-option-procedure/PR.md) | **proven** - tests 9/9, QA and CI |
| [A long numeric string won't convert to DOUBLE](fixes/long-string-to-double.md) | #3242 | `fix/long-string-to-double` (`3c2b7ba90a`) | 23/23 | matches master (83 failed; gh_7188 client-memory timing noise, passes 3/3 alone) | - | drafted in [PR.md](fixes/long-string-to-double/PR.md) | **proven** - tests 21/21, 5,000-string comparison, QA and CI |
| [isql HELP SET and SET leave things out](fixes/isql-help-set.md) | #3386 | `fix/isql-help-set` (`87240167b2`) | 21/23, macOS queued | matches master apart from the 2 tests the fork updates (84 failed); firebird-qa fork `fix/isql-help-set` (`169e6483`) updates 2 tests | - | drafted in [PR.md](fixes/isql-help-set/PR.md) | **proving** - tests 12/12 |
| [A blob compares with a number or date as text](fixes/blob-compare-priority.md) | #3646 | `fix/blob-compare-priority` (`f26a8732f6`) | 21/23, macOS queued | 524 blob tests match master (core_5167 kept the boolean case out); full suite matches master (83 failed; dtt_recursive_calls caught another test's firebird.log line, passes 3/3 alone) | - | drafted in [PR.md](fixes/blob-compare-priority/PR.md) | **proven** - tests 20/20, QA and CI |
| [FOR UPDATE OF doesn't take qualified columns](fixes/for-update-of-qualified.md) | #4070 | `fix/for-update-of-qualified` (`9f76816e36`) | running | FOR UPDATE tests match master; full suite queued after #3646 | - | drafted in [PR.md](fixes/for-update-of-qualified/PR.md) | **proving** - tests 11/11 |
| [An expression index reading its own table crashes the engine](fixes/index-expression-self-read.md) | #4107 | `fix/index-expression-self-read` (`73cdc94e0a`) | running | queued after #4070 | - | drafted in [PR.md](fixes/index-expression-self-read/PR.md) | **proving** - tests 11/11 |
| [isc_decode_timestamp() says "no daylight saving"](fixes/decode-timestamp-isdst.md) | #4214 | `fix/decode-timestamp-isdst` (`63aa7edd92`) | running | queued after #4107; unit tests pass | - | drafted in [PR.md](fixes/decode-timestamp-isdst/PR.md) | **proving** - tests 6/6 |
| [gbak usage doesn't name switch values](fixes/gbak-usage-params.md) | #4332 | `fix/gbak-usage-params` (`1147cf7f55`) | running | queued after #4214 | - | drafted in [PR.md](fixes/gbak-usage-params/PR.md) | **proving** - tests 28/28 |
| [ROW_COUNT after MERGE counts only the last insert](fixes/merge-row-count.md) | #4722 | `fix/merge-row-count` (`54d539c4bb`) | running | MERGE/ROW_COUNT subset (575 run) matches master; full suite queued after #4332 | - | drafted in [PR.md](fixes/merge-row-count/PR.md) | **proving** - tests 17/17 |
| [DB_KEY lookup through a concatenation finds the wrong rows](fixes/dbkey-concatenation.md) | #4852 | `fix/dbkey-concatenation` (`888b7bcc23`) | running | DB_KEY subset (51) matches master; full suite queued after #4722 | - | drafted in [PR.md](fixes/dbkey-concatenation/PR.md) | **proving** - tests 17/17 |
| [SHOW TABLE and isql -x drop a foreign key's own index](fixes/isql-fk-index.md) | #5099 | `fix/isql-fk-index` (`7bb2c81f12`) | running | FK subset (70) matches master; full suite queued after #4852 | - | drafted in [PR.md](fixes/isql-fk-index/PR.md) | **proving** - tests 8/8 |
| [CREATE TABLE after a failed CREATE TABLE crashes the engine](fixes/create-table-retry.md) | #4067 | `fix/create-table-retry` (`531065b604`) | queued | AUTODDL OFF subset (123) matches master; full suite queued after #5099 | - | drafted in [PR.md](fixes/create-table-retry/PR.md) | **proving** - tests 12/12 |
| [A view's COALESCE survives an outer join that finds no row](fixes/view-outer-join-expr.md) | #5250 | `fix/view-outer-join-expr` (`3734717d2e`) | queued | view subset (371) matches master after the second commit (first caught gh_4314's plan; gh_6220 timing, 3/3 alone); full suite to queue | - | drafted in [PR.md](fixes/view-outer-join-expr/PR.md) | **proving** - tests 31/31 |
| [A NULL in a unique key blocks changes to the parent row](fixes/fk-null-parent-key.md) | #5248 | `fix/fk-null-parent-key` (`f2cfb92b93`) | - | FK subset: 2 firebird-qa tests pin today's rule on purpose (`fkey/cascade/test_master_uk_*_if_no_cascade`, from #8598, discussed with Vlad) | - | none | **firebird-devel first** - semantics; tests 16/16 |
| [SET or DROP DEFAULT rebuilds the column's indices](fixes/default-no-index-rebuild.md) | #5262 | `fix/default-no-index-rebuild` (`f0b56cb93a`) | queued | defaults/identity/ALTER DOMAIN subset (204) matches master; full suite to queue | - | drafted in [PR.md](fixes/default-no-index-rebuild/PR.md) | **proving** - tests 17/17 |
| [Filters on a derived table's expressions aren't pushed into it](fixes/derived-expr-pushdown.md) | #5169 (+ #4314 follow-up) | `fix/derived-expr-pushdown` (`1fa0c4de20`) | queued | derived-table subset (232) matches master apart from gh_4314, updated on firebird-qa fork `fix/derived-expr-pushdown` (`f7851a90`); first engine-side attempt caught by core_4488/4528/4809 and reverted | - | drafted in [PR.md](fixes/derived-expr-pushdown/PR.md) | **proving** - tests 30/30, #5169 875 to 143 fetches |
| [A condition on a USING column can't use an index](fixes/using-join-column.md) | #5327 | `fix/using-join-column` (`54900813b3`) | queued | USING/NATURAL subset (121) matches master apart from core_4809, updated on firebird-qa fork `fix/using-join-column` (`f27c32fb`) | - | drafted in [PR.md](fixes/using-join-column/PR.md) | **proving** - tests 24/24, 204,661 to 68,215 fetches |
| [A UNION view ignores its indices when compared with a subquery](fixes/union-subquery-pushdown.md) | #5267 | `fix/union-subquery-pushdown` (`d640567419`) | queued | UNION/HAVING subset (346) matches master | - | drafted in [PR.md](fixes/union-subquery-pushdown/PR.md) | **proving** - tests 20/20, 205,894 to 3,480 fetches |
| [BIN_SHL and BIN_SHR wrap a shift of 64 or more](fixes/bin-shift-width.md) | #5509 | `fix/bin-shift-width` (`3321da62d8`) | queued | BIN_ subset (22) matches master | - | drafted in [PR.md](fixes/bin-shift-width/PR.md) | **proving** - tests 28/28 (16/28 upstream) |
| [A cursor field computed by a subquery can be read only once](fixes/cursor-subquery-field.md) | #5646 | `fix/cursor-subquery-field` (`1f58ef4a62`) | queued | cursor/LATERAL/derived subset (182) matches master | - | drafted in [PR.md](fixes/cursor-subquery-field/PR.md) | **proving** - tests 20/20 (4/20 upstream) |
| [A derived table column made of GEN_ID changes at each reference](fixes/derived-volatile-column.md) | #2667 | `fix/derived-volatile-column` (`c1bfca6a22`) | queued | GEN_ID/RAND/UNION/HAVING subset (573) matches master | - | drafted in [PR.md](fixes/derived-volatile-column/PR.md) | **proving** - tests 19/19 (6/19 upstream) |
| [A UTF8 column can be changed to fewer bytes of NONE](fixes/charset-none-capacity.md) | #5036 | `fix/charset-none-capacity` (`340cc5f647`) | queued | ALTER TYPE/DOMAIN subset (62) matches master | - | drafted in [PR.md](fixes/charset-none-capacity/PR.md) | **proving** - tests 13/13 (7/13 upstream) |
| [`isql -x` writes routine bodies before the triggers they need](fixes/isql-extract-bodies-after-triggers.md) | #5078 | `fix/isql-extract-bodies-after-triggers` (`a29272a377`) | queued | isql -x subset (61) matches master | - | drafted in [PR.md](fixes/isql-extract-bodies-after-triggers/PR.md) | **proving** - tests 5/5 (2/5 upstream) |
| [CI_AI narrow collation: =, GROUP BY, DISTINCT and keys disagree](fixes/ci-ai-expansion-compare.md) | #4388 | `fix/ci-ai-expansion-compare` (`52a09dfb51`) | queued | collation subset (364) matches master | - | drafted in [PR.md](fixes/ci-ai-expansion-compare/PR.md) | **proving** - tests 19/19 (10/19 upstream) |
| [CREATE OR ALTER VIEW fails when another view uses its column's domain](fixes/view-shared-implicit-domain.md) | #5140 | `fix/view-shared-implicit-domain` (`a04b9a033c`) | queued | view subset (190) matches master | - | drafted in [PR.md](fixes/view-shared-implicit-domain/PR.md) | **proving** - tests 9/9 (2/9 upstream) |
| [A column GRANT doesn't reach procedures and triggers compiled before it](fixes/column-security-class-cache.md) | #5392 | `fix/column-security-class-cache` (`92f3f9831c`) | queued | GRANT/REVOKE subset (197) matches master | - | drafted in [PR.md](fixes/column-security-class-cache/PR.md) | **proving** - tests 11/11 (8/11 upstream) |
| [isql SHOW CHECK needs a table name](fixes/isql-show-check.md) | #5471 | `fix/isql-show-check` (`23b120497d`) | queued | SHOW subset (49) all pass | - | drafted in [PR.md](fixes/isql-show-check/PR.md) | **proving** - tests 7/7 (4/7 upstream) |
| [UPPER fails on a character whose upper case the charset lacks](fixes/upper-unmappable-char.md) | #5483 | `fix/upper-unmappable-char` (`4d3ed4ad26`) | queued | character-set subset (891) matches master (3 load flakes pass on rerun) | - | drafted in [PR.md](fixes/upper-unmappable-char/PR.md) | **proving** - tests 12/12 (8/12 upstream) |
| [isql stops a script at a COMMIT after DROP DATABASE](fixes/isql-commit-without-db.md) | #5550 | `fix/isql-commit-without-db` (`9ffcc998bc`) | queued | DROP DATABASE/BAIL subset (415) matches master (2 timing flakes pass on rerun) | - | drafted in [PR.md](fixes/isql-commit-without-db/PR.md) | **proving** - tests 10/10 (0/10 upstream) |
| [A GRANT on a table granted to a package stops the engine](fixes/grant-package-acl.md) | #5558 | `fix/grant-package-acl` (`80d6601d79`) | queued | GRANT/package subset (197) matches master | - | drafted in [PR.md](fixes/grant-package-acl/PR.md) | **proving** - tests 11/11 (process aborts upstream) |
| [OVERLAY on a binary blob corrupts the first row](fixes/overlay-binary-blob.md) | #5629 | `fix/overlay-binary-blob` (`66b1f02a3b`) | queued | OVERLAY subset (9) matches master | - | drafted in [PR.md](fixes/overlay-binary-blob/PR.md) | **proving** - tests 11/11 (5/11 upstream) |
| [Dropping a column erases every CHECK constraint of its table](fixes/drop-column-check-cleanup.md) | not reported (ISSUE.md) | `fix/drop-column-check-cleanup` (`90196807b2`) | queued | CHECK subset (108) matches master | - | drafted in [PR.md](fixes/drop-column-check-cleanup/PR.md) | **proving** - tests 7/7 (3/7 upstream); issue to file first |
| [ALTER TABLE DROP CONSTRAINT c, DROP column fails](fixes/drop-constraint-and-column.md) | #5717 | `fix/drop-constraint-and-column` (`73ca2561fd`) | queued | DROP CONSTRAINT subset (32) matches master | - | drafted in [PR.md](fixes/drop-constraint-and-column/PR.md) | **proving** - tests 8/8 (3/8 upstream) |
| [Renaming a column leaves its privileges on the old name](fixes/rename-column-privileges.md) | #5775 | `fix/rename-column-privileges` (`cae3f054ff`) | queued | GRANT/rename subset (208) matches master | - | drafted in [PR.md](fixes/rename-column-privileges/PR.md) | **proving** - tests 10/10 (4/10 upstream) |
| [gbak through the service manager exits 0 after an error](fixes/gbak-service-exit-code.md) | #5789 | `fix/gbak-service-exit-code` (`f1ec614d3f`) | queued | gbak subset (164) matches master | - | drafted in [PR.md](fixes/gbak-service-exit-code/PR.md) | **proving** - tests 6/6 (5/6 upstream) |
| [EXCEPTION with a non-ASCII replacing message on NONE](fixes/exception-message-none.md) | #5988 | `fix/exception-message-none` (`3c6fc66cc8`) | queued | exception subset (68) matches master | - | drafted in [PR.md](fixes/exception-message-none/PR.md) | **proving** - tests 8/8 (6/8 upstream) |
| [ROW_COUNT keeps counting across positioned UPDATEs](fixes/positioned-row-count.md) | #6065 | `fix/positioned-row-count` (`b75e1b0c07`) | queued | ROW_COUNT subset (688) matches master (3 load flakes pass on rerun) | - | drafted in [PR.md](fixes/positioned-row-count/PR.md) | **proving** - tests 8/8 (5/8 upstream) |
| [UNION result columns made of functions have no name](fixes/union-column-names.md) | #6182 | `fix/union-column-names` (`71867ed0d0`) | queued | UNION/HAVING subset (340) matches master apart from core_3091 (header pinned; firebird-qa branch ready) | - | drafted in [PR.md](fixes/union-column-names/PR.md) | **proving** - tests 7/7 (1/7 upstream) |
| [ORDER BY a case-insensitive column, then another](fixes/sort-ci-multi-key.md) | #6196 | `fix/sort-ci-multi-key` (`ddf22ebb45`) | queued | collation subset (294) matches master | - | drafted in [PR.md](fixes/sort-ci-multi-key/PR.md) | **proving** - tests 10/10 (4/10 upstream) |
| [ALTER TRIGGER of a missing trigger says "Column unknown"](fixes/alter-missing-trigger.md) | #6197 | `fix/alter-missing-trigger` (`46ac8d5678`) | queued | trigger subset (117) matches master | - | drafted in [PR.md](fixes/alter-missing-trigger/PR.md) | **proving** - tests 7/7 (6/7 upstream) |
| [`isql -x` drops the collation of computed columns](fixes/isql-computed-collation.md) | #6382 | `fix/isql-computed-collation` (`87136ed838`) | queued | isql -x subset (61) matches master | - | drafted in [PR.md](fixes/isql-computed-collation/PR.md) | **proving** - tests 12/12 (8/12 upstream) |
| [Predicate copied across text fields of different collations](fixes/distribute-equalities-collation.md) | #6343 | `fix/distribute-equalities-collation` (`0222d42464`) | queued | join/collation subset (965 run) matches master | - | drafted in [PR.md](fixes/distribute-equalities-collation/PR.md) | **proving** - tests 8/8 (5/8 upstream) |
| [nbackup header gives a dead e-mail address](fixes/nbackup-header-email.md) | #6470 | `fix/nbackup-header-email` (`2c5d244e80`) | queued | nbackup subset (10 run) matches master | - | drafted in [PR.md](fixes/nbackup-header-email/PR.md) | **proving** - tests 5/5 (3/5 master) |
| [UPDATE through a view WITH CHECK OPTION needs every column granted](fixes/view-trigger-column-grant.md) | #6491 | `fix/view-trigger-column-grant` (`4e483868eb`) | queued | view/grant subset (26 run) and every "no permission" test (54 run) match master | - | drafted in [PR.md](fixes/view-trigger-column-grant/PR.md) | **proving** - tests 8/8 (5/8 upstream) |
| [TYPE OF COLUMN on a view keeps a deleted domain](fixes/type-of-view-column-source.md) | #6499, #6500 | `fix/type-of-view-column-source` (`7f9470ad7d`) | queued | TYPE OF / ALTER subset (273 run) matches master | - | drafted in [PR.md](fixes/type-of-view-column-source/PR.md) | **proving** - tests 5/5 (1/5 master, 3 crashes) |
| [`isql -x` loses an external routine's hex body](fixes/isql-external-body-hex.md) | #6535 | `fix/isql-external-body-hex` (`9d698eb7e1`) | queued | isql extract subset (105 run) matches master | - | drafted in [PR.md](fixes/isql-external-body-hex/PR.md) | **proving** - tests 6/6 (4/6 master) |
| [A UDR in an expression index crashes the garbage collector](fixes/udr-system-attachment.md) | #6843 | `fix/udr-system-attachment` (`2ee5a548cd`) | queued | UDR/computed/GC subset (162 run) matches master | - | drafted in [PR.md](fixes/udr-system-attachment/PR.md) | **proving** - tests 4/4 (2/4 upstream, server crash) |
| [`isql -x` declares TYPE OF COLUMN on a view too early](fixes/isql-type-of-view-column.md) | #6862 | `fix/isql-type-of-view-column` (`6e5d31f561`) | queued | isql extract subset (105 run) matches master apart from core_6038, a flake (firebird.log Srp shutdown lines; passed 2/2 rerun alone) | - | drafted in [PR.md](fixes/isql-type-of-view-column/PR.md) | **proving** - tests 6/6 (0/6 master) |
| [DROP TABLE / VIEW leave their default security class](fixes/drop-relation-default-class.md) | #6868 | `fix/drop-relation-default-class` (`110de2c617`) | queued | security/DROP subset (719) running | - | drafted in [PR.md](fixes/drop-relation-default-class/PR.md) | **proving** - tests 5/5 (1/5 master) |
| [`isql -x` writes ALTER CHARACTER SET before its collation](fixes/isql-collations-before-charsets.md) | #7315 | `fix/isql-collations-before-charsets` (`205ef8f02f`) | queued | isql extract subset (105 run) matches master apart from core_6038, the same order-dependent flake (passed 2/2 alone) | - | drafted in [PR.md](fixes/isql-collations-before-charsets/PR.md) | **proving** - tests 3/3 (1/3 master) |

## Close-out comments, second round (checked 2026-12-05)

Run on master `9ee1900666` (6.0.0.2548), embedded; each draft, script and output on `triage/<n>`. **Posted 2026-12-05** on Andre's go-ahead ("Post all seven"), each ending "I think this one can be closed."

| Issue | Verdict | How it was checked | Draft |
|---|---|---|---|
| #1625 Subquery in CASE | can't reproduce | the reported query runs, no "context already in use" | [posted](https://github.com/FirebirdSQL/firebird/issues/1625#issuecomment-7436386901) |
| #1916 Index of many unicode characters | can't reproduce | 63,454 single code points through a UNICODE index; U+FDFA up to six times | [posted](https://github.com/FirebirdSQL/firebird/issues/1916#issuecomment-7436387271) |
| #2243 Double minus zero in indices | can't reproduce | `-0e0`/`0e0` stored and searched both ways through an index; unique index refuses the pair | [posted](https://github.com/FirebirdSQL/firebird/issues/2243#issuecomment-7436387663) |
| #2084 Wrong error position in a derived table | fixed | unknown column reported at line 4, column 8 | [posted](https://github.com/FirebirdSQL/firebird/issues/2084#issuecomment-7436387969) |
| #2227 "Object INDEX is in use" after a failed RECREATE | fixed | second RECREATE gives the same key-size error; DROP works | [posted](https://github.com/FirebirdSQL/firebird/issues/2227#issuecomment-7436388305) |
| #2149 Restore with `-i` and explicit PSQL plans | fixed | `gbak -c -i` warns and completes; procedure, trigger, inactive indices kept | [posted](https://github.com/FirebirdSQL/firebird/issues/2149#issuecomment-7436388682) |
| #2288 Message for zero-length identifiers on DROP | fixed | DROP stops in the parser, as CREATE does | [posted](https://github.com/FirebirdSQL/firebird/issues/2288#issuecomment-7436389035) |
| #2276 Blob not found in an AFTER UPDATE trigger | fixed | two updates under a PSQL savepoint, trigger copies both old blobs | [posted](https://github.com/FirebirdSQL/firebird/issues/2276#issuecomment-7436524486) |
| #2472 isql -x and dependent computed fields | fixed | `COMPUTED BY (NULL)` then ALTER; the extract replays | [posted](https://github.com/FirebirdSQL/firebird/issues/2472#issuecomment-7436524814) |
| #2709 BUGCHECK on second COMMIT of DDL | can't reproduce | cross-charset FK commits; second COMMIT harmless | [posted](https://github.com/FirebirdSQL/firebird/issues/2709#issuecomment-7436525156) |
| #3240 Computed fields on computed fields | fixed | eight CASE levels compute, no request size limit | [posted](https://github.com/FirebirdSQL/firebird/issues/3240#issuecomment-7437262568) |
| #1213 BIN_AND argument type mismatch | fixed | `bin_and(2, 2 + 4)` works | [posted](https://github.com/FirebirdSQL/firebird/issues/1213#issuecomment-7437262896) |
| #3352 ACOS argument out of range | fixed | the report's query returns 0 | [posted](https://github.com/FirebirdSQL/firebird/issues/3352#issuecomment-7437263241) |
| #3440 ALTER VIEW of related views in one transaction | fixed | both ALTERs commit | [posted](https://github.com/FirebirdSQL/firebird/issues/3440#issuecomment-7437263595) |
| #2984 FK from a MON$ table | fixed | refused up front: SYSTEM schema | [posted](https://github.com/FirebirdSQL/firebird/issues/2984#issuecomment-7437264076) |
| #1361 LIKE/SIMILAR TO patterns longer than the field | fixed | long parameters answer, no truncation error | [posted](https://github.com/FirebirdSQL/firebird/issues/1361#issuecomment-7438032623) |
| #3879 SIMILAR TO % with quantifiers | consistent | all four quantified forms refused | [posted](https://github.com/FirebirdSQL/firebird/issues/3879#issuecomment-7438033006) |
| #3908 isql aborts on NULL + 2 | fixed | update leaves NULL, isql carries on | [posted](https://github.com/FirebirdSQL/firebird/issues/3908#issuecomment-7438033384) |
| #3647 Drop table with AFTER INSERT trigger updating it | fixed | drops cleanly | [posted](https://github.com/FirebirdSQL/firebird/issues/3647#issuecomment-7438033733) |
| #3540 Record size with computed fields | fixed | select * works, backup restores | [posted](https://github.com/FirebirdSQL/firebird/issues/3540#issuecomment-7438034153) |

## Comments that let an issue close (rechecked 2026-12-05)

Each rerun on master `9ee1900666` (6.0.0.2548) the same day; drafts on `triage/<n>` carry the recheck and its output. **Posted 2026-12-05** on Andre's go-ahead ("Use the recheck numbers for #724, then post all nine").

| Issue | Verdict | How it was checked | Comment |
|---|---|---|---|
| #735 Services API and unicode | can't reproduce | gsec and the driver round-trip non-ASCII names | [posted](https://github.com/FirebirdSQL/firebird/issues/735#issuecomment-7433972793) |
| #774 ALTER TABLE DROP/ADD after restore | can't reproduce | backup/restore, implicit domain names | [posted](https://github.com/FirebirdSQL/firebird/issues/774#issuecomment-7433973304) |
| #1057 UDF adaptive return type | obsolete | `fbudf` not shipped; `COALESCE` covers it | [posted](https://github.com/FirebirdSQL/firebird/issues/1057#issuecomment-7433973758) |
| #724 Slow updates after first UPDATE | can't reproduce | 500,000 rows, three updates 2.2-3.2 s | [posted](https://github.com/FirebirdSQL/firebird/issues/724#issuecomment-7433974224) |
| #813 Increasing domain varchar size | can't reproduce | widened domain takes and returns `'abc'` | [posted](https://github.com/FirebirdSQL/firebird/issues/813#issuecomment-7433974672) |
| #582 Params and fieldlength | fixed | longer parameter matches nothing, no error | [posted](https://github.com/FirebirdSQL/firebird/issues/582#issuecomment-7433975112) |
| #1275 Revoking a role without admin option | fixed | REVOKE fails, role stays granted | [posted](https://github.com/FirebirdSQL/firebird/issues/1275#issuecomment-7433975610) |
| #2251 Data type unknown with CASE | fixed | parameters typed BLOB (`c-2251`) | [posted](https://github.com/FirebirdSQL/firebird/issues/2251#issuecomment-7433976056) |
| #4581 gpre.cpp/ods.cpp suspicious tests | fixed (source) | both tests rewritten; read in source | [posted](https://github.com/FirebirdSQL/firebird/issues/4581#issuecomment-7433976467) |

Not on this list: #1036 (constants) - mostly shipped as package constants, but not usable in `DEFAULT`; its draft says so and leaves closing to the maintainers.

## Close-out comments, third round (posted 2026-12-05)

Each rerun on master `9ee1900666` (6.0.0.2548); drafts on `triage/<n>` carry the script, its output and `DRAFT.md`. **Posted 2026-12-05** on Andre's go-ahead ("Post all eight").

| Issue | Verdict | How it was checked | Comment |
|---|---|---|---|
| #4010 Duplicate keys with NULLs in a unique index | fixed (as far as a script shows) | second (1, 2, NULL) refused; index and natural scan both 1 row; constraint rebuilds | [posted](https://github.com/FirebirdSQL/firebird/issues/4010#issuecomment-7441477869) |
| #4177 GTT recreate with self FK bugchecks | fixed | recreate works, PK and FK there | [posted](https://github.com/FirebirdSQL/firebird/issues/4177#issuecomment-7441478416) |
| #4249 17-segment index blocks later indexes | fixed | refused as before; next `create table t2 (x int unique)` works | [posted](https://github.com/FirebirdSQL/firebird/issues/4249#issuecomment-7441479007) |
| #4263 `collate unicode =` on a CI_AI column | fixed | `= 'c'` 0 rows, `= 'C'` 1, same as LIKE | [posted](https://github.com/FirebirdSQL/firebird/issues/4263#issuecomment-7441479521) |
| #4538 ALTER COLUMN TYPE ignores a new charset | fixed | ISO8859_1 to ISO8859_2 | [posted](https://github.com/FirebirdSQL/firebird/issues/4538#issuecomment-7441480023) |
| #4719 "supress", "priviledge" | fixed (source) | neither word anywhere in `src` | [posted](https://github.com/FirebirdSQL/firebird/issues/4719#issuecomment-7441480488) |
| #4858 RETURNING rdb$db_key without an alias | fixed | procedure compiles, returns new Z and an 8-byte DB_KEY | [posted](https://github.com/FirebirdSQL/firebird/issues/4858#issuecomment-7441480959) |
| #5011 CTE final alias matching an earlier part | fixed | returns 1, no "cyclic dependencies" | [posted](https://github.com/FirebirdSQL/firebird/issues/5011#issuecomment-7441481557) |

Taken off this list: **#4067** - on the recheck it's a crash, not fixed (see the log).

## Other upstream repositories

An issue needs no fork; a pull request does. Andre's rule: fix it on a fork and send the PR rather than an issue - less work for the maintainers. Plain forks; the playground stays in tina4-phoenix.

| Repo | What | Draft | Posted | State |
|---|---|---|---|---|
| FirebirdSQL/python3-driver | Events crash or never arrive on macOS arm64: `isc_event_block()` names passed as fixed, not variadic - fixed on fork [andrevanzuydam/python3-driver](https://github.com/andrevanzuydam/python3-driver) `fix/macos-arm64-event-block` (`b17ddda7`) | [PR text](upstream/python3-driver-events/PR.md) | [#83](https://github.com/FirebirdSQL/python3-driver/pull/83), 2026-12-04 | **in review** |
| FirebirdSQL/firebird-qa | Plugin crashes on pytest 9 at `-vv` after the first test - fixed on fork [andrevanzuydam/firebird-qa](https://github.com/andrevanzuydam/firebird-qa) `fix/pytest-9` (`bd487b6f`) | [PR text](upstream/firebird-qa-pytest-9/PR.md), [local runs](upstream/firebird-qa-pytest-9/local-runs-2026-12-04.md) | [#46](https://github.com/FirebirdSQL/firebird-qa/pull/46), 2026-12-04 | **in review** |

## How a fix moves

1. **testing** - fork CI on every platform, then firebird-qa compared with the baseline run on `master`'s engine.
2. **waiting on Andre** - comment and PR drafts ready, nothing posted.
3. **posted** - the issue comment first, then the PR. Add both links here.
4. **in review** - check with `phoenix/prs.sh`; answer review comments on the fork branch, push, CI again.
5. **merged** or **closed** - note the outcome and what the maintainers said in `NOTES.md`.

## Log

- 2026-12-04 - #791: fork CI green (Android library job re-run once after Maven Central answered 429). Drafts fixed: the comment now has the silent `"READY"` case and says a fix is coming.
- 2026-12-04 - parameter types: four commits, 42/42 tests, unit tests green; fork CI and the firebird-qa baseline started.
- 2026-12-04 - firebird-qa: the first baseline run stopped after 1 test - firebird-qa's plugin 0.20.2 crashes on pytest 9.2. Pinned pytest below 9 in the fork's `qa.yml` (on `phoenix` only, never on a `fix/` branch) and restarted the baseline. Candidate report for FirebirdSQL/firebird-qa, Andre reads it first.
- 2026-12-04 - firebird-qa: forked, fixed and tested locally on pytest 7.4, 8.4 and 9.2. The crash needs `-vv`; `-v` is fine (checked before the draft claimed otherwise). The fork's `qa.yml` now runs from our `fix/pytest-9` branch. The first branch, `fix/pytest-9-terminal-reporter`, has a wrong claim in its first commit message and is superseded.
- 2026-12-04 - firebird-qa PR draft: Andre - "Reads right". Waiting only on the Docker run's link.
- 2026-12-04 - parameter types: firebird-qa runs locally instead of waiting on GitHub (Andre). Both engines built from the same tree - `master` `182205ff3e` and the fix `c5cb00f3d9` - in `~/projects/phoenix-engines`, set up like the Docker image; full suite on each, one after the other. Fork CI: macOS arm64 cancelled, GitHub found no runner - re-run when the run ends.
- 2026-12-04 - firebird-qa baseline on GitHub finished with the pytest pin: 3,236 tests in 47 minutes. Its link is in the firebird-qa PR draft.
- 2026-12-04 - firebird-qa: posted as [#46](https://github.com/FirebirdSQL/firebird-qa/pull/46) on Andre's go-ahead ("Post the firebird-qa PR"), from `fix/pytest-9` (`bd487b6f`).
- 2026-12-04 - python3-driver: event crash on macOS arm64 proven (buffer bytes), fixed on our fork (`b17ddda7`), event tests green on macOS arm64 (Python 3.11 Homebrew, 3.12, 3.14) and Linux arm64/x86-64; the rest of the suite identical before and after. PR drafted.
- 2026-12-04 - python3-driver PR draft: Andre - "Reads right".
- 2026-12-04 - python3-driver: posted as [#83](https://github.com/FirebirdSQL/python3-driver/pull/83) on Andre's go-ahead ("Post it"), from `fix/macos-arm64-event-block` (`b17ddda7`).
- 2026-12-04 - remote profiler hang (gh_8176) on macOS: two IPC bugs found and fixed on `fix/remote-profiler-hang`; unit tests red then green, repro 30/30, gh_8176 6/6. Fork CI started.
- 2026-12-04 - parameter types: local firebird-qa caught a regression (core_6108, COALESCE through `||`); fixed in `e18c594953`, full QA rerun queued after master's resume.
- 2026-12-04 - remote profiler PR draft: Andre - "looks good". Waiting on fork CI for its link.
- 2026-12-04 - remote profiler fix: fork CI green on all 23 jobs; link added to the PR draft.
- 2026-12-04 - remote profiler fix: posted as [FirebirdSQL/firebird#9407](https://github.com/FirebirdSQL/firebird/pull/9407) on Andre's go-ahead ("Post it"), from `fix/remote-profiler-hang` (`e7a185deb3`); merges cleanly with upstream master.
- 2026-12-04 - parameter types (`e18c594953`): fork CI 22 of 23; `build-macos-arm64` cancelled four times - GitHub found no runner (capacity), the job never started. It built green for `c5cb00f3d9`, and `e18c594953` builds and passes on this Mac (arm64). Re-run later.
- 2026-12-04 - Andre: "Local should be enough, don't do pr until proven" - the local Apple Silicon build stands in for GitHub's macOS arm64 job when no runner is free; no PR for a fix until it's proven.
- 2026-12-04 - parameter types: proven (45/45, firebird-qa matches master, CI 22/23 + local arm64); PR drafted.
- 2026-12-04 - #739: a deep expression crashes the server on POSIX; stack guard on `fix/deep-expression-crash`, 9/9, sweep clean to 20,000. firebird-qa on the fix and on master at the same base running.
- 2026-12-04 - #739: proven on macOS arm64 and Linux arm64 (Docker, CI build), firebird-qa matches master; PR drafted, waiting on the macOS x64 CI job.
- 2026-12-04 - #739 PR draft: Andre - "Looks good".
- 2026-12-04 - #739: macOS x64 green, CI 22/23 + local arm64; link in the PR draft.
- 2026-12-05 - Andre: hold the ready PRs (#739, parameter types, #791) - keep fixing; post them together when he can focus.
- 2026-12-05 - #567: not the domain - any comparison of exact numerics with different scales overflows when rescaled in 64 bits. Fixed on `fix/numeric-compare-scale`, 15/15; QA and CI running.
- 2026-12-05 - parser: nested trial parses saved full stack copies - quadratic memory on every platform (macOS hides it by compressing). Shared saves on `fix/parser-trial-memory`: 8,000 pairs 5.4 GB -> 29 MB. QA and CI running.
- 2026-12-05 - #567: firebird-qa matches master (nothing fails only with the fix); PR drafted, waiting on macOS x64 CI.
- 2026-12-05 - nine close-out comments posted (#735, #774, #1057, #724, #813, #582, #1275, #2251, #4581); #724 with the recheck's numbers.
- 2026-12-05 - parser: firebird-qa matches master (gh_9191 timing, 6/6 on rerun); PR drafted, waiting on macOS x64 CI.
- 2026-12-05 - #567: CI green 23/23; link in the PR draft.
- 2026-12-05 - parser: CI green 23/23; link in the PR draft.
- 2026-12-05 - upstream/master moved to `5a3023e640` (dyemanov, postfix for #9352: cvt2.cpp, ExprNodes.cpp). Every fix branch merges with it cleanly (git merge-tree); its new CVT2_same_strings() doesn't touch the comparison paths our fixes change. New fix branches start from it.
- 2026-12-05 - Close-outs posted for #1361, #3879, #3908, #3647, #3540 ("Post all five").
- 2026-12-05 - Upstream check (Andre: "Are we making sure we are not fixing things that have been fixed"): `upstream/master` still `9ee1900666`, no commits since our base; no upstream PR, open or closed, mentions any of the 17 issues fixed here (#791, #739, #547, #5748, #6432, #567, #1497, #1560, #2591, #2827, #2856, #3129, #3191, #3242, #3386, #3646, #4070) - the search was checked on #8176, where it finds #8177 and #9407. From now on each fix's brief records this check; if a PR exists we compare it with ours and back the better one.
- 2026-12-05 - #1497: CI green 23/23 on the first commit; second commit's CI running.
- 2026-12-05 - Close-outs posted for #3240, #1213, #3352, #3440, #2984 ("Post all five").
- 2026-12-05 - Close-outs posted for #2276, #2472, #2709 ("Post all three").
- 2026-12-05 - The nine earlier close-out comments edited to add "I think this one can be closed." (Andre: "Can we retro fix our previous posts then"); nothing else in them changed.
- 2026-12-05 - Seven close-out comments posted (#1625, #1916, #2243, #2084, #2227, #2149, #2288), now with an explicit "I think this one can be closed."
- 2026-12-05 - "Fixed, PR on its way" comments posted on #791, #739, #567, #547, #5748, #6432 on Andre's go-ahead ("Post all six"); links in triage/CLAIMS.md. #1497 and #1560 wait for firebird-qa and CI.
- 2026-12-05 - #1497 and #1560 fixed and green locally; firebird-qa and CI running. #1739 and #1496 grouped into one firebird-devel brief, `fixes/stale-dependents.md` (no PR).
- 2026-12-05 - Eight close-outs drafted on `triage/<n>` (#4010, #4177, #4249, #4263, #4538, #4719, #4858, #5011), not posted. #4067 dropped from the list: with `SET AUTODDL OFF`, a CREATE TABLE that fails (unknown domain, duplicate column, record too big) followed by a CREATE TABLE of the same name in the same transaction crashes the engine (isql exit 139, embedded, master `9ee1900666`). No upstream issue found for the crash itself.
- 2026-12-05 - Close-outs posted for #4010, #4177, #4249, #4263, #4538, #4719, #4858, #5011 ("Post all eight").
- 2026-12-05 - Batch 15 (#5101-#5310): #5250 fixed on `fix/view-outer-join-expr`; the first version wrapped every non-field view column and firebird-qa `gh_4314` caught a lost pushdown, so the second commit wraps only `possiblyUnknown()` expressions. #5248 fixed on `fix/fk-null-parent-key` but parked for firebird-devel: firebird-qa's `test_master_uk_delete_if_no_cascade` / `_update_` pin the current parent-side rule (written after #8598 with Vlad), so it's a semantics change, not a bug fix. #5106 and #5301 fixed (close-outs to draft); #5140 still there.
- 2026-12-05 - #5262 fixed on `fix/default-no-index-rebuild` (a temporary backtrace found `modifyField` rebuilding the column's indices for every clause). Batch 15 also: #5240, #5187, #5252, #5265, #5121 fixed on master (close-outs to draft), #5110 covered by `fix/view-cycle` (#3129), #5277 joins #4631 for firebird-devel, #5317 by design.
- 2026-12-05 - Optimization from the #5250 work: derived tables now get views' filter pushdown (`fix/derived-expr-pushdown`), decided in DSQL. The first try, in the engine, broke cursor NULLs after a positioned DELETE (core_4488) and DB_KEY joins (core_4528/4809); reverted with a new commit, no force-push.
- 2026-12-06 - #5169 turned out to be the derived-table pushdown (fixed on that branch). #5327 fixed on `fix/using-join-column`: USING/NATURAL columns use the matching side instead of COALESCE unless FULL or described differently; dyemanov had called it as designed. #5114 fixed on master.

## Sync with upstream (checked 2026-12-06)

Upstream master `7c2e0f50f7`. Every `fix/*` branch merges cleanly into it on its own; they're 1 to 16 commits behind, and none of those upstream commits touches a file we change. Merged one after another (alphabetical) onto upstream, three collide with each other - the one that lands second needs a merge of master first:
- `fix/derived-expr-pushdown` and `fix/cursor-subquery-field`: both add a static helper above `DerivedFieldNode::genBlr` in ExprNodes.cpp - keep both.
- `fix/nan-compare` and `fix/blob-compare-priority`: both add a static helper at the same place in cvt2.cpp - keep both.
- `fix/view-cycle` and `fix/view-check-option`: both take message 1028 (`isc_view_cycle` / `isc_check_option`) - the second one moves to 1029 and regenerates the message headers.

Files changed by more than one branch: DdlNodes.epp (7), ExprNodes.cpp (4), cvt2.cpp (3), extract.epp, StmtNodes.cpp, ExprNodes.h, cvt.cpp, msg/jrd.h, Firebird.pas (2 each). Before posting a PR: rerun this check, merge upstream master into the branch if it conflicts (no force-push).
