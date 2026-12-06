# Pull request draft - not posted

**Title:** Fix #6843 - Crash when UDR is used by system attachment, for ex. Garbage Collector
**From:** `andrevanzuydam/tina4-phoenix:fix/udr-system-attachment` (`2ee5a548cd`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6843.

When the garbage collector removes keys of an index computed by a UDR, it evaluates the UDR in its system attachment. `ExternalContextImpl` registers that attachment with the master interface, but a system attachment has no provider and no interface, and `YAttachment`'s constructor crashes on the null provider. Still the case on master: SuperServer dies with the stack in the issue.

The change: register only when the attachment has a provider (a new `Attachment::hasProvider()`, as `getProvider()` asserts) and an interface. Without them the routine runs with no external attachment: `setTransaction` doesn't register a transaction, and `getAttachment` / `getTransaction` return null rather than dereferencing one.

## Testing

4 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/udr-system-attachment)) on SuperServer: the UDR in an index lookup and a SELECT, then UPDATE and DELETE of 20,000 rows and the garbage collector run - server alive and the database usable. On master the server crashes (2 fail); with the change all 4 pass.

firebird-qa: of the 171 tests with UDRs, computed columns or garbage collection, 162 run; they fail the same 11 tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
