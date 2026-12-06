# RDB$ERROR(MESSAGE) fails after an error inside EXECUTE STATEMENT (#7307)

**Upstream check (2026-12-06).** No upstream PR mentions #7307; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** WIN1251 database and connection. A procedure raises an exception with the message 'Исключение'. Called directly, a WHEN ANY handler reads it with RDB$ERROR(MESSAGE); called through `execute statement 'execute procedure ...'`, the handler fails: "Cannot transliterate character between character sets". A UTF8 connection works both ways.

**Cause (read in source).** The engine keeps status strings in the metadata charset (UTF8), and RDB$ERROR(MESSAGE) labels them UTF8. EXECUTE STATEMENT runs its statement through the internal API, whose error path (`transliterateException` > `JRD_transliterate`) converts the strings to the client charset. `ExtDS::Statement::raise` re-raised them unchanged, so WIN1251 bytes were read as UTF8.

**Fix.** `JRD_transliterate` takes a direction (`fromClient`, room for the text to grow), and `Statement::raise` converts an internal provider's error back before re-raising it. External data sources are untouched.

**Proof.** [test.py](es-error-charset/test.py), WIN1251 database, WIN1251 and UTF8 connections:
- RDB$ERROR(MESSAGE) of the Cyrillic exception through EXECUTE STATEMENT and directly
- an ASCII error (divide by zero) through EXECUTE STATEMENT
- [red 5/6](es-error-charset/red-2026-12-06.md) on master `9ee1900666`, [green 6/6](es-error-charset/green-2026-12-06.md)
- firebird-qa: the 227 ES / RDB$ERROR tests (216 run) fail the same as master plus core_2140 (base drift from 36fcb9c344)

**Branch.** `fix/es-error-charset` (`bfd04a6f17`), PR text in [PR.md](es-error-charset/PR.md), not posted.
