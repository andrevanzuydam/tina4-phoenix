# EXCEPTION with a non-ASCII replacing message fails on a NONE connection (#5988)

**Upstream check (2026-12-06).** No upstream PR covers it and #5988 (2018) has no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** On a NONE connection (database NONE too) `exception ex_1 'Nägin vaeva küll'` fails with "Malformed string", while `exception ex_1` with its stored message 'Üldse ei tööta!' and `exception ex_2 using ('Nägin')` work. The same with the message in a variable.

**Cause (read in source).** `ExceptionNode::setError` converts the replacing message to `CS_METADATA` (UTF8); bytes from a NONE connection aren't valid UTF-8, so the conversion fails. The stored message is passed on as stored, and the USING parameters are converted to `ttype_none`, with a comment saying so.

**Fix.** The replacing message is converted to `ttype_none` too.

**Proof.** [test.py](exception-message-none/test.py), each script in its connection's encoding:
- NONE connection: the issue's literal, from a variable; unchanged stored message, USING parameter, ASCII
- UTF8 connection (☃) and WIN1252 connection to a UTF8 database (café, override and USING) show the same text as before
- red 6/8 on upstream `36fcb9c344`, [green 8/8](exception-message-none/green-2026-12-06.md)
- firebird-qa: the 68 tests creating exceptions fail the same 4 as master

**Branch.** `fix/exception-message-none` (`3c6fc66cc8`), PR text in [PR.md](exception-message-none/PR.md), not posted.
