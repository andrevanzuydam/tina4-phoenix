# #9280 - review pack for Andre (first upstream contribution under the gate)

**In review with Andre** (unparked 2026-12-07, metrics rerun with the new client build). Nothing here is posted. Read the code, the PR text and the proof; nothing goes upstream until you say so.

## Why this one

- **Wrong results, silently.** With `ParallelWorkers` above 1, an expression or partial index built by a session with a non-default time zone or DECFLOAT rounding misses rows: 11,424 of 30,000 in our test, on master, with 4 or 8 workers.
- **Released versions too.** The same parallel index code is in `v5.0-release` (read in source, not run).
- **Nobody's on it.** No upstream PR, open or closed, and no maintainer comment on the issue (checked again 2026-12-07 afternoon; upstream hasn't touched `idx.cpp` since our base).
- **Small.** One file, 12 lines added and 1 changed, using the file's own helper.
- Shortlisted and set aside: #9222 (mariuz already has the better fix in review as #9223), #739 (bigger, touches the stack check on every evaluation - a design conversation), #9101 (wrong blob data, but a 6.0-only path).

## The code

Branch `fix/parallel-index-session-settings`, net diff against master `36fcb9c344` (three commits, upstream squashes them; still merges clean on today's `upstream/master`):

```diff
diff --git a/src/jrd/idx.cpp b/src/jrd/idx.cpp
index d7445a48cd..81dc43a0d2 100644
--- a/src/jrd/idx.cpp
+++ b/src/jrd/idx.cpp
@@ -449,7 +449,9 @@ public:
 		m_items(*m_pool),
 		m_stop(false),
 		m_countPP(0),
-		m_nextPP(0)
+		m_nextPP(0),
+		m_timeZone(tdbb->getAttachment()->att_current_timezone),
+		m_decStatus(tdbb->getAttachment()->att_dec_status)
 	{
 		Attachment* att = tdbb->getAttachment();
 
@@ -683,6 +685,9 @@ private:
 	volatile bool m_stop;
 	ULONG m_countPP;
 	ULONG m_nextPP;
+	// The creator's session settings, which the workers build their keys with
+	const USHORT m_timeZone;
+	const DecimalStatus m_decStatus;
 };
 
 bool IndexCreateTask::handler(WorkItem& _item)
@@ -704,6 +709,12 @@ bool IndexCreateTask::handler(WorkItem& _item)
 
 	Database* dbb = tdbb->getDatabase();
 	Attachment* attachment = tdbb->getAttachment();
+
+	// A worker attachment comes from the pool with its own session settings.
+	// Build the keys in the creator's time zone and DECFLOAT rounding.
+	AutoSetRestore timeZone(&attachment->att_current_timezone, m_timeZone);
+	AutoSetRestore decStatus(&attachment->att_dec_status, m_decStatus);
+
 	jrd_rel* relation = MetadataCache::getVersioned<Cached::Relation>(tdbb, m_creation->relation->getId(), CacheFlag::AUTOCREATE);
 
 	index_desc* idx = &item->m_idx;
```

## Review, round 1 (independent reviewer, given only the diff and the issue)

The first version saved the worker's settings in `Item::init()`, restored them in `~Item()`, and kept a flag between the two (30 lines). The reviewer found:

- **Correct on every path** - init failing, exceptions, reuse of an item, the creator's own item, restore before the attachment goes back to the pool. Thread safety holds: the worker owns the attachment while it works (confirmed in source).
- **Cleaner shape available:** one `AutoSetRestore` pair in `handler()`, exception-safe by construction, removing the flag and both saved members. **Done** - that's the code above.
- **Style:** mixed initialisation (constructor body vs default member initialisers), a redundant `Firebird::` prefix, comment lines near 100 columns, an issue number in a code comment. **All fixed** in the rewrite.
- **Design, out of scope:** an index expression that depends on the session is still evaluated in whichever session touches a row later (DML, garbage collection, sweep workers). Named in the PR under "Not covered".

## Review, round 2 (fresh reviewer, net diff of the rewrite)

A fresh reviewer, given only the net diff and the issue, as the strictest core developer would read it. Verdict: **merge as is on code grounds**, with no correctness or thread-safety findings (confirmed in source):

- Nothing evaluates before the guards: `Item::init()` only takes the attachment, starts the transaction and creates the sort. Every compile and evaluation sits after them, the intermediate garbage collection inside the handler included.
- Every way out restores the values, the early `return true` and the outer `catch` included, and before the attachment's sync is released.
- On the creator's own item, writing back the same values is harmless, and only one thread uses an item at a time.
- `const` members are fine (the task holds a `Mutex`, so it's never copied), the initialiser order matches the declarations, and the lines are under 80 columns.
- The same code is in `v5.0-release`; the patch applies there as is (C++17, same `AutoSetRestore` form already used in 5.0's `tpc.cpp`).

It asked for three things:
- **A firebird-qa test - done:** `tests/bugs/gh_9280_test.py` on the firebird-qa fork (`fix/gh-9280-test`), in their isql style. Master **fails** (each index finds 11,424 of 30,000), the fix **passes** - [red](qa-test-red-2026-12-07.log), [green](qa-test-green-2026-12-07.log).
- **One comment above both members - done** (`95fb81da24`).
- **A 5.0 backport note and the sweep gap - in the PR text.**

Checked against the core team's style, read from about 630 of their review comments (claude-skills `firebird-phoenix/references/coding-style.md`): the file's own helper, no `Firebird::` prefix, initialisation over assignment, `const`, tabs, under 80 columns, comments say why.

## Code metrics and Carbonah, before and after

Measured 2026-12-07 with the metrics client built from tina4stack PR #176 (C/C++ support from #175 plus the engine-review fixes, CI green, not merged yet) and Carbonah built from `feat/c-cpp-lint-rules` (`d3fe503`). Both tools learned C and C++ for this; Firebird `src` parses with 3.77% of lines damaged, idx.cpp 0.08%.

| `src/jrd/idx.cpp` | master `36fcb9c344` | fix `95fb81da24` |
|---|---|---|
| Lines of code | 1,649 | 1,655 |
| Functions | 57 | 57 |
| Total / average complexity | 382 / 6.7 | 382 / 6.7 |
| `IndexCreateTask::handler` complexity / lines | 61 / 244 | 61 / 246 |
| `IndexCreateTask::IndexCreateTask` complexity / lines | 15 / 38 | 15 / 40 |
| Halstead volume | 55,352.80 | 55,718.23 |
| Maintainability index | 0.0 | 0.0 |
| Offenders | 20 (3 error, 17 warn) | the same 20 - only line numbers and the file's line count move |
| Carbonah lint findings | 0 | 0 |

Rerun the same day on the released tools, the metrics client 3.8.118 (with #175 and #176 merged) and Carbonah 0.4.0: the numbers above hold. The release counts offenders a little differently, so both files now show 22, five of them duplicated blocks; the list is the same on each side, only line numbers move. Carbonah still finds nothing.

The fix adds no branches: complexity doesn't move anywhere in the file, and no offender is new. The maintainability index is the formula's floor for a file this size, before and after. `handler` was already the file's most complex function; we add two lines to it and no paths.

## Proof

- Test (`test.py`, now 1, 4 and 8 workers): master `36fcb9c344` **9/15**, fix **15/15** - [red](red-2026-12-07.md), [green](green-2026-12-07.md).
- firebird-qa, full suite, master and fix built from the same base and run side by side:

| Config | master `36fcb9c344` | fix | Failing only with the fix |
|---|---|---|---|
| `ParallelWorkers = 4` | 81 failed of 3,232 | 79 failed | **none** (master alone fails `core_5075` and the timing test `gh_8219`) |
| `ParallelWorkers = 1` (QA default) | 80 failed | 82 failed | `core_5995`, `gh_8219` - both **pass on both builds run alone** |

- `core_5995` counted 4 trace sessions instead of its own 2: earlier tests had left traces open on that server.
- `gh_8219` is a CPU timing ratio (0.346 against a 0.33 limit), taken while two suites shared the machine.
- `gh_7304` fails the same way on master and on the fix with 4 workers (the trace never shows the sweep's workers attaching); it's on master's own failing list too.
- The first master run with 4 workers was cut short by a stuck server (refusing logins from 05:36); it was force-stopped, and the complete rerun is the 81 above.
- **Linux arm64** (Ubuntu 24.04 in Docker, clang, upstream CI's Ubuntu recipe), master `36fcb9c344` and the fix built side by side, the firebird-qa test's SQL run embedded ([scripts and output](linux-2026-12-07/)): master's indices find **11,424 of 30,000** with 4 and with 8 workers, the fix finds **30,000** in every count. The same numbers as macOS.
- **Windows x64** (Windows 11), master snapshot `6.0.0.2550-7c2e0f5` and the fork CI build of the fix (`95fb81da24`, run 47741383272), [gh9280.sql](gh9280.sql) run embedded with 4 workers ([output](windows-2026-12-07/)): master's indices find **11,424 of 30,000**, the fix finds all 30,000.
- **Fork CI** ([run 47741383272](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47741383272), `95fb81da24`): 21 jobs green - Linux x86/x64/arm32/arm64 and Alpine, Windows x86/x64/arm64 (MSVC and Docker), Android, and the Ubuntu x64 clang job, which also runs the unit tests. The two macOS jobs are still waiting for GitHub runners; the local arm64 builds above stand in.

## The PR text

# Pull request draft - not posted

**Title:** Fix #9280 - Parallel index creation with non-default session settings causes wrong SELECT, UPDATE and DELETE results
**From:** `andrevanzuydam/tina4-phoenix:fix/parallel-index-session-settings` (`95fb81da24`) **into** `FirebirdSQL/firebird:master`

---

Fixes #9280.

With `ParallelWorkers` above 1, an expression or partial index built by a session with a non-default time zone or DECFLOAT rounding gets part of its keys wrong, and later SELECT, UPDATE and DELETE miss rows. The extra workers take attachments from `WorkerAttachment`'s pool and evaluate the expression in those attachments' own default session. This change has every worker use the creator's time zone and DECFLOAT settings, and gives the pooled attachment its own values back afterwards.

**A note from me first.** I've used Firebird since before 1.0 - I started the moment the community forked InterBase, and helped with the documentation in the early days. I've decided to put some of my AI tokens towards the issues, working through them from the oldest to the newest, testing each one and suggesting a close where a fix has been found. I don't want to flood you with PRs, but I can commit to two or three a week. Please let me know whether this is a help or a hindrance.

## Fix

- `IndexCreateTask` keeps the creator's `att_current_timezone` and `att_dec_status`, set in its initialiser list.
- `IndexCreateTask::handler()` sets them on the worker's attachment with two `AutoSetRestore`s for the length of each work item, so the pooled attachment gets its own values back on every way out, exceptions included.
- On the creator's own work item the values are already its own, so nothing changes there.

## Testing

[Test on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/parallel-index-session-settings), embedded: a session at `+12:00` and DECFLOAT `DOWN` builds indices on `cast(z as timestamp)` and `cast(d as integer)`, plus a partial index `where cast(d as integer) = 2`, over 30,000 rows on 3 pointer pages.

| | master | this branch |
|---|---|---|
| 1 worker | each index finds 30,000 of 30,000 | 30,000 |
| 4 workers | each index finds 11,424 of 30,000 | 30,000 |
| 8 workers | each index finds 11,424 of 30,000 | 30,000 |
| Default session building the same indices with 4 workers, after the run above | matches | matches |

The test is 9/15 on master at `36fcb9c344` and 15/15 with the change. On Linux arm64 (Ubuntu 24.04, clang) the same SQL gives the same numbers: 11,424 on master with 4 and 8 workers, 30,000 with the change. The same check as a firebird-qa test, `tests/bugs/gh_9280_test.py`, is on [my firebird-qa fork](https://github.com/andrevanzuydam/firebird-qa/tree/fix/gh-9280-test) - it fails on master and passes with the change; I can open it as a PR there too.

firebird-qa, full suite on macOS arm64, master at the same base and this branch run side by side: with `ParallelWorkers = 4`, master fails 81 of 3,232 tests and this branch 79, and no test fails only with the change. With the default `ParallelWorkers = 1`, master fails 80 and this branch 82; the two extra (`core_5995`, `gh_8219`) pass on both builds when run alone - a trace session left open by an earlier test, and a CPU timing ratio taken while two suites shared the machine.

The parallel index code is the same in `v5.0-release` and the patch applies there as is (read in source), so 5.0 should have the same bug. I haven't built or run 5.0; I'm happy to send the backport as its own PR.

Not covered: this makes a parallel build give the same keys as a serial one. An index expression that depends on the session is still evaluated in whichever session touches the row later - user DML and garbage collection in their own settings, sweep workers in their pooled defaults (read in source, `vio.cpp`). That's a wider design question, and I've left it alone here.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.
