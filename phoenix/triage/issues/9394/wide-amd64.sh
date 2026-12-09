#!/bin/sh
# issue 9394, >1000 BLOB columns: run inside an x86-64 container whose server listens on localhost:3050
# (integer division by zero traps on x86-64, returns 0 on arm64). SYSDBA/masterkey: local test credentials.
B=/opt/firebird/bin; W=/var/lib/firebird/data; cols=""; vals=""
i=1; while [ $i -le 1001 ]; do cols="$cols, b$i blob"; vals="$vals, 'x'"; i=$((i+1)); done
printf "create database 'localhost:$W/wide.fdb' user SYSDBA password 'masterkey';\ncreate table t (id integer$cols);\ncommit;\ninsert into t values (1$vals);\ncommit;\n" | $B/isql -q
$B/isql -z -q </dev/null 2>&1 | head -1
$B/gbak -b -user SYSDBA -password masterkey localhost:$W/wide.fdb /tmp/wide.fbk; echo "backup rc=$?"
$B/gbak -rep -user SYSDBA -password masterkey /tmp/wide.fbk localhost:$W/wide2.fdb; echo "restore rc=$?"
sleep 1; tail -4 /opt/firebird/firebird.log
