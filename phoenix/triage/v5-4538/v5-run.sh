#!/bin/bash
R=/work/$1/gen/Release/firebird
for f in m t i q5 rtc-utf8; do echo "--- $1 $f"; mkdir -p /tmp/v5w; cd /tmp/v5w; rm -f r.fdb
 FIREBIRD=$R $R/bin/isql -q -ch utf8 -user SYSDBA -i /work/v5-sql/$f.sql 2>&1 | grep -v '^$'; echo "isql exit ${PIPESTATUS[0]}"; done
