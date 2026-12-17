#!/bin/bash
# One git-bisect step for the UTF8 size error: build dcc-bis, run rtc-utf8.sql in a UTF8 database.
# exit 0 = both statements pass (good), 1 = "must be at least" (bad), 125 = skip
cd ~/projects/phoenix-linux
H=$(git -C dcc-bis rev-parse --short=10 HEAD)
docker exec fb9280 bash -c "cd /work/dcc-bis && (./autogen.sh --enable-binreloc --prefix=/opt/firebird > /work/rtu-conf.log 2>&1) && make -j6 > /work/rtu-make-$H.log 2>&1" || { echo "$H build failed - skip"; exit 125; }
out=$(docker exec fb9280 bash -c "unset FIREBIRD_BOOT_BUILD; R=/work/dcc-bis/gen/Release/firebird; rm -f /tmp/rtu.fdb; { echo \"create database '/tmp/rtu.fdb' user SYSDBA default character set utf8;\"; cat /work/rtc-utf8.sql; } | FIREBIRD=\$R \$R/bin/isql -q -user SYSDBA -ch utf8 2>&1; echo \"isql exit \$?\"; rm -f /tmp/rtu.fdb")
echo "$H: $(echo "$out" | tr '\n' ' ' | tr -s ' ')"
echo "$out" | grep -q "must be at least" && exit 1
echo "$out" | grep -q "both ok" && exit 0
echo "$H other result - skip"; exit 125
