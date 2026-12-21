#!/bin/bash
unset FIREBIRD_BOOT_BUILD
bash /work/v5-sql/pkg.sh m6-base
for d in v5-full m6-fix; do cd /work/$d; make -j7 > /work/$d-make2.log 2>&1 || { echo "BUILD FAILED $d"; grep -m5 "error" /work/$d-make2.log; }; done
bash /work/v5-sql/pkg.sh m6-fix
for d in v5-base v5-fix v5-full m6-base m6-fix; do bash /work/v5-sql/matrix.sh $d; done
bash /work/v5-run.sh v5-full | grep -A3 "q5\|v5-full m"; bash /work/v5-sql/gen.sh v5-full type; bash /work/v5-sql/gen.sh m6-fix type
