# Pull request draft - not posted

**Title:** Fix #9228 - gbak: value-taking switch without a value placed before -se causes endless recursion of the embedded service manager (thousands of threads)
**From:** `andrevanzuydam/tina4-phoenix:fix/gbak-se-swallowed` (`23f10e6300`) **into** `FirebirdSQL/firebird:master`

---

Fixes #9228.

In `gbak -b -par -se svc ...` the switch loop in `svc_api_gbak` hands "-se" to `-par` as its value, so the service name stays empty. gbak then attaches to the embedded service manager, which runs gbak with the same command line, -se included, and so on. The change stops with message 273, "service name parameter missing", when -se is on the command line but no service name was read.

## Testing

6 checks ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/gbak-se-swallowed)), each command given 5 seconds: `-par`, `-y`, `-role` and `-st` without a value before -se now stop with the error; a plain -se backup and `-par 2 -se` still work. On master the four recursion cases are still running when killed; with the change all 6 pass.

firebird-qa: QA_SUBSET. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
