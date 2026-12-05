# isql -x breaks on a source that ends in a line comment (#2827)

**Problem.** When the source of a view, procedure, function, trigger, package or CHECK constraint ends in a `--` comment, `isql -x` prints the terminator on the comment's line. The comment swallows it, the next statement runs on, and the script doesn't replay. One such view also takes every statement after it down with it. Measured on master `9ee1900666`: 9 of 14 objects lost ([red](isql-extract-line-comment/red-2026-12-05.md)).

**Fix.** `SHOW_print_metadata_text_blob` already has `avoid_end_in_single_line_comment`, which adds a line break when `ISQL_statement_ends_in_comment` says so. Column and parameter defaults pass it; the eight places that print a source straight before a terminator didn't. They do now: view, procedure, function, both trigger forms, CHECK constraint, package header and body. Quoted external-engine bodies are left alone, and domain CHECKs already replay.

**Proof.** [test.py](isql-extract-line-comment/test.py): each object in its own database, extracted with the tree's own isql and replayed into a fresh one. 9 red on master, [green 14/14](isql-extract-line-comment/green-2026-12-05.md).

**Branch.** `fix/isql-extract-line-comment` (`ca0db3a816`), PR text in [PR.md](isql-extract-line-comment/PR.md), not posted.
