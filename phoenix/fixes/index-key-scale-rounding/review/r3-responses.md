# Answers to review round 3

Fix `1807bb8b83`: scaled keys (INT64, INT128) decide at run time again, double keys stay at prepare. Every case went into `test.py` first, red on `5c2aad5436` or on master, then green.

| Finding | Test | Red on | Answer |
|---|---|---|---|
| r3a-1 / r3b-1 inclusion by type, not by rounding | `reads-numeric-finer`, `reads-numeric-text`, `reads-numeric-double`, `reads-bigint-text`, `reads-bigint-double`, `reads-bigint-decfloat` (101 keys equal to the bound) | `5c2aad5436` (101 reads), master 1 | As both suggested: `compress()` compares the value with its key, as a value of the column's type and scale, through `MOV_compare` - the comparison the boolean makes on every row - and sets `forceInclude` when they differ, next to the overflow case that already does. Green, 1 read each. Round 1's problems came from converting through DECFLOAT; `MOV_compare` is what the natural plan runs, and `char-eq`, `blank-string-lt`, `bigint-pk-blank`, the CHAR/VARCHAR joins and both DECFLOAT-traps cases stay green. If the comparison itself fails, the key is included and the boolean raises it on the rows, as the natural plan would. |
| r1 cost: equality lookups paid for the check | - | - | `BTR_make_bounds` passes `forceInclude` only for a bound that excludes its key (the flags only ever clear exclude bits), so equality, BETWEEN and inclusive bounds don't run it. |
| double keys | `reads-integer-text` pins the cost that stays | - | SMALLINT, INTEGER, NUMERIC(<=9,x) and DOUBLE/FLOAT keys can't be told from the value after the conversion (a comparison goes through the same double), so the narrow prepare-time rule from round 2 stays for them: text, DECFLOAT, and INT64/INT128 values finer than the column; DECFLOAT on DOUBLE/FLOAT. |
| r3a-2 / r3b-2 comments; r3b-3 line length | - | - | Rewritten; the long condition is wrapped. |
| r3a-3 qa test placeholders, 5.0 | - | - | `gh_NNNN` stays until the issue is posted (issue first, then the test is renamed). The PR says the bug is older than 6.0; the qa test is `>=6.0` for the plan text. |
| r3b-4 PR text names the double-keyed and DOUBLE/DECFLOAT cases | - | - | In PR.md and ISSUE.md. |
| r3b-5 tests | `limit-gt`, `limit-lt`, `partial-two-bounds`, `iif-value`, `coalesce-value`, `arith-value`, `subquery-varchar`, `subquery-numeric` | master | Green. |
| r3a-5c long numeric strings to double; r3b-6 DECFLOAT(16) columns | - | measured by the reviewers, both builds | Separate, older bugs - rounding on the conversion or compare side, where including a bound can't help. In the GATE file's other findings. |
| r3a-7 qa test relies on the optimizer picking the index | - | - | Each query asserts its plan, so a cost-model change shows as a plan diff, not a silent pass. |
