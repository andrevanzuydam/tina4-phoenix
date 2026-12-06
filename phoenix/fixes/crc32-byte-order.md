# HASH(... USING CRC32) is byte-swapped (#7898)

**Upstream check (2026-12-06).** No upstream PR mentions #7898; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** Measured on master (macOS arm64, little-endian): `hash('Firebird' using crc32)` is -801621758 (0xD0383902); the standard CRC-32 (zlib) is 0x023938D0. The CRC-32 check value of '123456789' is 0xCBF43926; Firebird gives 0x2639F4CB. Each is the standard value with its bytes reversed.

**Cause (read in source).** `Crc32HashContext::finish` passes a native SLONG to libtomcrypt's `crc32_finish`, which writes the checksum as big-endian bytes, and returns that integer. On a little-endian machine the bytes come out reversed; on a big-endian one the value would be right - so today the result depends on the platform.

**Fix.** Read the four bytes into an array and assemble them in order. The result is the standard CRC-32 on every platform; the type stays INTEGER (signed).

**Position (Andre, 2026-12-06): correctness first.** CRC32 must return the standard CRC-32 everywhere; the old value was wrong and platform-dependent, so it isn't kept. The PR carries a release-note line: values stored from little-endian servers are byte-reversed and can be converted or recomputed.

**Proof.** [test.py](crc32-byte-order/test.py) against Python's zlib:
- 'Firebird', '123456789', a binary value, a 70,000-byte blob; '' unchanged (0)
- [red 1/5](crc32-byte-order/red-2026-12-06.md) on master `9ee1900666`, [green 5/5](crc32-byte-order/green-2026-12-06.md)
- firebird-qa: the 22 HASH tests (20 run) fail the same 1 as master; no test pins CRC32 values (gh_7767 only names it)

**Branch.** `fix/crc32-byte-order` (`57a2fd7f8c`), PR text in [PR.md](crc32-byte-order/PR.md), not posted.
