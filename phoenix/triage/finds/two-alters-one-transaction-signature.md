# Two ALTERs of a function in one transaction keep the first new signature (found 2026-12-27)

Found while testing #9443. Measured on master `1e3faa8d16`, embedded, `set autoddl off`, scripts in
`../issues/9443/cases/` (n-two-headers-noauto, n2-two-headers-reconnect-noauto, o-two-alters-standalone-noauto).

- `ALTER FUNCTION f(x, y)` then `ALTER FUNCTION f(x, y, z)` in one transaction: `f(1, 2, 3)` gives
  "Parameter mismatch ... wrong number of arguments" in the transaction and still after COMMIT.
- The same with two header-only ALTER PACKAGE statements.
- A new attachment sees the right signature. 5.0.4 gives 6 after the COMMIT (inside the
  transaction 5.0 doesn't match the function yet).

Cause: not traced yet. Theory (from the 9443 review): the second DDL reuses the transaction's
RELOAD entry without a rescan, so the parameters from the first ALTER stay.

Next after the DROP PACKAGE BODY fix.
