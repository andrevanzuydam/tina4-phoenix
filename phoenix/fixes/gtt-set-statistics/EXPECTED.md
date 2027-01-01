# 9507 cases - expected before running (2027-01-01)

| Index | 5.0.4 | master today | master with the fix |
|---|---|---|---|
| IB (PRESERVE ROWS, 100,000 rows) | 0.00001000 | -1.00000000 (the bug) | 0.00001000 |
| DB (DELETE ROWS, same transaction) | -1.00000000 | -1.00000000 | -1.00000000 |
| EB (PRESERVE ROWS, empty) | -1.00000000 | -1.00000000 | -1.00000000 |
| PB (permanent) | 0.00001000 | 0.00001000 | 0.00001000 |

Plans: 5.0.4 `T INDEX (IB)`; master today `INDEX (IA, IB)`; with the fix `INDEX ("PUBLIC"."IB")`. Counts 1 and 1 everywhere.
