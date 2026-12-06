# Pull request draft - not posted

**Title:** Fix #5036 - ACTUAL capacity of field declared in character set UTF8 can be reduced by changing to character set NONE, table data are unavaliable after this.
**From:** `andrevanzuydam/tina4-phoenix:fix/charset-none-capacity` (`340cc5f647`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5036.

`AlterDomainNode::checkUpdate` compares character lengths only, so a `varchar(8) character set utf8` column (up to 32 bytes) can be changed to `varchar(15) character set none`. NONE and OCTETS keep the old bytes, one character per byte, so a row with 16 bytes can't be read after the change ("expected length 15, actual 16").

The change: when the new character set is NONE or OCTETS and differs from the old one, the new byte length must be at least the old one, with the existing "must be at least N characters" error. This refuses some changes that would fit the actual data (ASCII in UTF8), as the character-length rule already does.

## Testing

13 cases through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/charset-none-capacity)): the issue's domain, direct ALTER TYPE to NONE and OCTETS, CHAR, ALTER DOMAIN are refused and the data stays readable; NONE/OCTETS with room, wider UTF8, NONE to NONE and WIN1252 to NONE are allowed; shorter NONE and UTF8 still refused. On master 6 fail; with the change all 13 pass.

firebird-qa: the 62 tests with ALTER ... TYPE or ALTER DOMAIN fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
