# Review r2 - `fix/numeric-compare-scale` `a0eb7230a7` (issue 567)

Two fresh reviewers (r2a, r2b), same inputs: the issue, the net diff, `test.py`, the firebird-qa test, and both engines (master `991799369b`, fix `a0eb7230a7`) to measure on. The diff they saw is r1 answered: 128-bit compare for any scale difference, plus a widened hash-join key (short to long, long to int64, int64 to INT128) whenever the scales differ.

**Verdicts:** r2a merge after fixes, r2b merge after fixes. Both measured: no statement that works on master changes result, plan line, described type or error. Every difference was "numeric value is out of range" on master turning into an answer.

## Findings and answers

| # | Finding | From | Answer |
|---|---|---|---|
| S1 | Every mixed-scale comparison now goes through `CVT_get_int128`: +7 to +15% on a 2M-row scan (`b < 1.5`, `n5 < n`). INTEGER never needs 128 bits. Keep 64 bits and let the sign decide when the rescaled value doesn't fit - exact, and costs nothing in the common case. | r2a, r2b | **Fixed** (`52caa5cb93`): `cmp_rescaled_int64` rescales the value with fewer decimal places in 64 bits; past the range it returns that value's sign. Measured, median CPU of 6 runs, master vs fix: bigint vs scaled -1%, `n5 < n` -2%, integer vs scaled -2%, same-scale control +2% (noise). |
| S2 | The hash-join key widens even when nothing can overflow, so `set explain on` shows a longer key for joins that work on master: INTEGER = NUMERIC(18,4) 8 to 16 bytes. The comment's "same way as CVT2_compare" was wrong too. | r2a, r2b | **Fixed** (`52caa5cb93`), test first: `key-integer-vs-18-4` and `key-smallint-vs-9-2` red on `a0eb7230a7` ([red](red-2026-12-09-r2-a0eb7230a7.txt)), green now. `rescale_fits` widens only when the rescaled operand's type range can overflow the common type. Where it can, widening is the fix: SMALLINT 32767 doesn't fit NUMERIC(4,1), so that key goes from 2 to 4 bytes (`key-smallint-vs-4-1`). Cost, measured: NUMERIC(18,5) = NUMERIC(18,2) hash join, 2M x 1,000 rows, +19% (0.42 s to 0.50 s) for the 16-byte key - the 8-byte one can't hold the rescaled value. |
| S3 | The firebird-qa test relies on the optimizer picking a hash join for tiny tables. | r2b | **Fixed**: `plan hash (...)` on both equi-joins in `core_0236_test.py`. |
| S4 | INT128 has the same root cause (`numeric(38,0) > 0.15` with 1e37). | r2a (separate issue), r2b (say so) | **Not covered**, named in the PR. `Int128` comes in two implementations (Abseil, ttmath) and the sign rule needs its own helper there; the INT128 hash key can't be widened at all. Kept as information in `test.py` (`NOT_COVERED`), not as a pass/fail control - r2a pointed out a control that pins a bug goes red when it's fixed. |
| S5 | The issue title asks for a DDL check; the fix makes the comparison exact instead. The PR has to say so first. | r2b (r2a as nit) | **PR text**: first paragraph says no DDL check is added and why. |
| N | `make*()` cleared sub_type and flags; comment wording; duplicated INT128 block; fork branch named in qa NOTES. | r2a, r2b | **Fixed**: widened in place (dtype and length only); comments reworded; the 128-bit block is gone; NOTES give only the builds. |
| T | Tests missing: NULL keys, numeric vs string, bigint MIN/MAX against scaled, PSQL, table CHECK, partial index, pinned hash plan, explain key length. | r2a, r2b | **Added** to `test.py` (42 cases now); master 7 pass / 35 fail, fix 42/42 ([red](red-2026-12-09-991799369b.txt), [green](green-2026-12-09-r2.txt)). |

Separate, not this PR (both reviewers, same on both engines): result-type derivation picks NUMERIC(18,5) for a mix of (18,2) and (18,5), so `coalesce`, `case`, `union`, `maxvalue` of 99999999999999.99 still overflow. That's the common-type rules, not a comparison.
