# A UDR in an expression index crashes the garbage collector (#6843)

**Upstream check (2026-12-06), wrong - corrected 2026-12-15.** hvlad's PR [#6844](https://github.com/FirebirdSQL/firebird/pull/6844) "Fixed bug GH-6843" has been open since 2021-06-04, changes requested, 13 comments; the 2026-12-06 search looked for "#6843" and missed "GH-6843". Ours is held: a core developer's open PR is a design question, so the next step is reading its review thread, not posting a second fix. Earlier text: `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** An index computed by a UDR (`mult(a, 2)` from udrcpp_example). After an UPDATE and a DELETE of every row, the server's garbage collector thread removes the old index keys and evaluates the UDR. Measured on SuperServer `36fcb9c344`: the server dies with SIGSEGV. The macOS crash report has the issue's stack: `Database::garbage_collector` > `IDX_garbage_collect` > `UdfCallNode::execute` > `ExtEngineManager::getEngineAttachment` > `ExternalContextImpl::ExternalContextImpl` > `MasterImplementation::registerAttachment` > `YAttachment::YAttachment` (address 0x8).

**Cause (read in source).** `ExternalContextImpl`'s constructor registers the attachment's provider and interface with the master interface. The garbage collector runs in a system attachment that has neither, and `YAttachment` dereferences the null provider.

**Fix.**
- `ExternalContextImpl` registers only when the attachment has a provider (new `Attachment::hasProvider()`, since `getProvider()` asserts) and an interface; otherwise the routine runs without an external attachment.
- `setTransaction` registers a transaction only when there's an external attachment.
- `getAttachment` and `getTransaction` return null instead of dereferencing one.

**Proof.** [test.py](udr-system-attachment/test.py), starts its engine's server:
- the UDR in an index lookup and in a SELECT
- the garbage collector after UPDATE and DELETE of 20,000 rows: server alive, database usable
- [red 2/4](udr-system-attachment/red-2026-12-06.md) on upstream `36fcb9c344` (server crash), [green 4/4](udr-system-attachment/green-2026-12-06.md)
- firebird-qa: the 171 UDR, computed and garbage collection tests (162 run) fail the same 11 as master

**Branch.** `fix/udr-system-attachment` (`2ee5a548cd`), PR text in [PR.md](udr-system-attachment/PR.md), not posted.
