# Answers to review r2

Tests first: 13 new cases, red on `d958509997` (14 of 73 fail, [before](red-2026-12-09-r2.txt)); after `bc1b393b69` 76/76, master 45 pass / 31 fail (all 31 fail on master today). A sweep of the reviewers' 157 statements (`rv/*.sql`) on both builds: nothing that prepares on master changes type or starts failing; 59 move from an error to a type or to "Data type unknown". The sweep found 3 more (COALESCE(? + 1, ?), ABS(? + 1), LPAD('x', ? + 1)) - kept as controls.

| Finding | Answer |
|---|---|
| 1 precision | only + and - type from a sibling; a constant gives no type; `*` and `/` with an untyped operand say "Data type unknown" |
| 2 hidden errors | "Data type unknown" replaces only the errors an untyped operand caused: unknown with unknown, with a date/time, or with a number under * or / |
| 3 "parameter ADD" | master's own (named-parameters commit), noted for a separate issue; tests check the message only |
| 4 order | `ParameterNode::setParameterType` keeps the sibling's type when what's handed down is itself unknown |
| nits | dialect 1 and nullability for the PR text |
| style | one lambda in CastNode |
