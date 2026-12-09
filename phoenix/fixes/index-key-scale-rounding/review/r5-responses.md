# Answers to review round 5

Fix `9218f9329a`. New cases in `test.py` first; the ones red on `1039c7281e` turned green.

| Finding | Test | Red on | Answer |
|---|---|---|---|
| r5b-1 hex text | `hex-text-gt`, `hex-text-lt` (empty tables) | `1039c7281e` (SQLSTATE 22018), master 0 | `isc_convert_error` joins the codes that keep the bound as it was. Green. |
| r5a-1 / r5b-2 "issue 567" in the header | - | - | Says it in words: comparing at the value's finer scale can overflow, and the conversion takes text the comparison refuses. |
| r5a-2 / r5b-2 Retrieval comment | - | - | Rewritten around digits: a SMALLINT/INTEGER value has at most 10, a double is compared as a double, a wider value no finer than the column is only rounded far beyond the column's values. |
| r5a-3 test names and double-key counts | `exact-bound-*` (renamed), `double-key-text-filtered`, `double-key-decfloat-filtered` | - (pass on both: master excludes, the fix includes and the boolean drops) | Docstring names both key kinds. |
| r5a-4 / r5b tests | `min-max`, `exists-correlated`, `self-join`, `in-list-first-segment`, `in-list-later-item`, `decfloat-round-ceiling`, `n92-decfloat`; qa `gt_numeric92_decfloat` | master (all but `exists-correlated`, which master gets right with this data) | Green. |
| r5a-5 / r5b-3 design | - | - | Kept: the double-key cost is pinned by `reads-integer-*` and named in PR.md; r4a showed a round trip can't tell those values apart. Passing the side into compress() keeps the decision in one call, next to the overflow case that already sets `forceInclude` there. |
| r5a-6 naming | - | - | `descendingIndex`. |
| r5a-7 the repeated catch | - | - | Left as three local blocks: each keeps a different fallback (MIN/MAX key, MIN/MAX key, keep the bound). |
| r5a-8 placeholders | - | - | Renamed when the issue is posted. |
| Siblings | - | measured by the reviewers on both builds | NUMERIC(38,0) with `'1e400'` goes with int64-key-edge; FLOAT values on INTEGER with the FLOAT family. GATE other findings. |
