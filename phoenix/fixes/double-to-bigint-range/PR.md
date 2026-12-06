# Pull request draft - not posted

**Title:** Fix #8959 - The sign of the number changes when bigint overflows
**From:** `andrevanzuydam/tina4-phoenix:fix/double-to-bigint-range` (`152ba040fc`) **into** `FirebirdSQL/firebird:master`

---

Fixes #8959.

`CVT_get_int64` refuses a double when `(double) QUAD_MAX_real < d`, but `(double) 9223372036854775807.` is 2^63, so a double equal to 2^63 passes the check and is cast to SINT64 - undefined: INT64_MIN on x86 (the report), the maximum on ARM. The change refuses `d >= 2^63`. The report's literal lands on 2^63 because of the string-to-double rounding described in #8647; with this change it's "out of range" instead of a wrong value.

## Testing

7 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/double-to-bigint-range)): `power(2e0, 63)`, the report's literal and an INSERT into a BIGINT column are out of range; -2^63, 2^62, 9.3e18 and the string cast as before. On master (arm64) 3 fail; with the change all 7 pass.

firebird-qa: of the 92 tests with BIGINT/INT128/DOUBLE casts or overflow, 89 run; they fail the same 5 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
