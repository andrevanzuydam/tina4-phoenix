# Answers to review round 2

Fix `5c2aad5436`: the condition is now decided per key type (`Retrieval::matchBoolean`). Every case went into `test.py` first, red on `b85c78d745` or on master, then green.

| Finding | Test | Red on | Answer |
|---|---|---|---|
| r2a-1 / r2b-1 the bound is included where the key can't round | `reads-integer-double`, `reads-integer-scaled`, `reads-bigint-scaled` (index reads, 101 rows equal to the bound; `reads-numeric-exact` the control) | `b85c78d745` (101 reads), master 1 | Per key type. INT64/INT128 keys: a value that isn't exact, or an exact value finer than a nonzero column scale (a scale-0 column keys an exact value at its own scale). Double keys (SMALLINT, INTEGER, NUMERIC(<=9,x)): text, DECFLOAT, or an INT64/INT128 value finer than the column. Green, 1 read each. |
| r2b-1 option (b), exact values checked in compress() | - | - | Not taken: an exact value finer than a NUMERIC(18,x) column (`v < 1.000`, a NUMERIC(18,4) variable against NUMERIC(18,2)) still reads the duplicates of the bound key, and the PR says so. A run-time check per key is what round 1 moved away from. |
| r2a-2 DOUBLE/FLOAT column with a DECFLOAT value | `double-decfloat-lt`, `double-decfloat-gt`; sweep now has DOUBLE PRECISION and FLOAT tables | master and `b85c78d745` | Included: DECFLOAT value on a `dtype_double`/`dtype_real` column. Green; sweep's 2 DOUBLE mismatches on master gone. |
| r2a-3 text to double rounds past the stored value on INTEGER | - | measured on master: `cast('0.9999999999999999999999' as double precision) - 1` = 2.2e-16, `it where v >= '0.99..'` 0 against natural 1 | Separate, older conversion bug (inclusion can't help); in the GATE file's other findings. The commit message for `5c2aad5436` no longer claims text on INTEGER. |
| r2a-4 / r2b-3 the sweep's 8 remaining mismatches | - | - | The int64-key-edge bug; gen.py's docstring says so. The new FLOAT tables add 34 more, also identical on master (equality included: float column against a double key) - docstring too. |
| r2a-5 / r2b-5 comment and style | - | - | Rewritten: says why including is safe, names scaled and double keys, under 90 columns, `if (excludeBound)` first. |
| r2a-6 / r2b-6 qa test | `lt_padded_string` moved out of the controls; `gt_value_left`, `gt_int128`, `lt_filtered`, `gt_filtered` added | | |
| r2a-7 / r2b-2 tests | `value-left`, `value-left-desc`, `psql-double`, `psql-numeric`, `psql-varchar`, `or-ranges`, `join-numeric`, `bound-filtered-*` | master for all but `bound-filtered-*` | Green. DECFLOAT round modes left out: the bound inclusion doesn't depend on the value. |
