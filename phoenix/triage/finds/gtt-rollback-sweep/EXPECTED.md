# 9548 - expected before running (2027-01-01)

Reporter's steps, isql through SuperServer: S1 inserts 100,000 rows in a PRESERVE ROWS GTT and rolls back; S2 runs one empty transaction; gfix -sweep; S1 counts.

| Case | Expected on master and 5.0.4 (bug) | Correct |
|---|---|---|
| r1 count after rollback, before the sweep | 0 | 0 |
| r2 count after the sweep | 100000 | 0 |
| r3 same steps, 1,000 rows (undo log kept) | 0 | 0 |
| OIT after the sweep | above the rolled back transaction | - |
