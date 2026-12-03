# Why gpre reads quoted words as keywords in dialect 3

Issues: #791 (closes)
Build tested: 6.0.0.2535 (snapshot `d361290`, SuperServer, macOS arm64), and gpre built from `master` `182205ff3e` on this Mac
Status: **fix green** - `6c2136c3f3` on `fix/gpre-quoted-keywords`, pushed to the fork: 24 of 24 tests pass on a clean build, unit tests green, all 25 engine sources byte-for-byte unchanged ([red](gpre-quoted-keywords/red-2026-12-03.md), [green](gpre-quoted-keywords/green-2026-12-03.md)). Fork CI green on all 23 jobs ([run](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47127542344); the Android library job needed one re-run after Maven Central answered 429 Too Many Requests). Next: the comment on #791, then the PR - both read by Andre first.
Branches: `fix/gpre-quoted-keywords` (code, from `master`), `phoenix/fixes/gpre-quoted-keywords/` (test scripts)

## The issue

When gpre reads an embedded SQL file in dialect 3, it will first try and see whether every quoted word is one of its own keywords. The scanner strips the quotes and looks the word up in its symbol table (`src/gpre/gpre.cpp:2194-2207`). If the dialect is 1, the lookup is skipped and the word stays a string. If the dialect is 3, a quoted word that spells a keyword comes back marked as that keyword, and the parser will act on it.

That one fault shows up four ways, all measured - first on the snapshot, then by the tests on the source build:

- **C strings** - a string like `"DATABASE"` in plain C, outside `EXEC SQL`, breaks it. Ten of gpre's statement keywords in upper case do it: `"DATABASE"`, `"READY"`, `"FINISH"`, `"COMMIT"`, `"ROLLBACK"`, `"START_TRANSACTION"`, `"STORE"`, `"MODIFY"`, `"BASED_ON"`, `"EVENT_INIT"`. This is #791 as reported in 2002. Worse than the report: for `s = "READY";` (and `FINISH`, `COMMIT`, `ROLLBACK`, `START_TRANSACTION`) gpre reports **no error at all** - it swallows the string, writes statement code in its place, and the generated C won't compile ("expected expression").
- **Quoted identifiers** - a column legitimately named `"COUNT"` breaks `EXEC SQL SELECT "COUNT" INTO :v FROM T` with "expected left parenthesis in statistical function"; one named `"SELECT"` breaks with "expected FROM". gpre reads the column as the keyword.
- **Quoted aliases** - `SELECT "ORDER".ID … FROM T "ORDER"` fails with 'column "ORDER.ID" cannot be resolved'.
- **String literals** - `EXEC SQL SELECT … WHERE S = 'COUNT'` fails with "Invalid aggregate reference". A single-quoted string is never a keyword in any SQL dialect.

Columns named `"DATE"` and `"ORDER"`, the literal `'DATABASE'`, and a cursor named `"COUNT"` all work today - the parser only trips where the keyword fits the grammar at that spot. Lower-case strings and dialect 1 always pass.

I believe we've found the cause, and it isn't only the scanner. A quoted word can come back as a keyword in four places:

- `gpre.cpp:2200-2207` - the scanner sets `tok_keyword` for any quoted token in dialect 3.
- `msc.cpp:285-297` - `MSC_match()` has a fallback: if a token has no keyword, it walks the symbol's collision chain for a keyword with the same spelling and promotes the token anyway. Clearing `tok_keyword` alone wouldn't be enough.
- `sqe.cpp:271-272` - the alias check treats any token whose symbol is a keyword as "not an alias", so a quoted alias like `"ORDER"` would still be refused.
- `sql.cpp:5762-5766` and `5800-5804` - cursor-name lookups re-run the same keyword assignment after resolving the name. A cursor named `"COUNT"` works today, so these may need no change; the tests will say.

## Why it's worth fixing

- **It's real, if niche.** gpre is the embedded SQL preprocessor for C and COBOL programs. Few people write new gpre code, but the ones who still run it hit this on any dialect 3 database, and dialect 3 has been the default for new databases for a long time. The quoted-identifier and string-literal symptoms are worse than the C-string one: they break ordinary SQL, not just odd C code.
- **The fix is small and stays inside gpre.** Four call sites, no engine change, no wire or file format change - the kind of first contribution that's easy to review and easy to trust.
- **The engine build doesn't depend on it.** Firebird's own 28 `.epp` files are preprocessed by gpre, but in dialect 1, so the fix can be checked against them for "nothing changed" without risk to the build.

## Possible solutions

1. **Quoted tokens are never keywords** - in the scanner, give every quoted token `KW_none` and a symbol that skips keyword entries (walk `sym_homonym` past `SYM_keyword`); in `MSC_match()`, don't promote a quoted token; apply the same rule at the two cursor-name sites. Matches the SQL standard: a delimited identifier is an identifier, a string is a string. **This is the one we'd take.**
2. **Only skip the lookup outside `EXEC SQL`** - fixes the C-string symptom but leaves `"COUNT"` columns and `'COUNT'` literals broken.
3. **Strip keyword-ness only for single-quoted strings** - fixes literals, leaves identifiers and C strings broken.

## How we plan to fix it

1. Andre reads this brief.
2. Build `master` on this Mac for the first time (CI's macOS recipe in the `firebird-phoenix` skill) and record what it actually took.
3. Write the tests below and watch them fail on that build.
4. Cut `fix/gpre-quoted-keywords` from `master` and patch the four sites: `gpre.cpp` (scanner), `msc.cpp` (`MSC_match`), `sql.cpp` (two cursor lookups); `sqe.cpp` follows from the scanner change - check it rather than assume.
5. Tests go green; the controls stay green; the 25 engine sources gpre generates on macOS are byte-for-byte identical to before (`epp-baseline.sh compare`; the baseline was saved from the unpatched build).
6. Push the branch - the fork's CI builds Linux, Windows, macOS and Android.
7. Andre reads and posts the drafted comment on #791 (already on `triage/791`), then a small PR: "Fix #791 - GPRE bug with dialect 3 database", disclosed as AI-assisted.

## Tests we'll write first

**Fails today, passes after** - each case preprocessed with `gpre -c -sql_dialect 3`, then compiled with clang, linked against `libfbclient` and run against a test database:

- **C strings:** the ten keywords above inside `strcmp(s, "...")` - gpre exits 0 and the string reaches the generated C unchanged.
- **Quoted identifiers:** table `T` with columns `"COUNT"`, `"DATE"`, `"ORDER"`, `"SELECT"`; `SELECT "COUNT" INTO :v FROM T` (and the others) preprocesses, and the program fetches the value stored in that column.
- **String literals:** `WHERE S = 'COUNT'` preprocesses, and the program finds the row where `S` is `COUNT`.
- **Quoted alias and cursor:** `SELECT X."ID" FROM T "ORDER"`-style alias and a quoted cursor name preprocess and run.

**Must not change:**

- Dialect 1 - every case above behaves exactly as today.
- Unquoted keywords still work as keywords: `READY`, `COMMIT`, `SELECT COUNT(*)`, `DATABASE DB = …`.
- The engine's own `.epp` files: the 25 generated on macOS are byte-for-byte identical before and after the patch (`gpre-quoted-keywords/epp-baseline.sh`).

**Upstream:** firebird-qa has no gpre tests at all - its tests drive isql, gbak and friends, and gpre isn't one of the tools it exposes. Offering a `tests/bugs/gh_791_test.py` means asking Pavel Zotov whether gpre (and a C compiler) belong in the QA environment. Until then the scripts live in `phoenix/fixes/gpre-quoted-keywords/`.

## Not known yet

- **Whether any gpre feature relies on a quoted keyword today** - theory: no, because the SQL standard forbids it, but the full test run in step 5 is what settles it.
- **COBOL** - gpre also emits COBOL; the patch is in the shared scanner, so it should cover COBOL too, but we can't compile COBOL here. The draft will say so.
- **The build** - Firebird hasn't been built on this Mac yet; step 2 will tell.
