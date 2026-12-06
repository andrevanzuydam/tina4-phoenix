# Pull request draft - not posted

**Title:** Fix #7994 - Incorrect example in the instructions for instsvc
**From:** `andrevanzuydam/tina4-phoenix:fix/instsvc-doc-example` (`bd674f6332`) **into** `FirebirdSQL/firebird:master`

---

Fixes #7994.

The multiple-instance example in `doc/install_windows_manually.txt` used `-superserver`, which instsvc doesn't have; its own usage text says the architecture comes from ServerMode in firebird.conf. The example now reads `instsvc install -auto -guardian -name secondservice`, with a line saying where the architecture is set.

Prepared with help from Claude (AI); I reviewed the change.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
