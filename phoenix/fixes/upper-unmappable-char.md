# UPPER fails on a character whose upper case the character set lacks (#5483)

**Upstream check (2026-12-06).** No upstream PR covers it. #5483 (2016) has only the reporter's pointer to CORE-4546 (CONTAINING with WIN1252, same message). `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `upper(cast(x'83' as varchar(1) character set win1252))` - the letter ƒ - fails with "Cannot transliterate character between character sets", in any connection, and so does UPPER of any text containing it ('aƒbc'). LOWER works.

**Cause (read in source).** WIN1252's default collation has no case table of its own, so `TextType::str_to_upper` falls back to `IntlUtil::toUpper`: convert to UTF-16, upper-case, convert back. The upper case of U+0192 is U+0191, which WIN1252 doesn't have, and the conversion back raises.

**Fix.** Only when that conversion fails: the original is converted to UTF-16 again from the source (the intermediate buffer may have been the destination), each character whose upper case doesn't convert keeps its original, and the result is converted again. A character whose upper case the set lacks stays as it is, as one with no upper case does. The normal path is unchanged.

**Proof.** [test.py](upper-unmappable-char/test.py), values built from hex:
- the issue's 0x83, 'aƒbc' to 'AƒBC' (length kept), UPPER in a WHERE
- unchanged: é, ÿ to Ÿ, ASCII in WIN1252; ISO8859_1 é and 0xFF (its own case table, already fine); UTF8 ƒ to Ƒ; LOWER of 0x83
- red 8/12 on upstream `36fcb9c344`, [green 12/12](upper-unmappable-char/green-2026-12-06.md)
- firebird-qa: the 891 tests with UPPER, LOWER or character sets fail the same tests as master apart from core_5489, core_5637 and gh_8663 under load - all three pass when rerun alone

**Branch.** `fix/upper-unmappable-char` (`4d3ed4ad26`), PR text in [PR.md](upper-unmappable-char/PR.md), not posted.
