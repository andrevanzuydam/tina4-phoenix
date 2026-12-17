#!/bin/bash
# Build 11dec10f9f^ and 11dec10f9f in dcc-bis and run both regression repros on each.
cd ~/projects/phoenix-linux
for c in 541d4fe9da 11dec10f9f; do
  git -C dcc-bis checkout -q --detach $c
  docker exec fb9280 bash -c "cd /work/dcc-bis && ./autogen.sh --enable-binreloc --prefix=/opt/firebird > /work/rtc-conf.log 2>&1 && make -j6 > /work/rtc-make-pair-$c.log 2>&1; echo $c make exit \$?"
  for f in q5 rtc-utf8; do
    echo "== $c $f"
    docker exec fb9280 bash -c "unset FIREBIRD_BOOT_BUILD; R=/work/dcc-bis/gen/Release/firebird; rm -f /tmp/rp.fdb; { echo \"create database '/tmp/rp.fdb' user SYSDBA default character set utf8;\"; cat /work/$f.sql; } | FIREBIRD=\$R \$R/bin/isql -q -user SYSDBA -ch utf8 2>&1; echo \"isql exit \$?\"; rm -f /tmp/rp.fdb"
  done
done
echo pair done
