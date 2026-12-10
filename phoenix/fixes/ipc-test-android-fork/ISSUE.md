# Issue - draft, not posted

**Title:** SendToDeadReceiverFileTest fails the Android arm32 and arm64 builds

---

Since #9407 went in (`cfe5b4e429`), the `build-android-arm32-final` and `build-android-arm64-final` jobs on master fail in "Create necessary files in Android emulator". That step runs the unit tests, and the new `SendToDeadReceiverFileTest` I added in #9407 can't start its child: `fork()` returns -1 with errno 14 (EFAULT, "Bad address"), measured with a probe branch that prints it. The x86 and x64 Android jobs pass.

- Last green master run: [48270538873](https://github.com/FirebirdSQL/firebird/actions/runs/48270538873) at `fbf44296b7`.
- First red: [48294514475](https://github.com/FirebirdSQL/firebird/actions/runs/48294514475) at `cfe5b4e429`, and every master run since, including [48351631159](https://github.com/FirebirdSQL/firebird/actions/runs/48351631159) at `52d10d4ff8`.
- The failing line: `IpcMessageTest.cpp(377): critical check child > 0 has failed`.

My mistake, sorry about the red builds. The fix follows as a PR.

Prepared with help from Claude (AI); I reviewed it.
