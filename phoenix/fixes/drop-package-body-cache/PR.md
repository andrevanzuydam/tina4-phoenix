# PR draft - NOT posted (waits for Andre)

**Title:** Fix #ISSUE - After DROP PACKAGE BODY the dropped functions and procedures still run
**From:** `andrevanzuydam/tina4-phoenix:fix/drop-package-body-cache` (`ab34aa695d`, one commit; the title changes to name the issue once it has a number) **into** `FirebirdSQL/firebird:master` (`1e3faa8d16`)

---

After DROP PACKAGE BODY and COMMIT, a package's functions and procedures keep running their dropped bodies, in every attachment, until the database is closed (#ISSUE). DROP PACKAGE BODY never asked the metadata cache for new versions of the routines it changes. This PR asks for one for each public function and procedure whose body it removes, as CREATE/ALTER FUNCTION does.

**Cause.** `DropPackageBodyNode::execute` (PackageNodes.epp) sets the BLR of each public routine to NULL with MODIFY. That posts `dfw_modify_function` / `dfw_modify_procedure`, whose phase 7 commits the routine's new cache version, but no new version was made: the package got one, its routines didn't. So the committed version with the old body stayed in the cache. It came with the metacache merge `cbc687dbe7`; its first parent `5a65d481da` raises "unimplemented package", as 5.0 does.

**Fix.** Call `MetadataCache::newVersion<Cached::Function>` / `<Cached::Procedure>` right after each MODIFY, the way met.epp does after posting the same deferred work. Private routines are dropped through `DropFunctionNode` / `DropProcedureNode`, which already handle the cache.

**Testing.** macOS arm64, embedded unless it says server. Scripts in [issues/9443/cases](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/triage/issues/9443/cases); the expected results were written in `EXPECTED.md` before running.

| Case | 5.0.4 | master | with this change |
|---|---|---|---|
| DROP PACKAGE BODY, COMMIT, call the function (`g-drop.sql`) | unimplemented package | 18 | unimplemented package |
| The same for an executable and a selectable procedure (`g2-drop-proc.sql`) | unimplemented package | 18, 18 | unimplemented package |
| Another attachment on a SuperServer, which ran the routines before the drop (`q-two-att.steps`) | - | 18, 18 | unimplemented package |
| DROP PACKAGE BODY, a call in the same transaction, ROLLBACK, calls (`m-drop-call-rollback-noauto.sql`) | 18; 18, 18 | 18; 18, 18 | unimplemented package; 18, 18 |
| A new body after the drop: committed between, and in one transaction (`p-drop-recreate`, `p2-…`) | 19 | 19 | 19 |
| A new attachment after the drop (`g3-drop-reconnect.sql`) | unimplemented package | unimplemented package | unimplemented package |

- **firebird-qa:** `tests/functional/package/drop_body_routines_test.py` (new, FirebirdSQL/firebird-qa#QAPR) fails on master and passes with this change, through SuperServer.
- **Full suite** through SuperServer, master `1e3faa8d16` against this change: FULLSUITE.
- **Debug build:** DEBUG.
- **Review:** REVIEW.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
