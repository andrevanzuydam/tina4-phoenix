# Pull request draft - not posted

**Title:** Fix #2591 - Unexpected behaviour of Max(<float column>) if first row contains NAN
**From:** `andrevanzuydam/tina4-phoenix:fix/nan-compare` (`d102b72f37`) **into** `FirebirdSQL/firebird:master`

---

Fixes #2591.

A NaN in a `FLOAT` or `DOUBLE PRECISION` column compares as "less than" everything, including another NaN, because `CVT2_compare` uses `==` and `>`. But sort and index keys put NaN above every number. The two disagree, so:

- `MAX` and `MIN` depend on row order. With rows 5, NaN, 7 both return 7.
- `where d < 1` counts the NaN row without an index and not with one.
- Two NaNs group as two values.

With this change a NaN equals another NaN and is greater than any number - where `ORDER BY` and the index already put it, and what PostgreSQL documents. `MAX` over a column holding a NaN returns NaN every time, instead of only when the NaN happens to come first.

A second commit fixes NaN as text, which printed as `an`. `float_to_text()` strips the blank `snprintf`'s space flag puts before a non-negative number, but `nan` has none, so its first letter went. It's now printed as `NaN`, as DECFLOAT prints it.

## Testing

50 cases on the embedded engine, each run with and without an index on the column, for both `DOUBLE PRECISION` and `FLOAT` ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/nan-compare)). They cover:
- `MAX` and `MIN` with the NaN first, in the middle and last
- `<`, `>`, `=`, `BETWEEN`, infinities, `DISTINCT`, `GROUP BY`, NULLs, and NaN as text
- controls without NaN

NaN goes in through a parameter, since a string can't be cast to it. On master 27 fail and every result has to match with and without the index; with the change all 50 pass.

firebird-qa, full suite on macOS arm64, compared with master on the same build tree: the only test failing just with the change was `core_3323`, a lock-manager test with concurrent isql workers; on three alternating reruns it failed once on master and once with the change. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
