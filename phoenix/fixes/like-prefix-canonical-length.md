# LIKE without wildcards fails on a UTF8 column from a WIN1251 connection (#8359)

**Upstream check (2026-12-06).** No upstream PR; sim1984 sees it on 4.0.2 too. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** UTF8 database, WIN1251 connection: `where name_utf8 like 'Ават'` fails at prepare - "string right truncation, expected length 0, actual 1". Measured narrowing: one Cyrillic letter, ASCII, a pattern with a wildcard, the WIN1251 column and a UTF8 connection all work; two or more Cyrillic letters without a wildcard fail.

**Cause (read in source).** `Optimizer::optimizeLikeSimilar` builds the STARTING WITH prefix: it sizes `patternCanonical` from the pattern's byte length in the match charset (`getBuffer(n)` sets the count), calls `canonical()`, which writes fewer bytes when characters take several bytes, and then walks the whole buffer. Past the last real character it asks `substring` for a character the original pattern doesn't have, into a buffer already full.

**Fix.** `patternCanonical.shrink(patternCanonicalLen)` after `canonical()`.

**Proof.** [test.py](like-prefix-canonical-length/test.py), UTF8 database:
- WIN1251 connection: `like 'Ават'` (1), `like 'Ав'` (0), on an indexed column, an escaped %
- unchanged: a wildcard, the WIN1251 column, ASCII, a UTF8 connection
- [red 5/8](like-prefix-canonical-length/red-2026-12-06.md) on master `9ee1900666`, [green 8/8](like-prefix-canonical-length/green-2026-12-06.md)
- firebird-qa: LIKE / character set subset, see PRS.md

**Branch.** `fix/like-prefix-canonical-length` (`76f8641767`), PR text in [PR.md](like-prefix-canonical-length/PR.md), not posted.
