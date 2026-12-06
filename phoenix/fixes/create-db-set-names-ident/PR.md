# Pull request draft - not posted

**Title:** Fix #7733 - Inconsistent handling of character set name in CREATE DATABASE
**From:** `andrevanzuydam/tina4-phoenix:fix/create-db-set-names-ident` (`306b75128c`) **into** `FirebirdSQL/firebird:master`

---

Fixes #7733.

`SET NAMES` in CREATE DATABASE accepted only a string literal - in the client preparser (`preparse.cpp` read it with `getToken(..., STRING)`) and in the grammar (`SET NAMES utf_string`) - while DEFAULT CHARACTER SET in the same statement takes a name. The preparser now reads a quoted string or a plain name, and the grammar gets `SET NAMES valid_symbol_name` beside the string form, as ROLE has. Conflict counts are unchanged.

## Testing

5 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/create-db-set-names-ident)) reading the new attachment's character set: `set names win1251` and `set names utf8` work; `'win1251'` and `"WIN1251"` as before; an unknown name gets "bad parameters on attach or create database" rather than "Token unknown". On master 3 fail; with the change all 5 pass.

firebird-qa: of the 23 tests with CREATE DATABASE and SET NAMES or a connection charset, 22 run; they fail the same 1 test on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
