# Pull request - posted 2026-12-04 as [FirebirdSQL/firebird#9407](https://github.com/FirebirdSQL/firebird/pull/9407)

**Title:** Fix remote profiler hang on macOS: IpcSharedSignal timeout and destroy race
**From:** `andrevanzuydam/tina4-phoenix:fix/remote-profiler-hang` (`e7a185deb3`) **into** `FirebirdSQL/firebird:master`

---

On macOS a remote `RDB$PROFILER` call - `FINISH_SESSION` on another attachment, for example - can hang forever, which is what firebird-qa's `gh_8176` test does there. The other attachment's profiler listener thread dies with "pthread_mutex_lock failed", because `IpcChat` destroys a shared signal while the replying side is still waiting on it. A second bug in `IpcSharedSignal::wait()` makes every wait time out at once, which turns the waits into a spin and makes the race easy to hit.

## Problem

The profiler creates an `IpcChatClient` for every remote call. When the client has its reply, `~IpcMessageReceiver` destroys the `IpcSharedSignal`s - pthread mutex and condition variable - in its shared memory. The listener's `sendTo()` may still be inside `IpcMessageSender::send()`, waiting on the sender signal for the acknowledgement it has just been given. On macOS a destroyed mutex can't be locked again, so `pthread_mutex_lock` fails and the listener thread exits:

```
Error in profiler watcher thread
	operating system directive pthread_mutex_lock failed
```

The next remote call waits for a reply that never comes. glibc doesn't poison a destroyed mutex, so Linux doesn't hang - the fork's firebird-qa run on Linux x64 passes `gh_8176`.

`IpcSharedSignal::wait()` passes the current time to `pthread_cond_timedwait()` as the absolute deadline and never adds the timeout, so the 500 ms wait loops in `IpcMessage` spin. That is on every POSIX platform.

## Fix

Two commits:

- `IpcSharedSignal::wait()` adds the timeout to the current time, as `SharedMemoryBase::eventWait()` does.
- `~IpcMessageReceiver` takes the shared memory mutex before destroying the signals. Senders hold that mutex for the whole `send()`, so the signals are destroyed only when no sender is inside. A sender still waiting leaves within one timeout, because `disconnect()` has already cleared `alive`.

## Testing

New unit tests: `IpcMessageSuite/SharedSignalWaitTimeoutTest` (POSIX) and `IpcChatSuite/IpcChatShortLivedClientTest`, 1000 requests each from a new client, failing if the server thread throws.

On macOS arm64 (SuperServer), against master:

| | master | timeout fix only | both |
|---|---|---|---|
| `SharedSignalWaitTimeoutTest` | fails | passes | passes |
| `IpcChatShortLivedClientTest` | fails, 1 of 1000 answered | fails, 1 of 1000 | passes |
| 30 remote profiling sessions on another attachment | hangs on the 2nd | - | 30 of 30 |
| firebird-qa `bugs/gh_8176_test.py` | hangs | - | passes, 6 of 6 |

The other unit tests pass. The fork's CI build for Linux, Windows, macOS and Android is here: [https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47330193682](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47330193682).

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
