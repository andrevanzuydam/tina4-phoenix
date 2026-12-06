# Pull request draft - not posted

**Title:** Fix #7307 - RDB$ERROR and "Cannot transliterate character between character sets"
**From:** `andrevanzuydam/tina4-phoenix:fix/es-error-charset` (`bfd04a6f17`) **into** `FirebirdSQL/firebird:master`

---

Fixes #7307.

EXECUTE STATEMENT runs its statement through the internal API, and on an error `transliterateException` converts the status strings to the client charset. `ExtDS::Statement::raise` then re-raised that status as is, though inside the engine status strings are in the metadata charset - so with a WIN1251 connection, RDB$ERROR(MESSAGE) of a Cyrillic exception message failed with "Cannot transliterate character between character sets". A direct call, or a UTF8 connection, was fine.

The change: `JRD_transliterate` gets a `fromClient` direction (output buffer sized for growth), and `Statement::raise` uses it to convert an internal provider's error back to the metadata charset before re-raising. External data sources are left as they are.

## Testing

6 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/es-error-charset)) with WIN1251 and UTF8 connections: RDB$ERROR(MESSAGE) of a Cyrillic exception through EXECUTE STATEMENT and directly, and of an ASCII error through EXECUTE STATEMENT. On master the WIN1251 EXECUTE STATEMENT case fails; with the change all 6 pass, and the client still receives the message in its own charset.

firebird-qa: of the 227 tests with EXECUTE STATEMENT or RDB$ERROR, 216 run; they fail the same tests as master, plus core_2140, which fails on every branch cut from 36fcb9c344 (named parameters). Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
