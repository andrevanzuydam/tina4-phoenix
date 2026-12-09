# firebird-qa pull request draft - not posted

**Title:** Add test for #5036: a UTF8 column can't be changed to fewer bytes of NONE or OCTETS
**From:** `andrevanzuydam/firebird-qa:fix/gh-5036-test` (`f9e93ac5`) **into** `FirebirdSQL/firebird-qa:master`

---

Adds `tests/bugs/gh_5036_test.py` for FirebirdSQL/firebird#5036 (CORE-4730).

- **Checks:** in a UTF8 database with the issue's three rows, changing a `varchar(8)` column to a NONE `varchar(15)` domain and directly to `varchar(15) character set octets` are both refused with "must be at least 32 characters"; the rows still read back whole, and a change to NONE `varchar(32)` is allowed and keeps the bytes.
- **Fixed by:** FirebirdSQL/firebird#PR_NUMBER, not merged yet, so this should wait for it.
- **Measured:** fails on master (6.0.0.2550, `427c899009`: both changes are accepted and the third row reads back as 15 of its 16 bytes) and passes with the fix (`8bb4939d49`) through firebird-qa. Marked `>=6.0`.

Prepared with help from Claude (AI); I reviewed it and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
