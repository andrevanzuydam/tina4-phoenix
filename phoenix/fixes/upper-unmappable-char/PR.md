# Pull request draft - not posted

**Title:** Fix #5483 - "Cannot transliterate character between character sets" with UPPER('ƒ') in Win1252 connection or UPPER(cast(x'83' as varchar(1) character set win1252)) in any connection
**From:** `andrevanzuydam/tina4-phoenix:fix/upper-unmappable-char` (`4d3ed4ad26`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5483.

UPPER on a character set without its own case table goes through `IntlUtil::toUpper`: to UTF-16, upper case, back. WIN1252 0x83 (ƒ, U+0192) upper-cases to U+0191, which WIN1252 lacks, so the conversion back fails with "Cannot transliterate character between character sets" - for any text containing ƒ.

The change: if that conversion fails, characters whose upper case doesn't convert keep their original, and the result is converted again. That's what a character without an upper case gets anyway. The normal path is unchanged.

## Testing

12 checks through isql with hex values ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/upper-unmappable-char)): 0x83 alone, in 'aƒbc', its length, in a WHERE; unchanged é, ÿ, ASCII, ISO8859_1, UTF8 ƒ, LOWER. On master 4 fail; with the change all 12 pass.

firebird-qa: the 891 tests with UPPER, LOWER or character sets fail the same tests on master and with this change (three timing tests passed on rerun). Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
