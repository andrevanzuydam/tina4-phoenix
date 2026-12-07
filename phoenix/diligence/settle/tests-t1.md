# firebird-qa tests - t1 (2026-12-07)

Master engine: copy of phoenix-slots/m (6.0.0.2550) at `~/projects/phoenix-engines/wt-t1-m`, `qa.sh setup` on port 3220, stopped after the runs.

Red on 2.5.9 used an adapted old-red.sh for `jacobalberty/firebird:2.5.9-ss` (amd64): the image's own entrypoint starts SuperServer with `ISC_PASSWORD=masterkey`, then the script goes through `isql -q -i` against `localhost:/tmp/red.fdb` (2.5's isql refuses `-user`/`-password` on the command line together with credentials in CREATE DATABASE). Called `old25.sh` below; source at the end of this file.

## #3240 (CORE-2855) - chained computed columns with simple CASE

- **File:** `tests/bugs/core_2855_test.py`
- **Branch:** `fix/core-2855-test` @ `03e2714cf9` (pushed to andrevanzuydam/firebird-qa)
- **Green:** `QA_SRC=/Users/mac/projects/firebird-qa-wt/core-2855 phoenix/qa/qa.sh run ~/projects/phoenix-engines/wt-t1-m t1-core-2855 tests/bugs/core_2855_test.py` -> `core_2855_test.py::test_1 PASSED`, 1 passed. Also green with `old-red.sh 3240.sql 3.0.8 master`: rows 1/3/3 and 2/11/11.
- **Red:** `old25.sh 3240.sql` (the test's script) on 2.5.9.27139 -> `Statement failed, SQLSTATE = HY000 / request size limit exceeded` at CREATE TABLE.
- Version mark `>=3.0` (fix `bf77761d84`, first in 3.0.0). Covers the simple CASE form only; NOTES say the searched-CASE chain still hits the limit on 6.0 by design.

## #2251 (CORE-1821) - Data type unknown for ? in searched CASE in UPDATE SET

- **File:** `tests/bugs/core_1821_test.py`
- **Branch:** `fix/core-1821-test` @ `185d7ba6ba` (pushed)
- **What:** isql only. `sqlda_display` + `planonly` on the report's UPDATE: both inputs `520 BLOB subtype 1`. Then `execute statement (...) ('first', 'second')` so the engine binds the parameters, and the values are read back. Expected output per version (`NONE` vs `SYSTEM.NONE`).
- **Green:** `QA_SRC=/Users/mac/projects/firebird-qa-wt/core-1821 phoenix/qa/qa.sh run ~/projects/phoenix-engines/wt-t1-m t1-core-1821 tests/bugs/core_1821_test.py` -> PASSED, 1 passed. `OLDRED_CHARSET=NONE old-red.sh 2251.sql 3.0.8 master`: both BLOB, `first` / `second`.
- **Red:** `OLDRED_CHARSET=NONE old25.sh 2251.sql` on 2.5.9.27139 -> `SQLSTATE = HY004 / Dynamic SQL Error / -SQL error code = -804 / -Data type unknown` at prepare and again inside EXECUTE STATEMENT; ACL stays `<null>`.
- Version mark `>=3.0` (fix `828c4017be`, first in 3.0.0).

## #774 (CORE-429) - ALTER TABLE DROP col, ADD col after restore

- **File:** `tests/bugs/core_429_test.py`
- **Branch:** `fix/core-429-test` @ `1b371c611d` (pushed)
- **What:** python_act (needs gbak): `T(COL1)`, COL1's domain name saved in a table, `gbak -b` / `gbak -rep`, then isql: precondition COL1 still on the same domain, `alter table t drop col1, add col2 integer; commit;`, COL2's domain must differ from COL1's old one, insert/select works.
- **Green:** `QA_SRC=/Users/mac/projects/firebird-qa-wt/core-429 phoenix/qa/qa.sh run ~/projects/phoenix-engines/wt-t1-m t1-core-429 tests/bugs/core_429_test.py` -> PASSED, 1 passed. Same statements on 2.5.9.27139 (gbak + isql in the jacobalberty image): generator 2 after restore, `SAME`, `NEW`, `COL2 2`.
- **Red:** none. The fix (`07c631f366`, backport `843dfc2c49`) is in 2.5.1 and no image older than 2.5.9 exists. I tried to fake the old state on master by resetting `RDB$FIELD_NAME` to 0; 6.0 refuses ("System generator ... cannot be modified"), so the test's ability to catch a reused name isn't shown on a build.
- Version mark `>=3.0`: the fix is 2.5.1, but the suite's floor is 3.0 (said in NOTES).

## old25.sh

```bash
#!/usr/bin/env bash
# old-red.sh adapted for jacobalberty/firebird:2.5.9-ss (amd64, Firebird in /usr/local/firebird).
# The image's own entrypoint sets up the security db and starts SuperServer; the script then runs
# through isql against a fresh database, as old-red.sh does.   old25.sh <script.sql> [image]
set -euo pipefail
SQL="$1"; IMG="${2:-jacobalberty/firebird:2.5.9-ss}"
HEAD="create database 'localhost:/tmp/red.fdb' user 'SYSDBA' password 'masterkey' default character set ${OLDRED_CHARSET:-UTF8}; set list on; set bail off;"
C=$(docker run -d --rm --platform linux/amd64 -e ISC_PASSWORD=masterkey "$IMG")
trap 'docker rm -f "$C" >/dev/null 2>&1' EXIT
for _ in $(seq 1 90); do docker logs "$C" 2>&1 | grep -q '^ISC_PASSWORD=masterkey' && break; sleep 1; done
for _ in $(seq 1 30); do echo 'quit;' | docker exec -i "$C" /usr/local/firebird/bin/isql -q -user SYSDBA -password masterkey localhost:employee >/dev/null 2>&1 && break
  docker exec "$C" /usr/local/firebird/bin/gsec -user SYSDBA -password masterkey -display >/dev/null 2>&1 && break; sleep 1; done; sleep 5
echo "== $IMG ($(docker exec "$C" /usr/local/firebird/bin/isql -z -q </dev/null 2>&1 | head -1 | sed 's/ISQL Version: //'))"
{ echo "$HEAD"; cat "$SQL"; } | docker exec -i "$C" sh -c 'cat > /tmp/in.sql; /usr/local/firebird/bin/isql -q -i /tmp/in.sql 2>&1' || true
```
