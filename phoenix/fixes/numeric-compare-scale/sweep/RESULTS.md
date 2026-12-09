# Sweep results - nothing that works on master changes (two-table shapes)

`gen.py` writes 11,078 statements: every ordered pair of 15 types (SMALLINT, NUMERIC(4,2), NUMERIC(4,4), INTEGER, NUMERIC(9,2), NUMERIC(9,9), BIGINT, NUMERIC(18,2), NUMERIC(18,5), NUMERIC(18,18), NUMERIC(38,0), NUMERIC(38,10), DECFLOAT(16), DOUBLE, VARCHAR) holding their edge values, through nested loops with 8 operators, hash joins, IS NOT DISTINCT FROM, index lookups, LEFT and FULL joins, IN / EXISTS / NOT EXISTS / ANY / ALL / NOT IN subqueries, typed literals with and without an index, IN lists, BETWEEN, IIF / COALESCE / NULLIF / CASE / MAXVALUE / MINVALUE / DECODE, UNION and aggregates; plus issue 567's domain and a PSQL block. `run.sh <engine> <out>` runs it embedded with `set explain on` and `set sqlda_display on`; `python3 gen.py > sweep.sql; python3 compare.py sweep.sql master.out fix.out` compares statement by statement - result, explained plan, described types and error.

| Fix version | Same | Master overflow now answered | Other changes | Plan or type changes |
|---|---|---|---|---|
| `65c6bff6f0` (128-bit compare only) | 9,867 | 1,210 | 1 | 0 (plan lines only, `set plan`) |
| `a0eb7230a7` (+ key widening on any scale difference) | 9,406 | 1,671 | 1 | 0 (`set plan`) |
| `52caa5cb93` (64-bit sign rule, range-checked widening) | 9,406 | 1,671 | 1 | 0 among statements master runs |
| `518ddd30da` (+ INT128 branch; master `cfe5b4e429`) | 8,909 | 2,168 | 1 | 0 among statements master runs |
| `f12a6c2a7e` (split: compare only, INT64 and INT128; master `cfe5b4e429`) | 9,370 | 1,707 | 1 | 0 ([cmp](cmp-only-f12a6c2a7e.txt)) |

The one other change is `select * from t567`: the row is there because the issue's insert now works. Master fails 2,755 statements; the fix at `518ddd30da` fails 612 (INT128 hash keys, type derivation). The two-table shapes can't show what review r6 found: a three-way equi-join changes plan when the hash key is widened (see `../GATE-2026-12-09.md`).


Three-way joins: `gen3.py` (review r6b's 990 chains x 3 shapes = 2,970 statements over 11 types, `set explain on`), run with `run3.sh`. On the split `f12a6c2a7e` the output is byte-identical to master's ([cmp3](cmp3-only-f12a6c2a7e.txt)); the widened-key branch changed 88 of 330 inner chains.
