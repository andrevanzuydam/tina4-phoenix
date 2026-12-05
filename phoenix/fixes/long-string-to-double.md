# A long numeric string won't convert to DOUBLE PRECISION (#3242)

**Problem.** `CVT_get_double` copies the string into a fixed `TEMP_STR_LENGTH` (128-byte) buffer before parsing it, so any number written with more characters fails with "string right truncation". That holds even for `'1.' || 300 zeros` and for `'0.' || many zeros || '1'`, so trimming trailing zeros (dyemanov's idea on the issue) wouldn't cover it. Measured on master `9ee1900666` ([red](long-string-to-double/red-2026-12-05.md)).

**Fix.**
- The buffer takes the whole string.
- Digits are accumulated as before up to 17 significant digits, the most a double can tell apart. The 18th rounds the value; after that an integer digit is only a power of ten and a fraction digit is dropped. Long strings then neither overflow (`'1.'` and 400 zeros) nor gather rounding error.

**What it does to ordinary input (measured).** 5,000 random strings with 1 to 25 significant digits, run on both engines and checked against Python's correctly rounded `float()` ([table](long-string-to-double/compare-2026-12-05.tsv)):
- The 3,429 strings with 17 significant digits or fewer convert **identically** to master.
- Of the 1,571 longer ones, correctly rounded results go from 708 to 1,086.

**Found on the way** (measured, not on the branch): holding trailing zeros back made `'.30e24'` come out as 3 × 10^23, and 10^23 isn't exact in a double. Plain accumulation with a cap is the version that changes nothing short.

**Proof.** [test.py](long-string-to-double/test.py): 21 cases, cast and column-to-column, exact where a double can be. 12 red on master, [green 21/21](long-string-to-double/green-2026-12-05.md).

**Branch.** `fix/long-string-to-double` (`3c2b7ba90a`), PR text in [PR.md](long-string-to-double/PR.md), not posted.
