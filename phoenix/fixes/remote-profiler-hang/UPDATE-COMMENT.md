# #9407 update comment - posted 2026-12-07: https://github.com/FirebirdSQL/firebird/pull/9407#issuecomment-7487528921

Goes on https://github.com/FirebirdSQL/firebird/pull/9407 together with the push of the new commits (`fix/remote-profiler-hang`, tip `6f03113868` today). Andre reads it first.

---

I took this back through a stricter review before anyone spent time on it, and it found that the first version only closed half the race. The new commits finish the job; the net change is still in `src/common/ipc` plus three lines in `ProfilerManager.cpp`.

**What changed**

- `~IpcMessageReceiver` no longer destroys the shared signals at all, instead of taking the shared memory mutex first. A sender queued on that mutex could still get it afterwards and signal a destroyed mutex, and on Linux `pthread_cond_destroy()` waits forever for a waiter whose process died inside the wait (measured on glibc 2.39). The memory is unmapped and the file removed anyway.
- `IpcMessageSender::send()` checks `alive` once it holds the mutex, so it never touches signals that are gone or were never built - a reply to a client that has already left opens an empty file.
- The owner sets `alive` only after building the signals, with a release store.
- `initialize()` clears a file it takes over: on Linux `fallocate()` keeps a dead receiver's contents, `alive` included, and the next sender waited forever.
- `IpcSharedSignal::wait()` raises on a `pthread_cond_timedwait` error instead of looping, and builds its deadline with `std::chrono` as `SharedMemoryBase::mutexLock()` does.
- `ProfilerListener::watcherThread()` disconnects the chat server when it ends, so a client that hasn't delivered its request gets an error instead of hanging.

**Testing**

New unit tests `SendToGoneReceiverTest` and `SendToDeadReceiverFileTest` fail before the change (the first on macOS, the second on Linux) and pass after; all unit tests pass on macOS arm64, the IPC suites on Linux arm64, and the fork's CI runs them on every platform. firebird-qa `gh_8176` passes on SuperServer. It's skipped on POSIX Classic "because it hangs" - with the skip removed, on macOS Classic master hangs and this branch passes 3 of 3 in about 4 seconds. A script that starts and finishes 30 remote profiling sessions on another attachment: 30 of 30 in under a second on the branch, a hang on the first `FINISH_SESSION` on master in Classic. On Windows x64, which never had the hang, the same script passes 30 of 30 on master and on this branch, in SuperServer and in Classic.

**Not covered** - older than this PR, happy to take them on separately:

- A client already waiting for its reply when the listener dies still waits until it's cancelled, and a dead listener stays registered for the attachment's life.
- A `send()` cancelled through `idleFunc` after its message was taken leaves the flags one step out.
- A peer that is killed isn't noticed through `ownerPid`.
- Not destroying the process-shared objects: process memory is flat over 20,000 cycles on macOS; kernel-side state isn't measured.

The commit history shows the review rounds; I'm happy for it to be squashed on merge.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.
