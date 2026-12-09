# Review r7 - fafeca95ab (issue 5748)

Fresh reviewer, same inputs plus the draft PR text. Shortened from the returned text; scripts in [r7-sweep/](r7-sweep/).

**VERDICT: merge after fixes** - the code is right, no regression; the fixes are in the PR text.

## Read in source

An unknown source means at least one parameter is unknown, and `gen.cpp` posts "Data type unknown" for any input parameter still unknown, so the statement already fails on master; the only exception, a named parameter typed by a later use, is excluded by `FLAG_NAMED_PARAMS`, which is set while parameters are passed and can't mix with positional ones. Parameters already typed and typed again on the walk get the same descriptor, so `hasOldDesc` merges a type with itself. `makeFromList(unknown, T)` gives `T` nullable. `dsc sourceDesc` is zero-initialised.

## Findings

1. **should-fix (PR text, measured):** the NULL-branch bullet holds only for a searched CASE (a `ValueIfNode` chain). A simple CASE or DECODE goes through `DecodeNode`, whose values `(?, NULL)` or `(?)` make an unknown type, so the fix types them: `cast(case id when 1 then ? end as integer)` - master "Data type unknown", fix `LONG`, `('12')` returns 12. `cast(case when id = 1 then ? end as integer)` - `NULL` on both. Not a regression, but the two spellings now differ; say so.
2. **should-fix (PR text):** the sweep-scripts link points at an untracked folder - commit and push it before posting.
3. **nit (PR text, measured):** "goes through any node that passes it to its arguments, as a comparison does" - a comparison walks SUBSTRING, the CAST doesn't (SUBSTRING has its own type): `cast(substring(iif(1 = 1, ?, ?) from 1 for 2) as integer)` fails on both.
4. **nit (PR text):** the "about 2,850" count isn't checkable from the PR; placeholders still open.
5. **nit (style):** could fold `paramNode` into `if (const auto paramNode = ...)`, drop `source &&`; ASF's note refers to `makeDesc` being NULL. None blocks.
6. **No finding:** debug asserts and cached descriptors - no new `fb_assert`; children cache only `dtype_unknown` before the walk; nested NULL shapes come back right (`(12, 3)` returns 12); a 301-branch simple CASE inside a CAST prepares with 301 `LONG` parameters, master fails.

## Sweep

| | statements | prepare on master | changed |
|---|---|---|---|
| s7.sql × 4 configurations (NONE/NONE, WIN1252/UTF8, UTF8/WIN1252, dialect 1) | 100 each | 84-85 | 0 |
| ex.sql (values) | 19 | 8 | 0 |
| cs.sql × 2 charsets | 16 | 8 | 0 |
| walk.sql, nest.sql, big.sql | 23 | 2 | 0 |
| author's sweep.sql | 115 | 43 | 0 |
| firebird-qa script | 1 | - | fix matches, master HY004 |
