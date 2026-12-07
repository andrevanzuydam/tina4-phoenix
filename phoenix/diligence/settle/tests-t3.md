# firebird-qa tests - writer t3 (2026-12-07)

Master engine: /Users/mac/projects/phoenix-engines/wt-t3-m (copy of slot m, 6.0.0.2550-427c899), qa.sh on port 3222, stopped after the runs.
Red runner for 2.5.9: `/private/tmp/claude-501/s/708443145185/scratchpad/t3/old25.sh` (old-red.sh adapted: jacobalberty/firebird:2.5.9-ss, amd64, the image's entrypoint starts SuperServer with ISC_PASSWORD=masterkey, script over localhost - 2.5 SS on Linux has no embedded access). #2472 round trip: `/private/tmp/claude-501/s/708443145185/scratchpad/t3/roundtrip.sh <tag>` (init, `isql -x`, replay into a fresh database, check script). Scripts and inputs in /private/tmp/claude-501/s/708443145185/scratchpad/t3.

## #2288 - core_1858_test.py

- **File:** tests/bugs/core_1858_test.py, isql_act, `>=3.0`. Drops a table/view/procedure named `""` (Zero length identifiers since 3.0.0, 3b8491a0bf) and drops `"oli vier"` (table, view, procedure) and `"o""malley"`. `expected_stdout_5x` pins the unquoted names 3.x-5.x still print; `expected_stdout_6x` the quoted, schema-qualified names from cea9f33e96. `-At line` stripped (3.0 doesn't print it).
- **Branch:** fix/core-1858-test @ 0f48bdeacb, pushed to origin (andrevanzuydam/firebird-qa).
- **Green:** `QA_SRC=/Users/mac/projects/firebird-qa-wt/core-1858 phoenix/qa/qa.sh run /Users/mac/projects/phoenix-engines/wt-t3-m t3-core-1858 tests/bugs/core_1858_test.py` - 1 passed. The test script through `old-red.sh r2288.sql master 5.0.4 3.0.14`: 5.0.4.1812 and 3.0.14.33856 match expected_stdout_5x line for line (after the `-At line` substitution).
- **Red:** `old25.sh r2288.sql` on 2.5.9.27139: `Table  does not exist`, `View  does not exist`, `Procedure  not found`, `Table o"malley does not exist`. For the quoting half the red is 5.0.4.1812 / 3.0.14.33856 against the 6.x expectation (`Table oli vier does not exist`).

## #2472 - core_2035_test.py

- **File:** tests/bugs/core_2035_test.py, python_act (isql can't do an extract-and-replay; same shape as core_6527). Reporter's ORDERS / ORDER_ITEMS: ORDERS' computed column (added after both tables) sums ORDER_ITEMS' computed column, which reads another computed column. Extracts, guards that ORDERS comes before ORDER_ITEMS in the script, replays into a second empty database (no output allowed), inserts rows there and checks all three computed columns (63.000000 total). `>=3.0`.
- **Branch:** fix/core-2035-test @ 50021d7a33, pushed.
- **Green:** `QA_SRC=/Users/mac/projects/firebird-qa-wt/core-2035 phoenix/qa/qa.sh run /Users/mac/projects/phoenix-engines/wt-t3-m t3-core-2035 tests/bugs/core_2035_test.py` - 1 passed. `roundtrip.sh 3.0.14 / 4.0.7 / 5.0.4`: `COMPUTED BY (NULL)` in CREATE TABLE ORDERS, clean replay, same values.
- **Red:** `roundtrip.sh 2.5.9` on 2.5.9.27139: CREATE TABLE ORDERS carries the full expression, replay fails `Table unknown -ORDER_ITEMS`, ORDERS is missing in the copy and the check fails on it.

## #2984 - core_2574_test.py

- **File:** tests/bugs/core_2574_test.py, isql_act, `>=3.0`, as SYSDBA (guarded). The report's two statements, then the count of constraint Z (0) proving nothing was stored and the connection works. `expected_stdout_5x`: `no permission for ALTER access to TABLE MON$STATEMENTS`; `expected_stdout_6x`: `Cannot CREATE/ALTER/DROP TABLE in SYSTEM schema`.
- **Branch:** fix/core-2574-test @ 2631a12516, pushed.
- **Green:** `QA_SRC=/Users/mac/projects/firebird-qa-wt/core-2574 phoenix/qa/qa.sh run /Users/mac/projects/phoenix-engines/wt-t3-m t3-core-2574 tests/bugs/core_2574_test.py` - 1 passed. `old-red.sh r2574.sql master 5.0.4 4.0.7 3.0.14`: the three releases match expected_stdout_5x.
- **Red:** `old25.sh r2574.sql` on 2.5.9.27139 (release build): `persistent table "MON$STATEMENTS" cannot reference persistent table "T"` - the report's wrong error. The DEV_BUILD assert wasn't run (no debug 2.5 build); the refusal now comes before that code.
