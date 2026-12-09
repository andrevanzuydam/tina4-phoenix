# Answers to review r1

Each finding got a test first: added to test.py, run on the branch before the change (`d701b6eb56`, master merged in) and on master `fbf44296b7`. Red on the branch: 12 of 63 ([before](red-2026-12-09-r1.txt)). After `d958509997`: 63/63; master 38 pass, 25 fail - all 25 are statements that fail on master today.

| Finding | Answer | Test |
|---|---|---|
| 1 blocker - COALESCE DATE vs TIMESTAMP | COALESCE back to master's code. Issue 6432 left out of this change: on the issue asfernandes (assignee) holds that `COALESCE(?, '')` should resolve alone and `A = COALESCE(?, ?)` stay unknown, dyemanov asked for a default. Maintainers disagree, so it's their call, not a PR | c-coalesce-date, c-coalesce-ts, c-coalesce-* |
| 2 should-fix - literal's `dsc_address` copied | cleared in r1; moot after r2 (constants give no type) | c-lpad-named |
| 3 should-fix - named parameter, last type wins | merged with `makeFromList` | 547-named-a/b |
| 4 should-fix - unknown handed down wipes the provisional type | not in r1 (pre-existing on master); fixed in r2 | 547-eq-right, 547-between |
| 5 should-fix - CAST into arithmetic, FORMAT | FORMAT: no hand-down. Arithmetic: r2 stops text and blob types going into + - * / | c-cast-format, 547-msg-cast-str |
| 6 should-fix (design) - issue 6432 | see 1 | - |
| 7-8 nits | 7 moot; 8 `isUnknown()` used; the old unknown handling in `makeDialect3` is left alone to keep the diff small | - |
| 9-10 nits | for the PR text | - |
| Style | file-static helper, no issue numbers in comments | - |
