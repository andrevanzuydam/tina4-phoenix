# Answers to review round 9

Fix `fa3ba83920`.

| Finding | Test | Red on master | Answer |
|---|---|---|---|
| r9a-1 text on INT128 only through variables | `psql-text-int128`, `psql-text-int128-desc`, `psql-text-int128-0` | yes (0) | Green; gen.py's docstring says where a string literal stays text. |
| r9b-8 / r9a-7 tests | `text-exponent`, `text-signed`, `text-utf8`, `text-octets`, `float-value`, `int128-double`, `traps-all-text`, `exists-two-sided`; `decfloat-infinity`, `decfloat-minus-infinity` (controls) | all but the two controls | Green. |
| r9b-1 / r9a-2 widen the skip | - | - | `!(desc->isExact() && desc->dsc_scale >= scale)`: an exact value no finer than the key converts exactly; one that overflows already set `forceInclude` in the catch above. |
| r9b-6 BTR_make_key description | - | - | Names `forceInclude` and the sign. |
| r9a-6 / r9b-7 comments | - | - | The makeKeys and Retrieval wording as suggested. |
| r9b-5 / r8b-6 `case` indentation | - | - | Kept level with the switch, as the dtype switch next to it (r8b asked for that one; the blrOp switch indents). |
| r9a-3 SMALLINT 10 places | - | - | Left at 5 for both: one rule, and only extra reads at stake. |
| r9b-4 `isc_arith_except` in the catch | - | - | Kept: the comparison rescales to the finer scale, which can overflow at the INT64/INT128 edge; it keeps master's answer there. |
| r9b-2 navigational | - | - | As r7: one comparison per scan open. |
| r9a-4 / r9b-3 two mechanisms | - | - | In PR.md. |
| r9b-8 qa `>=6.0` | - | - | The plan text has the schema; a 5.0 backport is the maintainers' call, and PR.md says 5.0.4 is affected. |
