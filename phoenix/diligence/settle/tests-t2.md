# firebird-qa tests - t2 (2026-12-07)

Master engine: `/Users/mac/projects/phoenix-engines/wt-t2-m` (copy of slot m, 6.0.0.2550-427c899009), port 3221, stopped after the runs.

## #813 (CORE-467) - widened domain in the same connection

- **File:** `tests/bugs/core_0467_test.py` (isql_act, the reporter's script verbatim, one session; `>=6.0`)
- **Branch:** `fix/core-467-test` @ `618ed85008` (pushed to origin)
- **Green:** `QA_SRC=/Users/mac/projects/firebird-qa-wt/core-467 phoenix/qa/qa.sh run /Users/mac/projects/phoenix-engines/wt-t2-m t2-core-467 tests/bugs/core_0467_test.py` - 1 passed (6.0.0.2550).
- **Red:** `phoenix/qa/old-red.sh 813-test.sql 5.0.4 4.0.6 3.0.12` (the test's `test_script`, extracted): 5.0.4.1812, 4.0.6.3221, 3.0.12.33787 all fail at `insert ... 'abc'` with "string right truncation, expected length 2, actual 3". Same on 5.0.4 with `OLDRED_CHARSET=NONE` (the test's db charset).

## #582 (CORE-251) - parameter longer than VARCHAR(n)

- **File:** `tests/bugs/core_0251_test.py` (python_act: isql can't send parameter values; firebird-driver sends the str as a VARCHAR of its own length, which is the case reported; `>=6.0`)
- **Branch:** `fix/core-251-test` @ `09c76ccc65` (pushed to origin)
- **Green:** `QA_SRC=/Users/mac/projects/firebird-qa-wt/core-251 phoenix/qa/qa.sh run .../wt-t2-m t2-core-251 tests/bugs/core_0251_test.py` - 1 passed (6.0.0.2550): 1 / 0 / 0 / 0 rows.
- **Red:** old-red.sh is isql-only, so adapted: `phoenix/qa/old-server.sh start 5.0.4 33221`, then the test's body as a standalone script (`582-red.py`, venv firebird-driver, client lib from the master engine) against it: 5.0.4.1812 gives SQLCODE -303 "string right truncation, expected length 10, actual 13" for `=` and `CONTAINING`, "actual 14" for `LIKE`; the 10-char value returns 1 row. The same script against master returns 1/0/0/0.
- **Found on the way (not in the test):** the engine's own path, PSQL `execute statement ('select count(*) from atable where name = ?') ('a_bigger_name')`, still raises "expected length 10, actual 13" on master 6.0.0.2550, exactly as on 5.0.4. The #8145 fix covers client-sent parameters only; EXECUTE STATEMENT still copies into the described VARCHAR(10). Noted in the test's NOTES. Worth a look before telling the issue it's fully fixed.

## #1275 (CORE-882) - revoking a role without admin option

- **File:** `tests/bugs/core_0882_test.py` (isql_act with user_factory/role_factory and the schema/quote substitutions, the reporter's full sequence plus a check that the role stays granted; `>=3.0`, the suite's floor)
- **Branch:** `fix/core-882-test` @ `3fdc199959` (pushed to origin)
- **Green:** `QA_SRC=/Users/mac/projects/firebird-qa-wt/core-882 phoenix/qa/qa.sh run .../wt-t2-m t2-core-882 tests/bugs/core_0882_test.py` - 1 passed (6.0.0.2550).
- **Red:** none. The fix (f9b7195280) shipped in 2.1.0 and no image predates it. Oldest image, `jacobalberty/firebird:2.5.9-ss` (amd64, SuperServer, the test's SQL by hand over localhost): green, the revoke fails with "TMP_C0882_U1 is not grantor of Role on TMP_C0882_ROLE_2 to TMP_C0882_U2." and the role stays granted (2.5 has no "-GRANT/REVOKE failed" line). Also green with old-red.sh on 3.0.8.33535 and 5.0.4.1812.

Scripts used for red: `/private/tmp/claude-501/s/708443145185/scratchpad/t2/` (813-test.sql, 582-red.py, 1275-test.sql, 1275-25.sql).

