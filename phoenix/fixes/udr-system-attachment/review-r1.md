# Review r1 - udr-system-attachment (#6843)

Branch `origin/fix/udr-system-attachment`, net diff against `merge-base(origin/fix/udr-system-attachment, upstream/master)`: `src/jrd/Attachment.h` (+5), `src/jrd/ExtEngineManager.cpp` (+15 -5).

## Upstream status - read this first

**Upstream PR #6844 ("Fixed bug GH-6843 : Crash when UDR is used by system attachment, for ex. Garbage Collector", branch `work/gh-6843`, by hvlad) is OPEN since 2021-06-04.** It is a superset of this change: the same guard in the `ExternalContextImpl` constructor, the same guard in `setTransaction`, plus (a) an error raised from `getAttachment`/`getTransaction` instead of a null return, (b) `dbb->dbb_extManager.closeAttachment(tdbb, attachment)` added to the garbage collector teardown in `vio.cpp`, (c) the `getProvider()` assert relaxed for `ATT_system` instead of a new accessor.

The review thread has stalled on design, not on the crash:
- asfernandes requested changes: "We need special error code so UDR may know why it was not possible to get the attachment."
- hvlad himself says the patch is not enough: `IDX_garbage_collect` ignores key-evaluation errors (`idx_e_conversion` -> `continue`, idx.cpp ~1450), so a UDR that needs the attachment fails silently and the old index keys are never removed. He proposes a UDR declaration ("does not require current context") checked at run time, and prohibiting undeclared UDRs in expression indexes / computed fields.
- Alternatives on the table: GC through a non-system attachment (hvlad, asfernandes), a shared PUBLIC-rights attachment in DBB (AlexPeshkoff), forcing cooperative GC of expression indexes (aafemt). FB/Java needs the attachment to load classes, so "return null" breaks it.

A second PR for the same issue that does less than the core developer's open PR, and ignores the review objections on it, will not be merged. The useful contribution here is on #6844 / firebird-devel (e.g. a reproducer, or a vote for one of the designs), not a new PR.

## Findings

### 1. blocker - the GC attachment's engine context is never closed: leak + debug assert at shutdown
`src/jrd/vio.cpp:6017` (GC teardown, untouched) / `src/jrd/ExtEngineManager.cpp:1679`

Before this change the path crashed, so nobody noticed. Now the garbage collector's first UDR call goes through `getEngineAttachment(tdbb, engine)`, which creates an `EngineAttachmentInfo` + `ExternalContextImpl` keyed by `(engine, GC attachment)` in `enginesAttachments`, and calls `engine->openAttachment()`. User attachments remove theirs in `release_attachment` (`jrd.cpp:7844` `closeAttachment`); the GC thread never calls `closeAttachment`. Consequences:
- `~ExtEngineManager` does `fb_assert(enginesAttachments.count() == 0)` - a debug build asserts at database shutdown whenever the GC ran a UDR (the test was run on a release build, so it can't see this).
- Release build: the `EngineAttachmentInfo`/`ExternalContextImpl` leak; `engine->closeAttachment()` is never called for the context `openAttachment()` was called on (UDR engine per-attachment state leaks); the engine plugin is never released by the "no one uses it" branch of `closeAttachment`.
- The leaked context keeps `internalAttachment` and a `miscInfo` map allocated from the GC attachment's `att_pool`, both dangling once `SysStableAttachment` destroys the attachment.

Change: add `dbb->dbb_extManager->closeAttachment(tdbb, attachment);` in `Database::garbage_collector` after `Monitoring::cleanupAttachment(tdbb);` (exactly what #6844 does). `ExternalContextImpl::~ExternalContextImpl` and `closeAttachment` must then also be safe with `externalAttachment == nullptr` (the destructor already is).

### 2. blocker (upstream design) - `getAttachment`/`getTransaction` return null with no error
`src/jrd/ExtEngineManager.cpp:705`, `:714`

`IExternalContext::getAttachment` has never returned null; every existing UDR (and the UDR C++ wrappers, FB/Java) dereferences the result. Returning null without touching `status` moves the SIGSEGV from `YAttachment` into the UDR - same server crash in SuperServer, just a different frame. asfernandes' review on #6844 asks for an error with a dedicated code. Concrete change: set the status, e.g.
```cpp
if (!externalAttachment)
{
	Arg::Gds(isc_<new_code>).copyTo(status);	// or raise(); the cloop dispatcher catches it
	return nullptr;
}
```
with a new message in `src/include/firebird/impl/msg/jrd.h` ("system attachment has no external attachment / routine cannot access the current connection"). The message code is a design decision for the core team, which is why this belongs on #6844.

### 3. should-fix - silent loss of index garbage collection
`src/jrd/idx.cpp` `IDX_garbage_collect` (untouched)

With the change, a UDR that calls `getAttachment` during GC (after finding 2 is fixed: gets an error) makes `key.compose` fail; the error path for expression evaluation is skipped as `idx_e_conversion`, so the going keys stay in the index forever with no log entry. hvlad named this as the reason #6844 is not complete. At minimum the PR description must state this limitation; the real fix is the design question above.

### 4. should-fix - the test does not cover the case the reviewers care about
`phoenix/fixes/udr-system-attachment/test.py`

It is a good red/green for the crash (2/4 on master, 4/4 with the fix), but `udrcpp_example!mult` never calls `getAttachment`, so it can't show finding 2 or 3, and it runs a release server, so it can't show finding 1. Add a case with a UDR that calls `context->getAttachment()` in an expression index (in the example library only the triggers in `examples/udr/Triggers.cpp` call `getAttachment`, so no example *function* does - one would have to be built for the test) and check both server survival and `firebird.log`. For upstream a firebird-qa test is needed (none exists for 6843 - `grep -rn 6843` in firebird-qa/tests finds only unrelated numeric literals); it would need SuperServer (GC thread) and the `udrcpp_example` library, as `bugs/core_5366_test.py` and friends already use.

### 5. nit - new accessor vs relaxing the assert
`src/jrd/Attachment.h:815`

A core developer would not add `hasProvider()` for a single call site; hvlad's version relaxes `getProvider()` to `fb_assert(att_provider || (att_flags & ATT_system))` and tests the returned pointer. If kept, the nested `if` collapses into one: `if (const auto provider = ...getProvider(); provider && (iface = ...getInterface()))` - or simply follow #6844.

### 6. nit - siblings
Other `Attachment::create(dbb, nullptr)` system attachments (`cch.cpp:2973`, `:3122` - cache writer/reader) don't evaluate expressions, so they can't reach `ExternalContextImpl`; parallel worker attachments (`WorkerAttachment.cpp:88`) get a provider. In Classic/SuperClassic GC is cooperative inside the user attachment. So the GC thread is the only reachable sibling - no missed call site, but say so in the PR so the reviewer doesn't have to check.

## Checks summary
1. Fixes the crash on the reported path: yes. Partial: leaks/asserts on GC teardown (1), null-return crash moves into UDRs (2).
2. Threads: the GC thread owns its attachment; `enginesAttachments` is shared per Database under `enginesLock` - the stale entry (1) lives there.
3. Siblings: none reachable (6).
4. Behaviour change: `getAttachment` can now return null - an API contract change, undocumented; no firebird-qa test pins it.
5. Style: see 5; #6844 is the shape upstream wants.
6. Test: red/green for the crash only; firebird-qa test needed.
7. Upstream: **open PR #6844 by hvlad, same fix plus more, blocked on design.**

VERDICT: drop
