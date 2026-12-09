# Pull request draft - not posted

**Title:** Fix #791 - GPRE bug with dialect 3 database
**From:** `andrevanzuydam/tina4-phoenix:fix/gpre-quoted-keywords` (`006d9341c6`) **into** `FirebirdSQL/firebird:master`

The branch carries the first fix (`6c2136c3f3`), a merge of master `52d10d4ff8`, and four commits answering review on our side. Squash-merging it gives one commit; the first line of this draft is the title for it.

---

Fixes #791.

In dialect 3 gpre looks up every quoted token and takes the keyword it finds, so a C string, a string literal or a delimited identifier that spells a keyword is read as that keyword. With this change a quoted token never comes back as a keyword, and it still finds the table, procedure, cursor or context of that name.

A minimal case, against any dialect 3 database:

```c
EXEC SQL SET DATABASE DB = COMPILETIME 'test.fdb';
...
s = "DATABASE";                                      /* gpre: symbol ; is already in use */
EXEC SQL INSERT INTO W (ID, S) VALUES (1, 'NULL');  /* stores a null, not the text */
EXEC SQL SELECT "COUNT" INTO :v FROM T;             /* expected left parenthesis in statistical function */
```

What fails on master 6.0.0.2561 (`52d10d4ff8`) and works with the change:

- C strings such as `"DATABASE"`, `"STORE"`, `"MODIFY"` stop gpre with an error. `"READY"`, `"COMMIT"`, `"FINISH"` give no error at all, and the generated C doesn't compile.
- String literals: `'COUNT'`, `'DATE'`, `'TIME'`, `'VALUE'`, `'('`, `'-'` are refused. `'NULL'` and `'USER'` compile to a null and to CURRENT_USER with no warning, so INSERT, UPDATE and a DDL default store the wrong value, and a comparison or a CASE gives the wrong answer.
- Delimited identifiers: columns `"COUNT"` and `"SELECT"`, aliases `"ORDER"`, `"MAX"` in FROM, JOIN and subqueries.
- A char literal `'{'` before a function shifts gpre's brace count and breaks the generated C.

The change:

- `gpre.cpp`, `get_token()` - for a quoted token, keep the symbol the lookup found and set `tok_keyword` to `KW_none`.
- `sqe.cpp`, `SQE_context()` - a quoted name can be an alias; this was the one check that refused it for being a keyword.

Dialect 1 is untouched. The 28 `.epp` files in the tree come out byte-for-byte the same through `gpre` and `gpre_boot`, and an `--enable-developer` build preprocesses them with no assert. Tested on macOS arm64 and Linux arm64; the fork's CI for Linux, Windows, macOS and Android is here: [https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/48385533097](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/48385533097). The two Android arm final jobs fail on `IpcMessageTest` in the common unit tests, as they do on master's own CI. COBOL and the other host languages aren't built on these platforms, so they aren't tested.

Not changed here, the same on master: a quoted keyword used as an UPDATE or DELETE alias, a PREPARE statement name or a GDML context; a quoted word that names an open FOR context (`printf("X")` inside `FOR X`); and dialect 2, where a C string that names a table still loops on "Ambiguous use of double quotes". Each is a different check from the keyword one.

The test programs are on my fork, [phoenix/fixes/gpre-quoted-keywords](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/gpre-quoted-keywords). A firebird-qa test is in QA_PR_LINK - it's the first one that runs gpre, and it skips where the install has no gpre.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
