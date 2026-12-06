# LIST(DISTINCT) pads a multi-byte CHAR to its byte length (#8811)

**Upstream check (2026-12-06).** No upstream PR mentions #8811; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** Measured on master, UTF8 `CHAR(7)` values 'ab', 'cd', 'ab': `list(distinct u)` is 57 characters (`list(u)` is 23), each value padded to 28 - the column's byte length. LISTAGG(DISTINCT) the same. WIN1250 CHAR and UTF8 VARCHAR are fine.

**Cause (read in source).** `AggNode::execute` reads DISTINCT values back from the sort with `asb->desc`, whose length is the column's byte length; a value read from a record goes through `INTL_adjust_text_descriptor`, which cuts a multi-byte CHAR to its characters. The sorted path skipped it.

**Fix.** Each value read back gets a copy of the descriptor, adjusted with `INTL_adjust_text_descriptor` when it's CHAR (a copy, so the next value starts from the full length).

**Proof.** [test.py](list-distinct-char-padding/test.py), UTF8 connection:
- LIST(DISTINCT) and LISTAGG(DISTINCT) of UTF8 CHAR(7): 15; MAX/MIN(DISTINCT) keep CHAR(7)
- unchanged: LIST without DISTINCT, WIN1250 CHAR, UTF8 VARCHAR, COUNT(DISTINCT)
- [red 6/8](list-distinct-char-padding/red-2026-12-06.md) on master `9ee1900666`, [green 8/8](list-distinct-char-padding/green-2026-12-06.md)
- firebird-qa: the 183 LIST / DISTINCT tests (172 run) fail the same 14 as master

**Branch.** `fix/list-distinct-char-padding` (`19ccc64f96`), PR text in [PR.md](list-distinct-char-padding/PR.md), not posted.
