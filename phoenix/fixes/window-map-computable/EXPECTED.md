# 9505 cases - expected before running (2027-01-01)

| Case | 5.0.4 | master today | master with the fix |
|---|---|---|---|
| c1 window PARTITION BY | PLAN HASH, 1000 | PLAN JOIN, 1000 (the bug) | PLAN HASH, 1000 |
| c2 window, no PARTITION BY | PLAN HASH, 1000 | PLAN HASH, 1000 | PLAN HASH, 1000 |
| c3 GROUP BY + SUM | PLAN HASH, 10 | theory: PLAN JOIN, 10 | PLAN HASH, 10 |
| c4 LATERAL window over o.id | 1000, s4 = 1001000 | 1000, 1001000 | 1000, 1001000 |
| c5 LATERAL aggregate over o.k | 1000, s5 = 50500000 | 1000, 50500000 | 1000, 50500000 |

c4: for each o, i is the one row with id = o.id, max over its partition is o.id, r = 2*o.id; sum = 2 * 500500 = 1001000.
c5: for each o, sum over the 100 rows with k = o.k of (i.id + o.k); summed over all o: each k group (100 outer rows) gets 100 * (sum of ids in group + 100k). Sum of all ids = 500500, so total = 100 * 500500 + 100 * 100 * (sum over o of k)/... worked out: sum_o [S_k + 100*k] where S_k = sum of ids with that k; = 100 * sum_k S_k + 100 * sum_o k = 100*500500 + 100*4500 = 50050000 + 450000 = 50500000.
5.0.4 may refuse or error on c4/c5 if LATERAL with windows was broken there (8628); if so that row is "error" on 5.0.4 and the master columns stand.

Added before the fix build ran: c6, LATERAL whose only outer reference is in PARTITION BY (i.k + o.k).
For each o: 100 rows i with i.k = o.k, all in one partition, count = 100, r = 100 + o.id; 100 rows per o,
so c6 = 100,000 and s6 = 100 * (100 * 1000 + 500500) = 60,050,000. Expected the same on 5.0.4, master and the fix, no error.
