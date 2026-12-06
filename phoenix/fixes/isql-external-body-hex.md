# `isql -x` loses an external routine's hex body (#6535)

**Upstream check (2026-12-06).** No upstream PR mentions #6535 or CORE-6293; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `create procedure ... external name '...' engine udr as x'000100'` is extracted as `AS ''`, so the replayed procedure has no body. A function body `x'410A00'` comes back as `x'410A'`, its zero byte gone. Trigger bodies are written as quoted control bytes.

**Cause (read in source).** extract.epp prints an external body inside quotes with `SHOW_print_metadata_text_blob`, which treats each segment as a C string and stops at the first zero byte. Nothing writes the hex form back.

**Fix.** `SHOW_print_external_body` reads the whole body; with control bytes (other than tab, newline, return) it writes `x'...'`, otherwise the quoted text with quotes doubled. Procedures, functions and both trigger kinds use it.

**Proof.** [test.py](isql-external-body-hex/test.py): extract, replay into a new database, compare bodies byte for byte:
- procedure `x'000100'`, function `x'410A00'`, trigger `x'0102'`
- unchanged: a text body with a quote, a procedure with no body, the script replaying without errors
- [red 4/6](isql-external-body-hex/red-2026-12-06.md) on master `9ee1900666`, [green 6/6](isql-external-body-hex/green-2026-12-06.md)
- firebird-qa: the 112 extract tests (105 run) fail the same 5 as master

**Branch.** `fix/isql-external-body-hex` (`9d698eb7e1`), PR text in [PR.md](isql-external-body-hex/PR.md), not posted.
