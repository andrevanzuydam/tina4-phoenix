#!/bin/bash
# In the container: build plain 5.0 (e0329c79cd) and 5.0 + 11dec10f9f, then run v5-sql on both.
unset FIREBIRD_BOOT_BUILD
for d in v5-base v5-fix; do cd /work/$d; echo "== $(date +%T) building $d"
 (./autogen.sh --enable-binreloc --prefix=/opt/firebird > /work/$d-conf.log 2>&1 && make -j7 > /work/$d-make.log 2>&1) || { echo "BUILD FAILED $d"; tail -15 /work/$d-make.log; continue; }
 bash /work/v5-run.sh $d; done; echo "== $(date +%T) all done"
