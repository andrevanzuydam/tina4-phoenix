# 9536 - expected before running (2027-01-01)

Reporter's claim (3.0.14, 4.0.7, 5.0.5, 6.0.0.2625): without the index the comparison ignores case, with it only the same case matches.

| Case | Expected 5.0.4 and master (bug) | Expected if fixed |
|---|---|---|
| c1 join, no index | anna/Anna, anna/anna, BOB/Bob | same |
| c2 literal, no index | 2 | 2 |
| c3 join, index | anna/anna, BOB/null | as c1 |
| c4 literal, index | 1 | 2 |
| c5 inner join (count) | 2 via index (theory) | 3 |
| c6 left after the DELETE | anna | anna, BOB |

## Measured 2027-01-01 (5.0.4 and master e93472a054, embedded)

Every case as the reporter says, on both. c5 gave 1, not my guessed 2: through the index only anna/anna matches (BOB/Bob doesn't either). c2/c4 first failed with "UNICODE_CI for CHARACTER SET NONE" because the literal had the connection charset; `_utf8` fixed the script, not the engine.
