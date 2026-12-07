#!/bin/sh
# run.sh <bindir> <workdir>
B=$1; W=$2; S=$(cd $(dirname $0) && pwd); mkdir -p $W; cd $W; rm -f a.fdb a.fbk r.fdb
$B/isql -z -q </dev/null 2>&1 | head -1
echo "create database '$W/a.fdb' user SYSDBA;" | $B/isql -q -user SYSDBA
$B/isql -q -user SYSDBA $W/a.fdb -i $S/init.sql 2>&1
echo "--- source:"; $B/isql -q -user SYSDBA $W/a.fdb -i $S/deps.sql 2>&1
$B/gbak -b -user SYSDBA $W/a.fdb $W/a.fbk; echo "backup exit $?"
$B/gbak -c -user SYSDBA $W/a.fbk $W/r.fdb; echo "restore exit $?"
echo "--- restored:"; $B/isql -q -user SYSDBA $W/r.fdb -i $S/deps.sql 2>&1
echo "--- drop on restored:"; $B/isql -q -user SYSDBA $W/r.fdb -i $S/drop.sql 2>&1
