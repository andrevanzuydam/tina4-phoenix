# PR - posted 2026-12-28 as FirebirdSQL/firebird#9534

**Title:** Fix #9519 - A second ALTER FUNCTION in the same transaction keeps the first one's parameters, or crashes
**From:** `andrevanzuydam/tina4-phoenix:fix/ddl-reuses-scanned-version-pr` (`19811d2cef`, one commit, the same tree as the tested `fix/ddl-reuses-scanned-version` at `12140e10fd`) **into** `FirebirdSQL/firebird:master` (`1e3faa8d16`)

---

When a function or procedure is altered twice in one transaction, the cache keeps what the first ALTER set: after COMMIT every attachment checks calls against the first parameter list while running the second body, and a PSQL routine altered into an external one crashes the process (#9519). `CacheElement::newVersion()` reused the transaction's own version even after an earlier statement had given it its mini scan. This PR starts a new version over such a routine version, as `newVersion()` already does over a ready one.

**Cause.** `CreateAlterFunctionNode::execute` (and the procedure one) asks `newVersion()` for the routine and gets it with `NOCOMMIT | MINISCAN`. The mini scan reads the parameters and the kind of body, and leaves the version in RELOAD state. A second ALTER in the same transaction finds that version MODIFIED, and `newVersion()` keeps it. The later reload (`Function::reload`, `jrd_prc::reload`) rereads only the BLR, so the parameter list and the choice between PSQL and an external engine stay as the first ALTER left them. With an external second ALTER, reload finds no BLR, the version stays half built, and the call crashes. It came with the metacache merge `cbc687dbe7`; its first parent gives the second definition, as 5.0 does.

**Fix.** In `CacheElement::newVersion()`, a MODIFIED version of a function or procedure that is in RELOAD state gets a new version on top, the same path as for a ready one. A version that was never scanned is still reused, since its first scan reads the current rows. Relations and other objects are left as they are: a relation's DDL asks for a new version for every system row it stores, and a version per row would only pile up (found in review).

**Testing.** macOS arm64, embedded unless it says server. Scripts in [finds/two-alters](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/triage/finds/two-alters); the expected results were written before running.

| Case | 5.0.4 | master | with this change |
|---|---|---|---|
| Two ALTER FUNCTION changing the parameters, COMMIT, call (`o-two-alters-standalone-noauto.sql`) | 6 | wrong number of arguments | 6 |
| The same seen from a second SuperServer attachment (`s1-two-att.steps`) | - | f(1,2,3) refused, f(1,2) = 3 | 6; f(1,2) refused |
| Two ALTER PROCEDURE changing the parameters (`s5-two-alter-procedure.sql`) | 6 | wrong number of arguments | 6 |
| PSQL ALTER then ALTER to ENGINE UDR, call in the transaction, after COMMIT, new attachment (`s3-psql-then-udr.sql`) | -1, 6, 6 | crash | 6, 6, 6 |
| Two header-only ALTER PACKAGE changing a function's parameters (`n-two-headers-noauto.sql`) | - | wrong number of arguments | unimplemented package |
| Two ALTER TABLE in one transaction, rows stored between them (`s4-two-alter-table.sql`) | - | format 3, all rows | the same |

- **firebird-qa:** `tests/functional/metacache/two_alters_one_transaction_test.py` (new, FirebirdSQL/firebird-qa#78) fails on master (the server goes down at the UDR step) and passes with this change.
- **Full suite** through SuperServer, master `1e3faa8d16` against this change with the DROP PACKAGE BODY fix (#9535) on top, at `5db9faa42a` (the last commit only reshapes the code): no test fails only with the changes; 85 fail on master, 83 with them, the two extra on master being `core_3323` (timing) and `core_4359` (a user left behind by an earlier test). Every case above and the qa test rerun on the final tree: the same results.
- **Debug build:** a debug build with this change, the DROP PACKAGE BODY fix and #9443's change: every case above gives the release results, no assertion.
- **Reviews:** two independent rounds. The first found that relations ask for a new version per stored system row, so the change now covers only functions and procedures. The second found nothing worse than master; with the DROP PACKAGE BODY fix, a RECREATE PACKAGE BODY leaves one extra uncommitted version per routine until it is freed. Its style point is taken: the routine-only path is an `if constexpr` block. It also reads ALTER EXTERNAL FUNCTION as having had the same stale version, which the same change covers (read in source, not tested).

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
