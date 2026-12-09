# Answers to review round 7

Fix `b19f853143`. Upstream master merged again before it (still `52d10d4ff8`, nothing to merge).

| Finding | Test | Red on `2b51b15acf` | Answer |
|---|---|---|---|
| r7b-2 the wide test is wider than rounding needs | `reads-integer-numeric` (NUMERIC(18,2)), `reads-integer-numeric-5` (18,5) now 1 read; `reads-integer-numeric-6` (18,6) and `reads-integer-decfloat-exact` pin 101 | 101 reads for (18,2) and (18,5) | A double holds any 15 digits, a SMALLINT/INTEGER column value has at most 10: a BIGINT or INT128 value at most 5 places finer than the column can't round onto another column value's key. Condition `valueDesc.dsc_scale < matchDesc.dsc_scale - 5`. `integer-finer` (17 places), `integer-max-finer` (10), `n92-finer-*` (20) stay green. |
| r7a-1 / r7b-1 why two mechanisms | - | - | The comment now gives the real reason (r7a's 0.10 example) and that compress() has no column scale for double keys; PR.md says the same and names the cost. |
| r7a-2 out-of-scope overflow on NUMERIC(18,x) with long text | - | measured by r7a on both builds | PR.md's "Not covered" widened; it's the int64-key-edge family (MIN/MAX clamp). |
| r7a-3 qa read-count guard | qa `IDX_READS` (`rd where v < 1.00`, 101 rows: 1 read) | - (1 on master too: a guard against "always include") | Added at the end of the qa script. |
| r7a-4 / r7b-5 IN-list comment | - | - | Narrowed to rounding and names the invariant: a list clears the exclusion, so an excluded bound ends in the range segment after it. |
| r7a-5 / r7b-3 navigational scans | - | - | Left: one comparison per scan open, and keeping `BTR_make_bounds` the same for both callers keeps the change small. |
| r7a-6 / r7b-4 style | - | - | The sign is an `int`; the ternary reads `(flag) ? (desc ? -1 : 1) : 0`. The default argument stays on `BTR_make_key` so the list iterator's call doesn't change. |
| r7b-7 tests | `pk-double`, `pk-double-lt`, `sort-over-bitmap` | master (`pk-double` 0, `sort-over-bitmap` no row) | Green. SMALLINT stays in the sweep (`smla`/`smld`). |
