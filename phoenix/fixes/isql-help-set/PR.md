# Pull request draft - not posted

**Title:** Fix #3386 - isql doesn't provide info for some SET options
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-help-set` (`87240167b2`) **into** `FirebirdSQL/firebird:master`

---

Fixes #3386. Also fixes #6824 (the same HELP SET gaps, reported again in 2021).

isql accepts four SET commands that its READMEs document but `HELP SET` never lists: `SET EXEC_PATH_DISPLAY`, `SET LOCAL_TIMEOUT`, `SET SQLDA_DISPLAY` and `SET WARNINGS`. And `SET` doesn't show the SQL dialect.

- **Four help lines** (new isql messages 217-220), each in its alphabetical place in `HELP SET`:
  ```
  SET EXEC_PATH_DISPLAY BLR|OFF -- toggle display of a statement's execution path
  SET LOCAL_TIMEOUT <n>  -- set the next statement's timeout to <n> milliseconds
  SET SQLDA_DISPLAY      -- toggle display of the raw SQLVAR information
  SET WARNINGS           -- toggle display of warnings
  ```
- **`SET` shows "SQL dialect:".** Until a connection or `SET SQL DIALECT` sets it, that's the requested dialect, the same fallback isql uses when it creates a database.

`SQLDA_DISPLAY` stays out of `SET`'s own listing, as `README.isql_enhancements` says. The issue also asks for the character set when it's the default. I've left that out, because it needs a decision on what to print when none was set.

## Testing

12 checks on the `HELP SET` and `SET` output of the build's own isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-help-set)). On master 6 fail; with the change all 12 pass.

Two firebird-qa tests pin this output, `functional/basic/isql/test_00` and `test_autoterm_01`. Their 6.0 expectations are updated on my firebird-qa fork ([fix/isql-help-set](https://github.com/andrevanzuydam/firebird-qa/tree/fix/isql-help-set)), and both pass with it. I'll open that PR in firebird-qa once this one is accepted. Full suite: the same failures as master apart from those two tests. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
