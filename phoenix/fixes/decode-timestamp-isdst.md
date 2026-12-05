# isc_decode_timestamp() says "no daylight saving" (#4214)

**Upstream check (2026-12-05).** No upstream PR mentions #4214 or `tm_isdst`; `upstream/master` is still `9ee1900666`; no comments on the issue.

**Problem.** `NoThrowTimeStamp::decode_date()` zeroes the whole `struct tm`, so `isc_decode_timestamp()` and `isc_decode_sql_date()` always return `tm_isdst = 0`, "standard time". A client that hands the result to `mktime()` gets summer times an hour out. Measured with the tree's own libfbclient through ctypes, in Europe/Berlin ([red](decode-timestamp-isdst/red-2026-12-05.md)).

**Fix.** After the memset, `tm_isdst = -1`, "unknown", which is the reporter's suggestion. `mktime()` then works daylight saving out, as it does for a struct from `localtime()`. Nothing in the engine calls `mktime()` on a decoded value; the only use is a unit-test helper on its own struct. The Windows branch of `NoThrowTimeStamp` already sets -1 when it builds a `struct tm`.

**Proof.** [test.py](decode-timestamp-isdst/test.py): `localtime()` -> `isc_encode_timestamp` -> `isc_decode_timestamp` -> `mktime()` must return the same second, in summer, winter and on both changeover days, plus `isc_decode_sql_date`. 6 red on master, [green 6/6](decode-timestamp-isdst/green-2026-12-05.md). Unit tests pass.

**Branch.** `fix/decode-timestamp-isdst` (`63aa7edd92`), PR text in [PR.md](decode-timestamp-isdst/PR.md), not posted.
