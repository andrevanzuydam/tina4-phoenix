# gsec ignores a password starting with '?' (#8313)

**Upstream check (2026-12-06).** No upstream PR; the discussion (#8308) points at gsec.cpp. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `gsec ... -modify u8313 -pw ??` prints the usage and leaves the password; so does `-pw ?abc`. Measured through SuperServer: the new password doesn't log in.

**Cause (read in source).** `get_switches` in gsec.cpp takes any argument whose first character is '?' as a help request, before it looks at whether the previous switch is waiting for a value.

**Fix.** A '?' word asks for help only when no switch waits for its value (`last_sw == IN_SW_GSEC_0`); `-?` always does.

**Proof.** [test.py](gsec-question-mark-password/test.py), starts its engine's server:
- `-pw ??` and `-pw ?abc` change the password (login with it works); `-pw plain12` as before
- `gsec ?` and `gsec -?` still print the usage
- [red 3/5](gsec-question-mark-password/red-2026-12-06.md) on upstream `36fcb9c344`, [green 5/5](gsec-question-mark-password/green-2026-12-06.md)
- firebird-qa: the 5 gsec tests all pass

**Branch.** `fix/gsec-question-mark-password` (`f158e4927b`), PR text in [PR.md](gsec-question-mark-password/PR.md), not posted.
