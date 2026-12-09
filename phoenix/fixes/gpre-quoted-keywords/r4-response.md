# Answers to review r4

| # | Answer |
|---|---|
| H1 | Not done on this branch: it's on GitHub, and the gate never rewrites a pushed branch. If the maintainers want one commit, it goes on a fresh branch with the same tree; Andre's call when the PR goes up. |
| H2 | Done in `329910c90d` (comment only; gpre builds byte-identical). |
| H3 | Kept. The `isQuoted` form is the one measured across five rounds; whether `tok_keyword` always matches the head symbol for unquoted tokens at that point (`sqe.cpp:2681` rewrites it) isn't proven. |
| H4 | Kept `isQuoted`, consistent with master taking `'xyz'`. |
| H5 | Done: `"MAX"`/`"MIN"` JOIN aliases and `UPDATE T SET "SELECT"` in `core_0445_test.py` (`1f4fad92` on `fix/gh-791-test`). |
| H6 | Added `quoted-alias-join-MAX-MIN`, `insert-quoted-columns`, `update-quoted-column-SELECT`, `insert-literal-minus` - all red on master, green on the fix. |
| H7 | Added as a known case, `group-by-having-ORDER`, with the explanation; named in the PR as a separate, older problem. |
