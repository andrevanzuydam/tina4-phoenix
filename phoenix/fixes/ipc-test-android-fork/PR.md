# Pull request - draft, not posted

**Title:** Fix #ISSUE_N - SendToDeadReceiverFileTest fails the Android arm32 and arm64 builds
**From:** `andrevanzuydam/tina4-phoenix:fix/ipc-test-android-fork` (`67a50acbc4`) **into** `FirebirdSQL/firebird:master`

---

Fixes #ISSUE_N. The test I added in #9407 forks a child that dies holding a message receiver, and on the Android arm32 and arm64 test runs `fork()` fails with errno 14 (EFAULT, "Bad address"). This skips the test on Android, the same way `AllocTest.cpp` already leaves Android out; Linux and macOS still run it.

On my fork's CI the Android arm32 and arm64 jobs pass with this change ([run 48408086669](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/48408086669)), and a probe branch that prints the errno fails them the same way master does ([run 48408102403](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/48408102403)).

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
