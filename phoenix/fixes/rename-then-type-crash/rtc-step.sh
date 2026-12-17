#!/bin/bash
# One git-bisect step for the rename-then-type crash: build dcc-bis in docker, run the repro.
# exit 0 = survives (good), 1 = crashes (bad), 125 = can't build (skip)
cd ~/projects/phoenix-linux
H=$(git -C dcc-bis rev-parse --short=10 HEAD)
docker exec fb9280 bash -c "cd /work/dcc-bis && (./autogen.sh --enable-binreloc --prefix=/opt/firebird > /work/rtc-conf.log 2>&1) && make -j6 > /work/rtc-make-$H.log 2>&1" || { echo "$H build failed - skip"; exit 125; }
out=$(docker exec fb9280 bash -c "unset FIREBIRD_BOOT_BUILD; R=/work/dcc-bis/gen/Release/firebird; rm -f /tmp/rtc.fdb; { echo \"create database '/tmp/rtc.fdb' user SYSDBA;\"; cat /work/q5.sql; } | FIREBIRD=\$R \$R/bin/isql -q -user SYSDBA 2>&1; echo \"isql exit \$?\"; rm -f /tmp/rtc.fdb")
echo "$H: $(echo "$out" | tr '\n' ' ')"
echo "$out" | grep -q "survived" && exit 0
echo "$out" | grep -qE "isql exit (139|134)|Segmentation" && exit 1
echo "$H other result - skip"; exit 125
