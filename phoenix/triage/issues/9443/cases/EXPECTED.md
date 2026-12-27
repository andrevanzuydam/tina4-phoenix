# 9443 cases - expected results, written before running (2026-12-27)

Cause (read in source, debugger): ALTER PACKAGE re-runs CREATE/ALTER FUNCTION in two passes. The new
cache version gets its quick scan (MINISCAN) between the passes, while the old BLR is still in the
row, so it is marked "reload" with no formats. The second pass then clears the BLR, and reload()
answers REPEAT for ever on a NULL BLR: callers get the half-built version.

| case | what | expected (5.0 behaviour) | master today (theory) |
|---|---|---|---|
| a-func | the issue: header-only ALTER PACKAGE, then call the function | 2F000 Cannot execute function "F_N" of the unimplemented package | crash |
| b-proc | same with a packaged executable procedure, EXECUTE PROCEDURE | 2F000 Cannot execute procedure ... unimplemented package | crash or wrong error (same reload code) |
| c-sel | selectable packaged procedure in FROM after header ALTER | 2F000 unimplemented package | same as b |
| d-body | header ALTER, commit, then CREATE PACKAGE BODY returning 19, call | 19 | 19 if the body reload works |
| e-sig | header ALTER adds a parameter; call with the new argument count | 2F000 unimplemented package (not an argument-count error) | crash |
| f-notx | header ALTER and the call in one transaction, no commit | 2F000 unimplemented package | crash |
| g-drop | DROP PACKAGE BODY (not ALTER), then call | 2F000 unimplemented package (works per reporter) | 2F000 |

## Edge cases (expected written before running, 2026-12-27)

| case | what | expected |
|---|---|---|
| h-body-same-tx | header ALTER and a new body in one transaction, call, commit, call | 19 then 19 |
| i-body-nocommit | header ALTER committed, new body not committed, call | 19 |
| k-param | header ALTER adds parameter y; call; new body x+y; call | 2 (before), 2F000 unimplemented, then 3 |
| l-rollback | header ALTER rolled back, then call | 18 |
| l2-call-then-rollback | header ALTER, call in the same transaction, rollback, call | 2F000 unimplemented, then 18 |

Correction (measured): isql commits each DDL by itself (autoddl on), so f, h, i, l and l2 above never
shared a transaction. The *-noauto.sql copies run with `set autoddl off`; their expected results are
the same as in the table (f: 2F000; h: 19, 19; i: 19; l: 18; l2: 2F000 then 18).

## Review round 1 cases (expected written before running, 2026-12-27)

| case | what | expected |
|---|---|---|
| m-drop-call-rollback-noauto | DROP PACKAGE BODY, call in the same transaction, ROLLBACK, call function and procedure | 2F000 unimplemented, then 18 and 18 |
| n-two-headers-noauto | two header ALTERs changing the signature in one transaction, call, COMMIT, call | 2F000 unimplemented twice, no crash |
| o-two-alters-standalone-noauto | two ALTER FUNCTION (PSQL) changing the signature in one transaction, call, COMMIT, call | 6 and 6 |
| n2-two-headers-reconnect-noauto | n, then a new attachment calls f_n(1, 2) | 2F000 unimplemented |

## DROP PACKAGE BODY fix (fix/drop-package-body-cache), expected written before running

| case | expected with the fix |
|---|---|
| g-drop | 2F000 unimplemented function |
| g2-drop-proc | 2F000 for EXECUTE PROCEDURE and for the selectable one |
| g3-drop-reconnect | 2F000 (as master) |
| m-drop-call-rollback-noauto | 2F000 in the transaction, then 18 and 18 after ROLLBACK |
| p-drop-recreate | drop body, commit, new body 19: 19, 19, 19 |
| p2-drop-recreate-same-tx-noauto | drop and new body in one transaction: 19, then 19 |
| d-body, b-proc, c-sel | as before (19s; 2F000) |

## Review round 2 cases, DROP PACKAGE BODY (expected written before running, 2026-12-27)

| case | what | expected |
|---|---|---|
| r1_never_loaded.py | routines never loaded in the shared cache; A drops the body, B calls before and after A's COMMIT (SuperServer) | 18, 18; then 2F000, 2F000 |
| r2-trigger-fails-noauto | an AFTER DROP PACKAGE BODY trigger raises, so the drop fails; calls in the same transaction, COMMIT, call | 18, 18; then 18 |
| r3-drop-call-create-noauto | drop body, call, new body 19, call, COMMIT, call function and procedure | 2F000, 19; then 19, 19 |
| r5-trigger-calls-then-fails-noauto | the AFTER DROP PACKAGE BODY trigger calls pk_d.f_n() and then raises; call in the transaction, COMMIT, call | trigger error; 18; then 18 |
| r6-busy-two-att.steps | A: failed drop whose trigger called the function, transaction open; B: RECREATE PACKAGE BODY 19, COMMIT, call; A commits, calls | B 19, A 19 |
| r5 on a build with both fixes (9443 + DROP PACKAGE BODY) | same as above: trigger error; 18; then 18 (theory says: unimplemented in the transaction) |
| r7-earlier-version-kept.steps | RECREATE PACKAGE BODY 20, then a DROP PACKAGE BODY that a trigger fails, COMMIT; A and B call (SuperServer) | 20, 20, 20 |
| r8-earlier-ready-version-kept.steps | as r7 with a call after the RECREATE (fully scanned version) | 20 everywhere; review round 4 theory for v4: 18 |
