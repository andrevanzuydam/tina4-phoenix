# PR - posted 2026-12-27 as FirebirdSQL/firebird#9530

**Title:** Fix #9443 - Error when calling a function from a package after executing ALTER PACKAGE
**From:** `andrevanzuydam/tina4-phoenix:fix/unimplemented-packaged-function` (`80bca0ec88`, one commit) **into** `FirebirdSQL/firebird:master` (`1e3faa8d16`)

---

After a header-only ALTER PACKAGE, calling one of the package's functions crashes the server (#9443); 5.0 raises "Cannot execute function ... of the unimplemented package". The function's new cache version is left half built, waiting for a reload that never finishes. This PR has that reload finish it as declared but not implemented, the way the first scan does for a function without a body.

**Cause.** ALTER PACKAGE runs CREATE/ALTER FUNCTION for each declared function in two passes (DdlNodes.epp, `CreateAlterFunctionNode::execute`). Between them it makes the new cache version and gets it with `NOCOMMIT | MINISCAN`. The first pass leaves the old body's RDB$FUNCTION_BLR in place, so `Function::scan` takes its BLR branch, sets `flReload` and builds no message formats. The second pass then clears the BLR. `Function::reload` returned REPEAT whenever the BLR was NULL, so the version stayed in RELOAD state for good and was handed out as it was: `UdfCallNode::pass2` reads its NULL output format. Measured under a debug build: at the crash the version has `implemented = false`, `defined = true`, `flReload = true` and both formats NULL. It came with the metacache merge `cbc687dbe7`; its first parent `5a65d481da` gives the 5.0 error.

**Fix.** In `Function::reload`, a NULL BLR with no engine or entry point means the body is gone, not that it isn't written yet. The version gets its input and output formats from its parameters, stays not implemented, clears `flReload` and returns COMPLETE. A call then raises `isc_func_pack_not_implemented` again. While compiling, and for external functions, reload still returns REPEAT as before.

Procedures don't crash here: `ProcedureScan` and EXECUTE PROCEDURE check `isImplemented()` before they touch the formats (measured: the right error on master). `jrd_prc::reload` has the same NULL-BLR REPEAT, and this PR leaves it alone.

**Testing.** macOS arm64, embedded unless it says server. Scripts in [issues/9443/cases](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/triage/issues/9443/cases); the expected results were written in `EXPECTED.md` before running.

| Case | 5.0.4 | master | with this change |
|---|---|---|---|
| The issue's script (`a-func.sql`) | unimplemented package | crash | unimplemented package |
| The header changes the function's parameters, then a call with the new ones (`e-sig.sql`) | unimplemented package | crash | unimplemented package |
| Header ALTER and the call in one transaction (`f-notx-noauto.sql`) | 18 (the old body until COMMIT) | crash | unimplemented package |
| Header ALTER adds a parameter, call, new body, call (`k-param.sql`) | unimplemented package, then 3 | crash | unimplemented package, then 3 |
| A new body after the header ALTER: committed, and in the same transaction (`d-body`, `h-…`, `i-…`) | 19 | 19 | 19 |
| Header ALTER rolled back; called first, then rolled back (`l-…`, `l2-…`) | 18; 18 then 18 | 18; crash | 18; unimplemented package then 18 |
| Packaged procedures, executable and selectable (`b-proc`, `c-sel`) | unimplemented package | unimplemented package | unimplemented package |

Inside one transaction master already sees its own uncommitted DDL, where 5.0 kept the old body until COMMIT. That difference comes with the 6.0 cache, not with this change.

- **firebird-qa:** `tests/bugs/gh_9443_test.py` (new, FirebirdSQL/firebird-qa#77) crashes the master server and passes with this change, through SuperServer.
- **Full suite** through SuperServer, master `1e3faa8d16` against this change (`80bca0ec88`): 85 fail on each. One fails only with the change, `core_5771`, which compares firebird.log before and after a restore and read a line half written; it passes three runs out of three on its own. `core_4359` fails only on master (a user left behind by an earlier test).
- **Debug build:** every case above: the same results, no assertion.
- **Review:** an independent round confirmed the cause and the fix and found no defect. Two of its questions became cases: a DROP PACKAGE BODY, call and ROLLBACK (no stale version left), and two header ALTERs in one transaction, which on master and with this change keep the first new signature ("wrong number of arguments") until a new attachment; that is a separate gap, not touched here.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
