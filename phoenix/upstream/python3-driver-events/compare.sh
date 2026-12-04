#!/usr/bin/env bash
# Driver suite on the fix and on the unfixed code, same deselects, for a by-name comparison.
cd /Users/mac/projects/python3-driver
S=/Users/mac/projects/phoenix-qa-runs/driver-linux
CL=$HOME/.local/firebird6/server/lib/libfbclient.dylib
ARGS=(tests --host=localhost --port=3050 --client-lib=$CL -p no:cacheprovider -v --timeout 120 --timeout-method thread
      --deselect tests/test_server.py::test_nbackup --deselect tests/test_server.py::test_nrestore --ignore tests/test_events.py)
cp $S/fbapi-fixed.py src/firebird/driver/fbapi.py
.venv-312/bin/pytest "${ARGS[@]}" > $S/cmp-fixed.txt 2>&1; echo "fixed rc=$?"
cp $S/fbapi-orig.py src/firebird/driver/fbapi.py
.venv-312/bin/pytest "${ARGS[@]}" > $S/cmp-unfixed.txt 2>&1; echo "unfixed rc=$?"
cp $S/fbapi-fixed.py src/firebird/driver/fbapi.py
for f in fixed unfixed; do grep -aE "[0-9]+ (passed|failed)" $S/cmp-$f.txt | sed "s/^/$f: /"; grep -E "^tests/.*(FAILED|ERROR)" $S/cmp-$f.txt | sed 's/ *\[.*//' | sort -u > $S/cmp-$f-fails.txt; done
echo "failing only with the fix:"; comm -23 $S/cmp-fixed-fails.txt $S/cmp-unfixed-fails.txt
echo "failing only without it:"; comm -13 $S/cmp-fixed-fails.txt $S/cmp-unfixed-fails.txt
echo "failing on both: $(comm -12 $S/cmp-fixed-fails.txt $S/cmp-unfixed-fails.txt | wc -l)"
