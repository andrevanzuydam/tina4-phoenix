# Answers to review round 10

Fix `0f0b29a248`.

| Finding | Test | Red on `fa3ba83920` | Answer |
|---|---|---|---|
| both: double keys by type | `reads-integer-text`, `reads-integer-decfloat-exact`, `reads-integer-numeric-6` now expect 1; `reads-integer-rounded` (101, the rows of 1 are needed) | 101 reads | As both proposed: SMALLINT/INTEGER segments carry their scale, and compress()'s idx_numeric branch rounds the key to the column's scale, and if that column value's double is the key, compares the value with it through `keyRounded()`. The type rule for SMALLINT/INTEGER is gone; only a DECFLOAT value on a DOUBLE/FLOAT column is still decided in the optimizer (any double can be a column value there). Green: test.py 122/122; sweep unchanged (268 corrected, 0 new mismatches); r10a's fuzz rerun on seeds 1, 7, 11 (7,500 pairs): 0 regressions, 385 fixed, 40 wrong on both, all overflow/long-text family. |
| r10a qa DOUBLE case | qa `gt_double_decfloat` | master | Added. |
| nits: duplicated block, name, sign type, navigational, wording | - | - | Kept as in earlier rounds; the double-key helper reuses `keyRounded()`. |
| siblings: DECFLOAT Infinity/overflow with traps off, DATE vs TIMESTAMP WITH TIME ZONE | - | measured by the reviewers on both builds | Separate; GATE other findings (overflow family for the first). |
| qa placeholders, `>=6.0`, NOTES build | - | - | Renamed when the issue is posted; the NOTES build is the one the qa run used. |
