# Review r1 - responses

Branch `fix/charset-none-capacity`, r1 commit `8bb4939d49` on top of `340cc5f647`. Every point below was tested red first, then fixed, then green, on our own builds (slot `phoenix-slots/cnc`, engines `phoenix-engines/cnc-m`, `cnc-r0`, `cnc-fix`), 2026-12-09.

## should-fix 1 - LTT path counts the VARCHAR length word

**Fixed.** The local temporary table (LTT) ALTER COLUMN TYPE path now takes `DSC_string_length(&lttField.desc)` for the old side and `field->length` less `sizeof(USHORT)` for a VARCHAR on the new side, the same as `AlterDomainNode::execute`.

**Tests added to test.py** (now 24 cases):

- `ltt-char-to-varchar-none-31` - `char(8) utf8` -> `varchar(31) none` must be refused. Before r1: accepted, and the rows read back cut to 31 bytes (3:93).
- `ltt-varchar-to-char-none-32` - `varchar(8) utf8` -> `char(32) none` must be allowed. Before r1: refused with "at least 34 characters".
- `ltt-varchar-none-15` - the issue's change on an LTT. Before r1: refused, but with "at least 34 characters"; now 32, as on a table.
- `ltt-varchar-none-32`, `ltt-char-to-varchar-none-32` - allowed, unchanged.
- Persistent tables: `char-to-varchar-none-31` (refused), `char-to-varchar-none-32` and `varchar-to-char-none-32` (allowed), `varchar-to-char-none-31` (refused - master takes it and silently cuts every row to 31 bytes, 3:93).
- `none-to-octets-same`, `octets-to-none-same` - allowed both ways.

On the open question in the review: measured, LTT rows survive an ALTER COLUMN TYPE in the attachment that owns them (`on commit preserve rows`), so the wrong length on that path does reach data, it isn't only a wrong message.

**Results:** master `427c899009` 14/24, the branch before r1 21/24 (the three LTT cases), r1 24/24 - [red](red-2026-12-09.md), [green](green-2026-12-09.md).

## should-fix 2 - no firebird-qa test

**Done.** `tests/bugs/gh_5036_test.py` on firebird-qa fork branch `fix/gh-5036-test` (`f9e93ac5`), cut from upstream master `019de4d6`. UTF8 database, the issue's rows, the domain change to NONE(15) and a direct change to OCTETS(15) refused with "must be at least 32 characters", the rows still read 8/14/16 bytes, then a change to NONE(32) allowed with the bytes kept.

- Master `427c899009`: fails - both changes are accepted, and the third row reads back as 15 of its 16 bytes.
- The fix: passes.

The PR text now says the test is drafted.

## nit 1 - comment tag

**Done.** The comment ends `- #5036 (CORE-4730).`

## nit 2 - `origLen` made mutable

**Done.** `origLen` is const again; a separate `USHORT minLen = origLen` carries the number for the message and the NONE/OCTETS branch sets it.

## nit 3 - ALTER CONSTANT gets the byte rule

**Noted in PR.md.** One sentence: a package constant has no stored rows, so the byte rule is stricter than it needs to be there, the same as the character-length rule.

## nit 4 - siblings

Left alone, as the review suggests.

## firebird-qa subset

The 60 tests with ALTER ... TYPE or ALTER DOMAIN, plus the new gh_5036, on master (`cnc-m`, port 3171) and r1 (`cnc-fix`, port 3172):

- Master: 3 failed, 58 passed - core_4731, core_6414, gh_5036.
- r1: 2 failed, 59 passed - core_4731, core_6414.
- Nothing fails on r1 that passes on master. core_4731 and core_6414 failed the same way in the 2026-12-06 round.

Runner: `phoenix-qa-runs/cnc-sub.sh`, logs `cnc-m-sub.log` and `cnc-fix-sub.log`.
