# Pull request draft - not posted

**Title:** Fix #5036 - ACTUAL capacity of field declared in character set UTF8 can be reduced by changing to character set NONE, table data are unavaliable after this.
**From:** `andrevanzuydam/tina4-phoenix:fix/charset-none-capacity` (`8bb4939d49`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5036.

`AlterDomainNode::checkUpdate` compares character lengths only, so a `varchar(8) character set utf8` column (up to 32 bytes) can be changed to `varchar(15) character set none`. NONE and OCTETS keep the old bytes, one character per byte, so a row with 16 bytes can't be read after the change ("expected length 15, actual 16").

The change: when the new character set is NONE or OCTETS and differs from the old one, the new byte length must be at least the old one, with the existing "must be at least N characters" error. This refuses some changes that would fit the actual data (ASCII in UTF8), as the character-length rule already does. `dyn_charbytelen` had no reader before this, so the ALTER COLUMN TYPE path for local temporary tables now strips the VARCHAR length word from it, as `AlterDomainNode::execute` already does; otherwise CHAR <-> VARCHAR changes there were off by two bytes.

ALTER CONSTANT in a package goes through the same check, so a UTF8 constant can't be changed to fewer bytes of NONE or OCTETS either. A constant has no stored rows, so this is stricter than it needs to be there, the same way the character-length rule already is.

## Testing

24 cases through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/charset-none-capacity)): the issue's domain, direct ALTER TYPE to NONE and OCTETS, CHAR, CHAR <-> VARCHAR mixes, ALTER DOMAIN and local temporary tables are refused and the data stays readable; NONE/OCTETS with room, NONE <-> OCTETS, wider UTF8, NONE to NONE and WIN1252 to NONE are allowed; shorter NONE and UTF8 still refused. On master 10 fail; with the change all 24 pass.

firebird-qa: a new test, `tests/bugs/gh_5036_test.py` (domain to NONE and direct change to OCTETS refused, a change with room allowed), is drafted on [my fork](https://github.com/andrevanzuydam/firebird-qa/tree/fix/gh-5036-test); it fails on master and passes with this change. The 60 tests with ALTER ... TYPE or ALTER DOMAIN fail the same 2 tests (core_4731, core_6414) on master and with this change. Full suite (3,258 tests, same firebird-qa checkout): master fails 83 and 1 error, the change fails 82 and the same error; the only difference is the new gh_5036, which fails on master. The fork's CI at `8bb4939d49`: 23 builds pass.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
