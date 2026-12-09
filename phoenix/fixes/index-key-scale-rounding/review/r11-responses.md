# Answers to review round 11

Fix `3ff13169bc`.

| Finding | Test | Red on `0f0b29a248` | Answer |
|---|---|---|---|
| both-1 DOUBLE/FLOAT columns | `reads-double-decfloat-exact`, `reads-double-exact-finer` (1 read); `reads-double-decfloat-rounded` (101, needed) | 101 reads | `irb_scale` marks DOUBLE and FLOAT segments with `IRB_SCALE_APPROX` (1 - a column scale is never positive). compress() checks a DECFLOAT value against such a key through `keyRounded()` (the key is the column value) and leaves other values alone (compared as doubles); `doubleKeyRounded()` only runs for exact columns. The optimizer rule is gone, so the whole decision is in compress(). Green; `double-decfloat-lt/gt` stay green. |
| tests: SMALLINT | `reads-smallint-text` (1), `reads-smallint-rounded` (101), `smallint-finer` | master (`smallint-finer` 1, `reads-smallint-rounded` 1) | Green. |
| qa IN list | qa `lt_in_list` | master | Added. |
| stale comments | - | - | `irb_scale` and `IndexScratchSegment::scale` now say "scale of a numeric segment's column". |
| guard/catch copies, `int roundSign`, navigational, makeKeys wording, run-time vs prepare-time | - | - | Kept, as in rounds 7-10; PR.md argues run-time with the reads tests. |
| dialect-1 NUMERIC(15,2) | - | - | Stored as DOUBLE PRECISION in dialect 1, so its matchDesc is `dtype_double` and it takes the DOUBLE path (key = column value). Not measured: dialect 1 is out of the qa and test scope here. |
| Siblings | - | measured by the reviewers on both builds | GATE other findings. |
