# firebird-qa PR - posted 2026-12-28 as FirebirdSQL/firebird-qa#81

**Title:** Add test for issue 5036 (CORE-4730): the change through a domain, and to OCTETS
**From:** `andrevanzuydam/firebird-qa:fix/gh-5036-domain-octets-test` (one commit on upstream master `3db39d76`)

---

The two #5036 cases that `gh_5036_test.py` doesn't cover, as a separate file, as mariuz suggested when he closed #62: the change made through a domain, which is the form in the original ticket, and the change to OCTETS.

- `tests/bugs/gh_5036_domain_octets_test.py`, `>=6.0`, isql.
- **Checks:** a VARCHAR(8) UTF8 column holding 8, 14 and 16 bytes can't be changed to a domain of VARCHAR(15) NONE, or to VARCHAR(15) OCTETS ("must be at least 32 characters"), and its rows read back unchanged. Changes to 32 characters, through a domain and to OCTETS, are allowed and keep every byte.
- **Fixed by:** FirebirdSQL/firebird#9430 (`991799369`), already in master, so this can go in now.
- **Measured:** passes on 6.0.0.2626-1e3faa8d16 through SuperServer, next to `gh_5036_test.py` (2 of 2), macOS arm64. Its script on 6.0.0.1450-cbc687dbe7, from before the fix, run through isql embedded because that build's client doesn't load in the plugin: both changes to 15 characters are accepted, and the 16-byte row reads back as 15 bytes in both tables.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
