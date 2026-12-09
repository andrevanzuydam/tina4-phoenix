# Answers to review r5

Runs: [gate/test-master-r5.txt](gate/test-master-r5.txt) (master 23 pass, 44 fail, 8 known), [gate/test-fix-r5.txt](gate/test-fix-r5.txt) (fix 67 pass, 0 fail, 8 known). The known cases fail the same way on both builds except `group-by-having-ORDER` (I2).

| # | Answer |
|---|---|
| I1 | **Listed, not fixed.** Four new known cases (`update-alias-ORDER`, `delete-alias-ORDER`, `prepare-quoted-COUNT`, `gdml-quoted-context-ORDER`), failing identically on master and the fix. Each is a separate "is this name free" check; widening the patch to all of them is a second change, named in the PR. |
| I2 | Stated in `test.sh` and the PR. |
| I3 | Added `quoted-alias-subquery-MAX`, `order-by-quoted-COUNT`, `in-list-literals`, `introducer-literal-USER`, `case-literals` (all red on master), `cchar-comma-in-for`, and controls `quoted-procedure-SUM`, `quoted-generator-COUNT`. A procedure named `"SELECT"` beside a column `"SELECT"` breaks the INSERT column list on the fix - the name-collision problem again, and master fails that statement on the keyword anyway - so the control procedure is `"SUM"`. |
| I4 | Kept: the DSN is built exactly as `fp_helpers.svc_mngr` builds its own, so it behaves like the suite's existing tests in every configuration. The file name follows how CORE tickets are kept (`core_0461_test.py`); the qa PR says so. |
| I5 | Done in `006d9341c6`: "(GitHub #791)" and "relation, procedure, cursor or context". Comment only; gpre builds byte-identical. |
| I6 | Kept, as in r4 H3. |
