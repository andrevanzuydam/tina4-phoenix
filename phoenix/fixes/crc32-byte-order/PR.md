# Pull request draft - not posted

**Title:** Fix #7898 - CRC32 returns inverted value
**From:** `andrevanzuydam/tina4-phoenix:fix/crc32-byte-order` (`57a2fd7f8c`) **into** `FirebirdSQL/firebird:master`

---

Fixes #7898.

`Crc32HashContext::finish` hands a native SLONG to libtomcrypt's `crc32_finish`, which writes the checksum as big-endian bytes, so on little-endian platforms `HASH(... USING CRC32)` returns the standard CRC-32 with its bytes reversed (and on a big-endian platform it would return the standard value). The change reads the bytes into an array and assembles them in order; the result type stays INTEGER.

**Compatibility:** every CRC32 value computed on a little-endian server changes. Stored values, or values compared with other tools, will differ after this - it probably belongs in 6.0 only, with a release note.

## Testing

5 checks against Python's zlib ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/crc32-byte-order)): 'Firebird', the '123456789' check value, a binary value, a 70,000-byte blob, and the empty string. On master 4 fail; with the change all 5 pass.

firebird-qa: of the 22 tests that use HASH, 20 run; they fail the same 1 test on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
