# Brief: a sweep makes a rolled back GTT transaction's rows committed (issue 9548)

**Status 2027-01-01:** brief only, no code. A design question for the maintainers: which of the fixes below.

## The issue

- [#9548](https://github.com/FirebirdSQL/firebird/issues/9548) (tomaszdubiel18, 2026-12-30): a connection changes many rows of a GTT with ON COMMIT PRESERVE ROWS and rolls back. After a sweep, the rows of that rolled back transaction count as committed. An INSERT comes back, a DELETE loses the committed rows, an UPDATE keeps the new values. A permanent table is fine.
- **Measured 2027-01-01**, isql through SuperServer, macOS arm64 ([run.sh](../triage/finds/gtt-rollback-sweep/run.sh), [expected](../triage/finds/gtt-rollback-sweep/EXPECTED.md)):
  - master `e93472a054`: 0 rows after the rollback, **100000 after the sweep**; with 1,000 rows, 0 after it ([red-master.out](../triage/finds/gtt-rollback-sweep/red-master.out)).
  - 5.0.4: 0, then **100000** ([red-504.out](../triage/finds/gtt-rollback-sweep/red-504.out)).
- The reporter saw it on 3.0, 4.0, 5.0 and 6.0, so it's not a regression. It's **silent data loss**, so it ranks high on impact.

## Cause (read in source, master tra.cpp and vio.cpp)

- A rollback whose undo log was dropped (too big, or NO AUTO UNDO) leaves the record versions and marks the transaction dead.
- `VIO_sweep` skips every temporary table (`relation->isTemporary()`). It has no way to reach them anyway, because a PRESERVE ROWS GTT's rows live in each attachment's own instance.
- `TRA_sweep` then takes it as given that "no record versions belonging to dead transactions remain anymore" and moves the OIT past the dead transaction.
- Below the OIT, `TRA_snapshot_state` calls a transaction committed, so the owner now reads the dead versions as committed.

## Possible solutions (theory)

1. **Back out at rollback.** When a transaction that wrote to a PRESERVE ROWS GTT instance loses its undo log, the rollback backs out its versions in the attachment's own instances before it marks the transaction dead. Only this attachment can see those rows, so no one else has to wait. The cost is a scan of the GTT instances the transaction wrote to.
2. **Remember the attachment's dead transactions.** The attachment keeps the numbers of its dead transactions that wrote to its GTT instances, and visibility for a record in those instances checks that list before the OIT rule. It's cheap, but it adds a check to every GTT record read.
3. **Hold the OIT.** Don't let the OIT pass a dead transaction that wrote to a GTT instance while its attachment lives. That needs shared state (the TIP or a lock), and long-lived connections would hold the OIT back.

1 looks like the smallest change that keeps the OIT rule true. The reporter's "no step 3" row, 0 rows only in 6.0 Super, says the OIT moves differently there. That needs a look before any fix.

## Plan

- Ask on the issue which direction hvlad or dyemanov would take, with the measured repro.
- Tests first: the reporter's three (INSERT, DELETE, UPDATE rolled back), the same with NO AUTO UNDO and 1,000 rows, a DELETE ROWS GTT (0, fine today), and the automatic-sweep variant. A qa test on the reporter's steps.
