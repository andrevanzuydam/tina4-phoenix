# Review r1 - double-to-bigint-range (fix/double-to-bigint-range, #8959)

Reviewed: net diff `git diff $(git merge-base origin/fix/double-to-bigint-range upstream/master) origin/fix/double-to-bigint-range` - one line in `src/common/cvt.cpp` (`CVT_get_int64`, double/float branch) plus a two-line comment.

## What the change does, checked against the source

- `QUAD_MAX_real` is `9223372036854775807.` (cvt.cpp:100). As a double that is exactly 2^63 (checked: `float(9223372036854775807) == 2.0**63`). The old test `(double) QUAD_MAX_real < d` therefore let `d == 2^63` through to `(SINT64) d`, which is undefined: x86 gives INT64_MIN (the report), arm64 saturates to INT64_MAX (the red run).
- `-(double) QUAD_MIN_real` is exactly 2^63, so the new `d >= 2^63` refuses precisely the doubles that don't fit. `-2^63` still passes (`d -= 0.5 + eps` leaves -2^63 unchanged at that magnitude, and `d < -2^63` is false). The largest double below 2^63 (2^63-1024) still converts.
- Scaled targets (`scale < 0`, e.g. NUMERIC(18,1)) go through the same check after `d *= 10^-scale`, so they are fixed too. Float input (`dtype_real`) is widened to double first, so it is covered.
- Why the report's literal hits 2^63: `CVT_get_double` accumulates `9223372036854775` (> 2^53, rounds to ...776) and multiplies by 1000, landing on 2^63 instead of 2^63-1024. That is point 3 in the #8647 thread, so the PR's citation is accurate. After this fix the literal gives "out of range", not 9223372036854774784; the sign flip is gone, the remaining imprecision belongs to #8647.
- No lifetimes, no shared state, no threads: a pure function on a local double.

## Siblings

- `CVT_get_int128` (cvt.cpp:3332-3417): `I128_MAX_dbl = 1.7014118346046921e+38` is the largest double below 2^127 (checked: `< 2**127`, gap 2^74), so `I128_MAX_dbl < d` already refuses 2^127. Not affected.
- `CVT_get_long` (cvt.cpp:1436-1448): `LONG_MAX_real` is exact in a double, so its bounds are right. Not affected.
- No other `(SINT64)` cast of a double in `src/jrd`, `src/common`, `src/dsql` (grep). `Decimal128::toInt64` uses decNumber, not a double cast.

## Upstream state

- `gh pr list --search "8959"` and `--search "CVT_get_int64"`: nothing. No `8959` in `git log upstream/master`. The line is unchanged on upstream/master (cvt.cpp:3708). #8959 is open with no comments.

## firebird-qa

- Nothing pins the old behaviour: the hits near 2^63 (`bugs/gh_7810_test.py`, `bugs/core_0119_test.py`, `functional/datatypes/test_decfloat_parsing_scaled_integers_and_bigint_max_min.py`, `functional/sqlite/test_afdc5a29dc.py`) are string or integer/decfloat paths, or the minimum, none a double 2^63 cast to BIGINT.

## Findings

1. **nit** - src/common/cvt.cpp:3708-3709, comment form. The team habit for issue references is "(see #8959)", not "- #8959", and the comment is longer than a core developer would write. Suggested:
   ```cpp
   // (double) QUAD_MAX_real rounds up to 2^63, which doesn't fit in SINT64 (see #8959)
   if (d < (double) QUAD_MIN_real || d >= -(double) QUAD_MIN_real)
   ```
   The platform detail (INT64_MIN on x86, saturation on ARM) belongs in the PR description, where it already is.

2. **nit (suspicion)** - src/common/cvt.cpp:3710. A NaN fails both comparisons and still reaches the undefined `(SINT64) d`. Firebird normally refuses NaN/Inf when a double is produced, so I could not show a path that delivers one here; writing the test as `if (!(d >= (double) QUAD_MIN_real && d < -(double) QUAD_MIN_real))` would close it at no cost. Optional; a reviewer may prefer the current readable form.

3. **nit** - PR.md, Testing paragraph still has the placeholders `QA_RESULT` and `CI_RESULT`; fill them before posting. Mention that the bug is also in 5.0/4.0 (the line is the same there, suspicion - not checked on those branches) so a maintainer can ask for backports as separate PRs.

## Test

`phoenix/fixes/double-to-bigint-range/test.py` covers 2^63 via `power(2e0, 63)`, the report's literal, an INSERT into a BIGINT column, and four unchanged cases (-2^63, 2^62, 9.3e18, the string cast). Red on master (3 FAIL, arm64 saturation), green on the branch (7/7) per the recorded runs. It tests the fix. A firebird-qa test is not required for the PR (QA usually adds one after the merge), but the three refused cases would make a short one if asked.

VERDICT: merge as is
