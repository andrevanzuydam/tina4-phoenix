# PR - posted 2026-12-28 as FirebirdSQL/firebird#9535

**Title:** Fix #9520 - After DROP PACKAGE BODY the dropped functions and procedures still run
**Builds on #9534, which has to go in first.** **From:** `andrevanzuydam/tina4-phoenix:fix/drop-package-body-pr` (`6a807a6d1d`: the #9519 commit, then this one; the PackageNodes.epp change is the tested `fix/drop-package-body-cache` at `8cd9f28e31`) **into** `FirebirdSQL/firebird:master` (`1e3faa8d16`)

---

After DROP PACKAGE BODY and COMMIT, a package's functions and procedures keep running their dropped bodies, in every attachment, until the database is closed (#9520). DROP PACKAGE BODY never asked the metadata cache for new versions of the routines it changes. This PR asks for one for each public function and procedure whose body it removes, as CREATE/ALTER FUNCTION does.

**Cause.** `DropPackageBodyNode::execute` (PackageNodes.epp) sets the BLR of each public routine to NULL with MODIFY. That posts `dfw_modify_function` / `dfw_modify_procedure`, whose phase 7 commits the routine's new cache version, but no new version was made: the package got one, its routines didn't. So the committed version with the old body stayed in the cache. It came with the metacache merge `cbc687dbe7`; its first parent `5a65d481da` raises "unimplemented package", as 5.0 does.

**Fix.** Before each MODIFY, load the routine's current version with `oldVersion(..., CacheFlag::OLD_ALTER)`, and after it ask for a new one with `newVersion`, the way ALTER FUNCTION does. Without the first call, a routine the cache hadn't loaded yet had only the dropping transaction's version, and other attachments couldn't find it until that transaction ended (found in review, measured). Private routines are dropped through `DropFunctionNode` / `DropProcedureNode`, which already handle the cache.

**Testing.** macOS arm64, embedded unless it says server. Scripts in [issues/9443/cases](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/triage/issues/9443/cases); the expected results were written in `EXPECTED.md` before running.

| Case | 5.0.4 | master | with this change |
|---|---|---|---|
| DROP PACKAGE BODY, COMMIT, call the function (`g-drop.sql`) | unimplemented package | 18 | unimplemented package |
| The same for an executable and a selectable procedure (`g2-drop-proc.sql`) | unimplemented package | 18, 18 | unimplemented package |
| Another attachment on a SuperServer, which ran the routines before the drop (`q-two-att.steps`) | - | 18, 18 | unimplemented package |
| DROP PACKAGE BODY, a call in the same transaction, ROLLBACK, calls (`m-drop-call-rollback-noauto.sql`) | 18; 18, 18 | 18; 18, 18 | unimplemented package; 18, 18 |
| A new body after the drop: committed between, and in one transaction (`p-drop-recreate`, `p2-…`) | 19 | 19 | 19 |
| Routines the cache never loaded; A drops, B calls before and after A's COMMIT (SuperServer, `r1_never_loaded.py`) | - | 18, 18; then 18, 18 | 18, 18; then unimplemented package |
| An AFTER DROP PACKAGE BODY trigger raises (it calls the function first, or not); calls in the transaction and after COMMIT (`r2-…`, `r5-…`) | - | trigger error; 18; 18 | trigger error; 18; 18 |
| DROP, call, CREATE BODY 19, call, COMMIT, calls (`r3-drop-call-create-noauto.sql`) | - | 18, 19; 19, 19 | unimplemented package, 19; 19, 19 |
| RECREATE PACKAGE BODY 20 (with and without a call after it), then a DROP PACKAGE BODY failed by a trigger, COMMIT; A and B call (SuperServer, `r7-…`, `r8-…`) | - | 20, 20, 20 | 20, 20, 20 |
| A new attachment after the drop (`g3-drop-reconnect.sql`) | unimplemented package | unimplemented package | unimplemented package |

- **firebird-qa:** `tests/functional/package/drop_body_routines_test.py` (new, FirebirdSQL/firebird-qa#79) fails on master and passes with this change, through SuperServer.
- **Full suite** through SuperServer, master `1e3faa8d16` against this change: on its own, `core_4155` failed (RECREATE PACKAGE BODY with a UDR routine gave "unimplemented package"), which traced to the cache keeping a mini-scanned routine version across DDL statements, a bug of its own on master (two ALTER FUNCTIONs in one transaction keep the first parameter list; an ALTER to UDR crashes), fixed in #9534. On top of that fix: no test fails only with the changes; 85 fail on master, 83 with them (`core_3323` timing, `core_4359` a leftover user).
- **Debug build:** every case above: the same results, no assertion.
- **Reviews:** four independent rounds. The first found the missing `oldVersion` call (measured, fixed). Rounds 2-4 were about a DROP PACKAGE BODY that fails, e.g. in an AFTER trigger: I tried taking the routines' new versions back in a catch, as `CreateAlterFunctionNode::execute` does, and backed it out, because `CacheElement::rollback` removes every uncommitted version of the transaction. It lost an earlier statement's change (measured: RECREATE PACKAGE BODY, then the failed drop, and every attachment ran the old body). This PR leaves the failure path as master has it. One narrow case remains, with #9443's change applied too: a trigger that calls the routine and then fails leaves the body-less version for the rest of that transaction (measured; the COMMIT gives the right body). Master does the same with the package's own version today ("newVersion: package ... is used by transaction" for another attachment until the transaction ends). ALTER FUNCTION's catch has the rollback problem on master; that's a separate issue, with its own fix to come. A packaged routine with an external engine whose plugin is missing may now fail the drop, as ALTER FUNCTION already can (not tested here).

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
