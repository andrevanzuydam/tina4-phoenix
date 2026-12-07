# Plain blr_text / blr_varying items fail on NONE and OCTETS columns in 6.0 (#9222)

**Upstream check (2026-12-06).** No comments, no upstream PR. #8566 (for #8565) fixed silent truncation on the input side in `ExprNodes.cpp` and doesn't touch this. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** Measured on `sd-base` with a UTF8 attachment and a message item whose charset is the attachment's (`CS_dynamic`, 127). That is what the server makes of a plain `blr_text` / `blr_varying` from a wire driver, and the API gives the same by setting a column's charset to 127. The results:
- `varchar(40) character set none` holding 15 bytes: "string right truncation, expected length 10, actual 15"
- `char(4) character set octets`: "Malformed string"
- `cast('PRIMARY KEY' as char(11) character set none)`: "expected length 2, actual 11", the report's system-table case
- a Latin-1 byte sent into a NONE column: "Malformed string"

The report's own figures, embedded and remote alike.

**Cause (read in source).** Up to 5.0 `DsqlRequest::parseMetadata` reset `ttype_dynamic` to `ttype_none` for text items, with asfernandes's comment on why: clients that encode SQL_TEXT / SQL_VARYING as `blr_text` / `blr_varying`. `parseMetadata` went in #8145 (`11d5d59243`, user buffers used directly for #8082), and `DsqlDmlRequest::metadataToFormat`, which replaced it, keeps the dynamic charset. The engine then treats the item as UTF8: length in characters, bytes validated.

**Fix.** `metadataToFormat` does the reset again, comment and all. It builds both the input and the output formats, so this covers all three of the report's symptoms.

**Proof.** [test.py](dsql-dynamic-text-as-none/test.py) builds [dyntext.cpp](dsql-dynamic-text-as-none/dyntext.cpp) against the engine and runs it embedded and remote:
- NONE varchar, OCTETS char, the NONE system-style char, and a Latin-1 byte into NONE: the bytes as they are
- unchanged: a UTF8 column with the same item
- [red 2/10](dsql-dynamic-text-as-none/red-2026-12-06.md) on `sd-base`, [green 10/10](dsql-dynamic-text-as-none/green-2026-12-06.md)
- firebird-qa: NONE / OCTETS charset subset (166 tests), see PRS.md

**Branch.** `fix/dsql-dynamic-text-as-none` (`00bd630c5a`), PR text in [PR.md](dsql-dynamic-text-as-none/PR.md), not posted.

## Superseded - 2026-12-07

Upstream PR [#9223](https://github.com/FirebirdSQL/firebird/pull/9223) (mariuz, opened 2026-10-20, the day of the issue) fixes the same place. After review from Alex Peshkov (aafemt) it resolves `ttype_dynamic` to the text type of the old format - the column's real charset - and falls back to NONE when the old descriptor isn't text. That's better than ours, which always picks NONE. We missed the PR when we fixed the issue. Ours stays on its branch and won't be posted; the next step is running our `test.py` against #9223's branch, so we can back it with evidence.
