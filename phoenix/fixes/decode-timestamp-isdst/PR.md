# Pull request draft - not posted

**Title:** Fix #4214 - isc_decode_timestamp() unconditionally sets tm_isdst to 0 in the output struct tm
**From:** `andrevanzuydam/tina4-phoenix:fix/decode-timestamp-isdst` (`63aa7edd92`) **into** `FirebirdSQL/firebird:master`

---

Fixes #4214.

`NoThrowTimeStamp::decode_date()` zeroes the whole `struct tm` it fills, so `isc_decode_timestamp()` and `isc_decode_sql_date()` always return `tm_isdst = 0`, which tells `mktime()` the time is standard time. A client that round-trips `localtime()` -> `isc_encode_timestamp()` -> `isc_decode_timestamp()` -> `mktime()` gets summer times an hour out.

This sets `tm_isdst = -1` after the memset - "unknown", as the reporter suggested - so `mktime()` works daylight saving out itself, the same as for a struct from `localtime()`. The engine doesn't call `mktime()` on decoded values, so only API users see the difference. The Windows branch in the same file already sets -1 when it builds a `struct tm`.

## Testing

A round trip through the build's own `libfbclient` in a zone with daylight saving (Europe/Berlin): summer, winter, and both changeover days, plus `isc_decode_sql_date` ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/decode-timestamp-isdst)). On master all 6 fail, the summer ones an hour out; with the change all 6 pass. The unit tests pass. firebird-qa: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
