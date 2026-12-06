# CREATE DATABASE ... SET NAMES takes only a string (#7733)

**Upstream check (2026-12-06).** No upstream PR mentions #7733; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `create database '...' set names win1251 default character set win1251` fails: "Token unknown win1251". `'win1251'` and `"WIN1251"` work. DEFAULT CHARACTER SET in the same statement takes the bare name.

**Cause (read in source).** Two places: the client's CREATE DATABASE preparser (`src/yvalve/preparse.cpp`) reads the SET NAMES value with `getToken(..., STRING)`, and the DSQL grammar has `SET NAMES utf_string` only.

**Fix.** The preparser takes a quoted string when the token starts with a quote and a plain name otherwise; the grammar adds `SET NAMES valid_symbol_name` next to the string form, as ROLE has. Parser conflicts unchanged (167 shift/reduce, 10 reduce/reduce). An unknown name now gets the engine's "bad parameters ... CHARACTER SET" instead of "Token unknown".

**Proof.** [test.py](create-db-set-names-ident/test.py), reading the new attachment's character set:
- `set names win1251`, `set names utf8`; unchanged `'win1251'`, `"WIN1251"`; an unknown name refused
- [red 2/5](create-db-set-names-ident/red-2026-12-06.md) on master `9ee1900666`, [green 5/5](create-db-set-names-ident/green-2026-12-06.md)
- firebird-qa: the 23 CREATE DATABASE / SET NAMES tests (22 run) fail the same 1 as master; the full suite covers the grammar change at large

**Branch.** `fix/create-db-set-names-ident` (`306b75128c`), PR text in [PR.md](create-db-set-names-ident/PR.md), not posted.
