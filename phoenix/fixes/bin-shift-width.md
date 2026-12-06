# BIN_SHL and BIN_SHR wrap a shift of 64 or more (#5509)

**Upstream check (2026-12-06).** No upstream PR covers it and #5509 (2016) has no comments. `upstream/master` is `36fcb9c344` and hasn't touched the shift code since; this branch is cut from it.

**Problem.** `bin_shr(120, 64)` gives 120 and `bin_shr(120, 65)` gives 60, where every bit has been shifted out and the answer is 0. `bin_shl(1, 64)` gives 1, `bin_shr(-120, 64)` gives -120 instead of -1. A count past 32 bits is cut too: `bin_shl(1, 4294967296)` gives 1, also on INT128 (`bin_shl(cast(1 as int128), 4294967297)` gives 2). INT128 shifts of 128 to 2^31 were already right.

**Cause (read in source).** `evlBinShift` reads the count as SINT64 and hands it to `evlBinShift2` as an `int`, which drops the high bits. `evlBinShift2` then does `target << shift` on a SINT64; a count of the type's width or more is undefined in C++, and on x86 and ARM the processor takes it modulo 64.

**Fix.** `evlBinShift2` takes the count as SINT64 and the value's width (64 or 128). A count below the width shifts as before. From the width on, BIN_SHL gives 0 and BIN_SHR shifts by width - 1, which gives 0 or -1 by the sign, as the issue asks.

**Proof.** [test.py](bin-shift-width/test.py), one database through isql:
- the issue's lines, 63 to 65 both signs, SHL of 1 and -1, a SMALLINT input
- counts of 2^32 and 2^32 + 1 on BIGINT and INT128
- unchanged below the width: small shifts, 0, `bin_shl(3, 62)` and `bin_shl(1, 63)` still wrap into the sign bit, NULL count, negative count error
- values and counts read from table columns
- firebird-qa: the 22 tests using the BIN_ functions fail the same 2 as master (core_4460, gh_0310)
- red 16/28 on upstream `36fcb9c344`, [green 28/28](bin-shift-width/green-2026-12-06.md)

**Not covered.** BIN_SHL_ROT and BIN_SHR_ROT are in the function table but not in the parser, so SQL can't call them ("Function unknown"). Their `shift % sizeof(SINT64)` takes the count modulo 8, not 64; left alone, as it isn't reachable.

**Branch.** `fix/bin-shift-width` (`3321da62d8`), PR text in [PR.md](bin-shift-width/PR.md), not posted.
