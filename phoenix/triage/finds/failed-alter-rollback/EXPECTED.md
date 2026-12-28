# Expected results, written before running the fix (2026-12-28)

The 6.0 rule: a transaction sees its own DDL; a failed statement undoes only itself.

| Case | Expected |
|---|---|
| t1 ALTER f (20), failed ALTER f, call between | 20 after the first ALTER, 20 in tx, 20 after COMMIT, 20 in a new attachment |
| t2 same, no call | 20, 20, 20 |
| t3 procedure | 20, 20, 20 |
| t4 table (ADD c2, failed ALTER TABLE) | c2 stored and read everywhere - fixed by #9518, not by this change |
| t5 failed ALTER of another function g | f 20 everywhere (control) |
| t6 RECREATE PACKAGE BODY (20), failed RECREATE | 20, 20, 20 |
| t7 ALTER 20, failed, ALTER 21 | 21, 21, 21 |
| t8 SuperServer, B attached throughout | B and A both 20 after A's COMMIT |
| t9 failed CREATE h, then CREATE h (5) | 5, 5, 5 |
| t10 failed ALTER only | 18, 18, 18 |

Master 1e3faa8d16: t1-t3, t6 and t8 give 18 after the COMMIT (t8: both attachments); t4 loses C2 (#9517).
5.0.4: 18 inside the transaction (no transactional cache), 20 after COMMIT.
