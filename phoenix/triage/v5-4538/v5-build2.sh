#!/bin/bash
unset FIREBIRD_BOOT_BUILD
for d in v5-full m6-base m6-fix; do cd /work/$d; echo "== $(date +%T) building $d"
 (./autogen.sh --enable-binreloc --prefix=/opt/firebird > /work/$d-conf.log 2>&1 && make -j7 > /work/$d-make.log 2>&1) || { echo "BUILD FAILED $d"; grep -m5 "error:" /work/$d-make.log; tail -5 /work/$d-make.log; }; done
for d in v5-base v5-fix v5-full m6-base m6-fix; do bash /work/v5-sql/matrix.sh $d; done
bash /work/v5-run.sh v5-full; bash /work/v5-sql/gen.sh v5-full type
echo "== $(date +%T) all done"
