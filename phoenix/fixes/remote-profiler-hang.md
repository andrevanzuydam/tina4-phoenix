# Why a remote profiler call hangs on macOS

Issues: none open - firebird-qa's gh_8176 test (#8176, fixed in 2024) hangs again on macOS since the IPC rewrite in #8703 (2025-08-26)
Build tested: master `182205ff3e`, macOS arm64, SuperServer
Status: **posted** as [#9407](https://github.com/FirebirdSQL/firebird/pull/9407) - **fix green** - `f40508a87d`, `e7a185deb3` on `fix/remote-profiler-hang`; fork CI green on all 23 jobs. Fix first, the PR is the proposal.
Results: [remote-profiler-hang/results-2026-12-04.md](remote-profiler-hang/results-2026-12-04.md)

## The issue

`RDB$PROFILER.START_SESSION(..., <attachment id>)` and the other calls on another attachment talk to that attachment through `IpcChat`: the caller creates an `IpcChatClient`, sends a request, waits for the reply, and destroys the client. The other attachment's `ProfilerListener` thread receives the request and replies with `sendTo()`, an `IpcMessageSender` on the client's shared memory.

When the client has its reply it destroys its receiver, and `~IpcMessageReceiver` destroys the two `IpcSharedSignal`s - pthread mutex and condition variable - in its shared memory. The listener's `sendTo()` may still be inside `send()`, waiting on the sender signal for the acknowledgement it has just been given. On macOS a destroyed pthread mutex can't be locked again: `pthread_mutex_lock` fails, the listener thread logs "Error in profiler watcher thread ... pthread_mutex_lock failed" and exits. The next remote call sends into a mailbox nobody reads, and `send()` has no time limit, so it waits forever. glibc doesn't poison a destroyed mutex, so Linux gets away with it.

A second bug widens the window: `IpcSharedSignal::wait()` passes the current time as `pthread_cond_timedwait`'s absolute deadline and never adds the timeout, so every wait times out at once and the 500 ms wait loops spin. That one costs CPU on every POSIX platform.

## Why it's worth fixing

- A hung remote profiler call hangs the attachment that made it, and it can't be cancelled.
- firebird-qa's gh_8176 hangs a whole local QA run on macOS - it did on ours.
- The spin wastes a core while any IPC chat waits, on Linux too.

## What we did

- `IpcSharedSignal::wait()` adds the timeout to the current time, exactly as `SharedMemoryBase::eventWait()` does.
- `~IpcMessageReceiver` takes the shared memory mutex before destroying the signals. Senders hold that mutex for the whole `send()`, so destroying waits until no sender is inside. A sender stuck waiting still leaves within one timeout, because `disconnect()` has already cleared `alive`.

## Tests

- `IpcMessageSuite/SharedSignalWaitTimeoutTest` - an unsignalled 200 ms wait must last at least 150 ms (POSIX only).
- `IpcChatSuite/IpcChatShortLivedClientTest` - 1000 requests, each from a new client, as the profiler does; fails if the server thread throws.
- `phoenix/fixes/remote-profiler-hang/repro.py` - the gh_8176 steps one by one against a running engine.
