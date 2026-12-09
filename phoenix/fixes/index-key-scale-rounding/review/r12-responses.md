# Answers to review round 12

Fix `256bd06b10`.

| Finding | Test | Red on master | Answer |
|---|---|---|---|
| `IRB_SCALE_APPROX` inside the flag list | - | - | Moved above "Flag values for irb_generic", with its own comment. |
| stray blank line | - | - | Gone. |
| copy constructor drops `scale` | sweep: ORs of ranges on every column type and ORs of equalities in front of a range segment (272 more statements) | master: 34 more index/natural mismatches there | `scale(other.scale)` added. Sweep: master 344 mismatches, fix 42 (the same out-of-scope ones), 0 new; fuzz seeds 1/7/11: 0 regressions. |
| tests | `traps-integer-decfloat`, `traps-double-decfloat`, `integer-decfloat-underflow`, `altered-column-lt`, `altered-column-gt`, `or-compound-double-key` | all six | Green, test.py 134/134. |
| comments | - | - | "INT64/INT128 keys are made at it, and compress() checks rounded keys against it"; "A DOUBLE or FLOAT value is its own key"; "something other than"; the makeKeys wording r10a suggested. |
| run-time vs prepare-time, navigational, catch blocks, `int roundSign`, prototype order, line lengths | - | - | Kept as answered in rounds 7-11; PR.md carries the run-time argument with the reads numbers and r12a's timing. |
| Siblings | - | measured by the reviewers on both builds | GATE other findings. |
