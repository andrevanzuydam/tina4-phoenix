# Pull request draft - not posted

**Title:** Fix #5509 - BIN_SHL and BIN_SHR: Incorrect results when shift >= 64
**From:** `andrevanzuydam/tina4-phoenix:fix/bin-shift-width` (`3321da62d8`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5509.

`bin_shr(120, 64)` returns 120 and `bin_shl(1, 65)` returns 2, because `evlBinShift2` does `target << shift` on a SINT64 and the processor takes a count of 64 or more modulo 64. The count is also passed as an `int`, so `bin_shl(1, 4294967296)` returns 1, on INT128 too.

The change: the count stays SINT64, and from the value's width on (64, or 128 for INT128) BIN_SHL returns 0 and BIN_SHR returns 0 or -1 by the sign. Smaller counts are unchanged.

## Testing

28 checks through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/bin-shift-width)): the issue's lines, both signs, SMALLINT input, counts past 32 bits on BIGINT and INT128, values from table columns, and unchanged results for small shifts, NULL and a negative count. On master 12 fail; with the change all 28 pass.

firebird-qa: the 22 tests using BIN_ functions fail the same 2 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

BIN_SHL_ROT and BIN_SHR_ROT share this code and take the count modulo 8 rather than 64, but they aren't in the parser, so SQL can't reach them; left alone.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
