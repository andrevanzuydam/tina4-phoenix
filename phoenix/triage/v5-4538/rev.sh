#!/bin/bash
# rev.sh <build> <script...>: the review's scripts
R=/work/$1/gen/Release/firebird; [ -x $R/bin/isql ] || R=/work/$1/gen/Debug/firebird; b=$1; shift; mkdir -p /tmp/v5w; cd /tmp/v5w; unset FIREBIRD_BOOT_BUILD
for f in "$@"; do rm -f r.fdb; echo "--- $b $f"; FIREBIRD=$R $R/bin/isql -q -ch utf8 -user SYSDBA -i /work/v5-sql/r$f 2>&1 | grep -v '^$\|^=\|^After line' | sed -E 's/ +/ /g'; echo "exit ${PIPESTATUS[0]}"; done; rm -f r.fdb
