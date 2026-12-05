# gbak's usage doesn't name the values its switches take (#4332)

**Upstream check (2026-12-05).** No upstream PR mentions #4332 or gbak's usage text. `upstream/master` had moved one commit, to `5a3023e640` (dyemanov's postfix for #9352, in `cvt2.cpp` and `ExprNodes.cpp`); this branch is cut from it. Every earlier fix branch still merges cleanly with it, and its new `CVT2_same_strings()` doesn't overlap any of our comparison changes.

**Problem.** Only -MODE, -REPLICA, -VERBINT, -Y, -ST and the -TS switches show their value; eighteen others that read one don't ([red](gbak-usage-params/red-2026-12-05.md)).

**Fix.** Each of those usage messages in `gbak.h` gets its placeholder, checked against `burp.cpp`'s argument parsing: `<n>`, `<password>`, `<name>`, `<role>`, `<service>`, `<file>`, `<charset>`, `<plugin>`, `<regexp>`. Same layout; names too long for the 21-character column take one space, as `-TS_MAP(PING_FILE)` already does.

**Proof.** [test.py](gbak-usage-params/test.py): the 18 switches show their value, the 4 that did still do, 6 switches without one gain nothing. 18 red on master, [green 28/28](gbak-usage-params/green-2026-12-05.md).

**Branch.** `fix/gbak-usage-params` (`1147cf7f55`), PR text in [PR.md](gbak-usage-params/PR.md), not posted.
