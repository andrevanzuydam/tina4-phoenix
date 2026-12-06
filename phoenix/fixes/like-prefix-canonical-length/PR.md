# Pull request draft - not posted

**Title:** Fix #8359 - String right truncation error when preparing a query with a LIKE predicate without wildcards with UTF8 encoding and connection charset WIN1251.
**From:** `andrevanzuydam/tina4-phoenix:fix/like-prefix-canonical-length` (`049c443291`) **into** `FirebirdSQL/firebird:master`

---

Fixes #8359.

`optimizeLikeSimilar` sizes `patternCanonical` from the pattern's byte length in the match charset, then walks the whole buffer although `canonical()` writes less when characters take several bytes. With no wildcard to stop at, the loop runs past the last character and asks `substring` for one the pattern doesn't have - "string right truncation, expected length 0, actual 1" for `name_utf8 like 'Ават'` from a WIN1251 connection. The change stops the loop at the pattern's last character (`patternCharset->length()`). Cutting the buffer to `canonical()`'s length instead would break ICU collations with contractions, where that length doesn't count one unit per character (gh_6915_hu_hu).

## Testing

8 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/like-prefix-canonical-length)) in a UTF8 database from a WIN1251 connection: `like 'Ават'`, `like 'Ав'`, an indexed column and an escaped %; a wildcard pattern, the WIN1251 column, ASCII and a UTF8 connection as before. On master 3 fail; with the change all 8 pass.

firebird-qa: of the 79 tests with LIKE / SIMILAR TO / STARTING WITH and a character set, 78 run; they fail the same 4 tests on master and with this change (gh_6915_hu_hu included in the passes). Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
