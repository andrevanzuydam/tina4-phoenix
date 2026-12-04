# Pull request draft - not posted

**Title:** Fix #791 - GPRE bug with dialect 3 database
**From:** `andrevanzuydam/tina4-phoenix:fix/gpre-quoted-keywords` (`6c2136c3f3`) **into** `FirebirdSQL/firebird:master`

---

Fixes #791.

In dialect 3 gpre looks every quoted token up as a possible keyword, so a quoted word that spells one is treated as that keyword. A quoted token is a delimited identifier or a string, never a keyword, so with this change it never comes back as one.

I've tested this on 6.0.0.2535 with small embedded SQL programs that are preprocessed, compiled and run. Before the change, all of these fail:

- a C string like `"DATABASE"` or `"STORE"` outside `EXEC SQL` - gpre stops with an error. `"READY"`, `"FINISH"`, `"COMMIT"`, `"ROLLBACK"` and `"START_TRANSACTION"` stop it too inside an expression, but in a plain `s = "READY";` gpre reports nothing and writes C that doesn't compile.
- a column named `"COUNT"` or `"SELECT"` - read as the keyword.
- a quoted alias such as `FROM T "ORDER"` - "cannot be resolved".
- a string literal like `WHERE S = 'COUNT'` - "Invalid aggregate reference".

The change:

- `gpre.cpp`, `get_token()` - for a quoted token, skip the keyword entries in the homonym chain (keywords always come first there) and leave `tok_keyword` at `KW_none`.
- `msc.cpp`, `MSC_match()` - don't promote a quoted token back to a keyword through the collision chain.

Dialect 1 and unquoted keywords behave as before. The 25 engine sources gpre generates on macOS are byte-for-byte the same before and after, and the unit tests pass. I've built and tested on macOS arm64; the fork's CI build for Linux, Windows, macOS and Android is here: [https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47127542344](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47127542344). COBOL output isn't tested.

The test programs are on my fork, [phoenix/fixes/gpre-quoted-keywords](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/gpre-quoted-keywords). I'm happy to turn them into a firebird-qa test if gpre can be run there.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.
