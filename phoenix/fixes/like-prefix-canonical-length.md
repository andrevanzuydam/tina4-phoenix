# LIKE without wildcards fails on a UTF8 column from a WIN1251 connection (#8359)

**Upstream check (2026-12-06), wrong - corrected 2026-12-15.** aafemt's PR [#8825](https://github.com/FirebirdSQL/firebird/pull/8825) "Fix for #8359" has been open since 2025-12-14 with no review. Ours is held until we've compared the two (run our `test.py` against #8825's branch). Earlier text: no upstream PR; sim1984 sees it on 4.0.2 too. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** UTF8 database, WIN1251 connection: `where name_utf8 like 'Ават'` fails at prepare - "string right truncation, expected length 0, actual 1". Measured narrowing: one Cyrillic letter, ASCII, a pattern with a wildcard, the WIN1251 column and a UTF8 connection all work; two or more Cyrillic letters without a wildcard fail.

**Cause (read in source).** `Optimizer::optimizeLikeSimilar` builds the STARTING WITH prefix: it sizes `patternCanonical` from the pattern's byte length in the match charset (`getBuffer(n)` sets the count), calls `canonical()`, which writes fewer bytes when characters take several bytes, and then walks the whole buffer. Past the last real character it asks `substring` for a character the original pattern doesn't have, into a buffer already full.

**Fix.** The loop stops at the pattern's last character (`patternCharset->length()`). A first attempt cut the buffer to `canonical()`'s length instead; the QA subset caught it - gh_6915_hu_hu: with hu_HU contractions `canonical()` doesn't count one unit per character, the prefix came out short and `LIKE 'cs%'` scanned 120,000 index keys. The second commit replaces it.

**Proof.** [test.py](like-prefix-canonical-length/test.py), UTF8 database:
- WIN1251 connection: `like 'Ават'` (1), `like 'Ав'` (0), on an indexed column, an escaped %
- unchanged: a wildcard, the WIN1251 column, ASCII, a UTF8 connection
- [red 5/8](like-prefix-canonical-length/red-2026-12-06.md) on master `9ee1900666`, [green 8/8](like-prefix-canonical-length/green-2026-12-06.md)
- firebird-qa: the 79 LIKE / charset tests (78 run) fail the same 4 as master; gh_6915_hu_hu passes

**Branch.** `fix/like-prefix-canonical-length` (`049c443291`), PR text in [PR.md](like-prefix-canonical-length/PR.md), not posted.
