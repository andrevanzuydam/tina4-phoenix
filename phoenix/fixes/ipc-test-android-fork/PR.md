# Pull request - draft, not posted

**Title:** Fix #ISSUE_N - SendToDeadReceiverFileTest fails the Android arm32 and arm64 builds
**From:** `andrevanzuydam/tina4-phoenix:fix/ipc-test-android-fork` (`67a50acbc4`) **into** `FirebirdSQL/firebird:master`

---

Fixes #ISSUE_N. The test I added in #9407 forks a child that dies holding a message receiver, and on the Android arm32 and arm64 test runs `fork()` fails ERRNO_LINE. This skips the test on Android, the same way `AllocTest.cpp` already leaves Android out; Linux and macOS still run it.

CI_LINE

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
