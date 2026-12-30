# PR - posted 2026-12-30 as [#9547](https://github.com/FirebirdSQL/firebird/pull/9547)

**Title:** Fix #9546 - A failed ALTER FUNCTION or ALTER PROCEDURE undoes the earlier ALTER of it in the same transaction
**Builds on #9534, which has to go in first.** **From:** `andrevanzuydam/tina4-phoenix:fix/failed-ddl-keeps-earlier-version-pr` (the #9534 commit, then this one; tree of the tested `fix/failed-ddl-keeps-earlier-version` at `a8915d8998`) **into** `FirebirdSQL/firebird:master` (`1e3faa8d16`)

---

**Builds on #9534, which has to go in first.** This branch carries its commit, then this one.

When a routine is altered twice in one transaction and the second ALTER fails, the COMMIT stores the first ALTER but the metadata cache keeps the old routine, in SuperServer for every attachment (#9546). The failing statement undid every cache version of the routine that its transaction had made. This PR gives such a statement a cache version of its own and undoes only that one.

**Cause.** `CreateAlterFunctionNode::execute` and `CreateAlterProcedureNode::execute` (DdlNodes.epp) catch a failure after `newVersion` and call `CacheElement::rollback()`, which removes every uncommitted entry of the current transaction from the routine's version list (`ListEntry::rollback`). The first ALTER's entry goes with it, and at COMMIT its `dfw_modify_*` work commits the newest entry left, the old committed one. It came with the metadata cache merge `cbc687dbe7`; its first parent `5a65d481da` runs the new body after the COMMIT.

**Fix** (CacheVector.h, met.h, DdlNodes.epp).
- `newVersion(tdbb, id, true)`: the two statements ask for a version of their own. For a routine whose transaction already has an uncommitted version (`MODIFIED`), a new entry is started, as #9534 does when that version waits for a reload. Other callers, `MET_change_fields` (once per parameter row) among them, are unchanged.
- `statementMark()` takes that entry right after `newVersion`, and on failure `rollbackStatement(tdbb, mark)` removes the transaction's uncommitted entries down to and including it: the statement's own, and any stacked on it since (an AFTER DDL trigger can make one, with ALTER DOMAIN of a parameter's domain). The earlier statements' entries stay.
- An entry of an earlier statement left uncommitted under the committed head isn't returned to anyone (`getEntry` takes the first committed one, or the reader's own) and goes with the next `gc()`. #9534 already leaves entries that way, and so does master for ALTER then DROP in one transaction.

**Testing.** macOS arm64, embedded unless it says SuperServer. Scripts in [finds/failed-alter-rollback](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/triage/finds/failed-alter-rollback); expected results written in `EXPECTED.md` before running.

| Case | 5.0.4 | master | with this change |
|---|---|---|---|
| ALTER FUNCTION (20), failing ALTER, COMMIT: in tx / after COMMIT / new attachment (`t1`, `t2`) | 18 / 20 / 20 | 18 / **18** / 20 | 20 / 20 / 20 |
| The same for a procedure (`t3`) and for RECREATE PACKAGE BODY (`t6`) | 18 / 20 / 20 | 18 / **18** / 20 | 20 / 20 / 20 |
| SuperServer, a second attachment connected throughout, after the COMMIT (`t8`) | 20 and 20 | **18 and 18** | 20 and 20 |
| Failed ALTER of another function (`t5`); failed ALTER, then ALTER 21 (`t7`) | 20 / 21 after COMMIT | 20 / 21 | 20 / 21 |
| Failed CREATE, then CREATE (`t9`); a failed ALTER alone (`t10`) | 5 / 18 | 5 / 18 | 5 / 18 |
| AFTER ALTER FUNCTION trigger alters the parameter's domain, then raises (`t11`), after COMMIT | 20 | 18 | 20 |

`t11` gives 20 with the first version of this change too (before `statementMark`): its domain change is undone with the statement, so the leftover version would have had the same signature. The mark comes from reading the code, not from a case that tells the two apart.

- **firebird-qa:** `tests/bugs/gh_9546_test.py` (new, FirebirdSQL/firebird-qa#83) fails on master (18 for all three) and passes with this change, through SuperServer.
- **#9534's cases** (two ALTERs in one transaction, PSQL then UDR, two ALTER TABLEs, two ALTER PROCEDUREs): the same results as #9534 alone.
- **Full suite** through SuperServer, master `1e3faa8d16` against this change (`a8915d8998`): no test fails only with the change; 85 fail on master and 83 with it, the two extra on master being `core_3323` (timing) and `core_4359` (a user left behind by an earlier test).
- **Debug build** with this change and our other open metacache fixes (#9518, #9530, #9534, #9535): every case above, no assertion.
- **Review:** an independent round found nothing worse than master and one gap, an AFTER DDL trigger stacking a version on the statement's own; `statementMark` closes it. It also noted, not touched here: a failed RECREATE PACKAGE BODY leaves cache versions for the functions that succeeded before the failing one, as master does.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
