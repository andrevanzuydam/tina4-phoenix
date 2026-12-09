# Answers to review round 13

Fix `14fba59f77`.

| Finding | Test | Red on master | Answer |
|---|---|---|---|
| exception per lookup out of range | measured: 300k lookups with a 31-digit NUMERIC(38,2) variable on INTEGER, 0.21 s on the fix (r13b measured 17.7 s on `256bd06b10`), master 0.20 s | - | A key over 10 digits at the column's scale returns at once, before `MOV_get_int64`. |
| OR copy loses the segment scale (equality) | `or-equality-text`, `or-equality-double` | yes (1, natural 2) | Kept - the double-key marker needs it too - and named in PR.md as the second thing the change fixes, with the repro. |
| LEFT JOIN, underflow under traps, binary literal | `left-join-two-sided`, `left-join-upper`, `traps-underflow`, `binary-literal` | yes | Green, test.py 140/140. |
| `IRB_SCALE_APPROX` naming, assert | - | - | `irb_scale_approx`, and `fb_assert(matchScale != irb_scale_approx)` in the INT64 and INT128 branches. |
| doubleKeyRounded header, test.py r7 comment | - | - | Reworded. |
| prepare-time alternative | - | - | PR.md: the reads numbers and the timings. |
| dialect 1, ODS 13.0 idx_decimal | - | - | Dialect 1 NUMERIC(15,2) is a DOUBLE column, measured right by r13b; ODS 13.0 is in the GATE file's other findings. |
| navigational, prototype order, `int roundSign`, qa | - | - | As before. |
