# A UDR in an expression index crashes the garbage collector (#6843)

**Upstream check (2026-12-06).** No upstream PR or commit mentions #6843; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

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
