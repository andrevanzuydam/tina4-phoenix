# Pull request - draft, not posted

**Title:** Fix #ISSUE_N - SendToDeadReceiverFileTest fails the Android arm32 and arm64 builds
**From:** `andrevanzuydam/tina4-phoenix:fix/android-fork-test` (`abdda0912e`) **into** `FirebirdSQL/firebird:master`

---

Fixes #ISSUE_N. The test I added in #9407 forks a child that dies holding a message receiver, and on the Android test runs it fails: on arm32 `fork()` returns -1 with errno 14 (EFAULT, "Bad address"), and on arm64 the child doesn't exit cleanly. CI runs those ARM builds on an x86_64 emulator, and that's the only place I've seen it; I haven't tried a real device. This skips the test on Android, the same way `AllocTest.cpp` already leaves Android out; Linux and macOS still run it.

On my fork's CI the Android arm32 and arm64 jobs pass with this change ([run 48457719767](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/48457719767), every job green), and a probe branch that prints the errno fails them the same way master does ([run 48408102403](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/48408102403)).

The branch has a comment fix on top; please squash it into one when merging.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
