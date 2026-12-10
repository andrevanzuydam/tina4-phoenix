# firebird-qa pull request - posted as #65

**Title:** Add test for issue 9438: index lookup with < or > misses rows when the value has more decimal places than the column
**From:** a fresh branch with `tests/bugs/gh_9438_test.py` (now `gh_NNNN_test.py` on `andrevanzuydam/firebird-qa:fix/index-key-scale-rounding-test`, cut from `3bc3ec95`) **into** `FirebirdSQL/firebird-qa:master`

---

Adds `tests/bugs/gh_9438_test.py` for FirebirdSQL/firebird#9438. An indexed `<` or `>` skipped the key the search value was rounded to, so a row equal to that key never came back; the test runs each case with the optimizer's own plan and checks both the plan and the count.

- **Checks:** NUMERIC(18,1) with `<` and `>`, text and DECFLOAT values, a descending index, NUMERIC(38,1), BIGINT with a DOUBLE value, a compound key and an IN list in front of it, INTEGER and NUMERIC(9,2) (keyed as doubles) with values a double can't hold, DOUBLE PRECISION with a DECFLOAT value, padded text, the value on the left, and equalities and a strict bound through an OR on the column in front of a NUMERIC(18,1) one (the optimizer's copy of the index segment lost its scale).
- **Controls:** values rounded away from the range, `<=`, an exact value at a finer scale, a CHAR column joined to a BIGINT primary key, and one index read count - a value that converts exactly still reads only the keys inside the range.
- **Fixed by:** FirebirdSQL/firebird#9439, not merged yet, so this should wait for it.
- **Measured:** fails on master (6.0.0.2561, `52d10d4ff8`: every checked count one row short) and passes with the fix (`1ad83dca0d`), run as pytest on both. Marked `>=6.0` for the plan text; 5.0.4 has the bug too.

Prepared with help from Claude (AI); I reviewed it and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
