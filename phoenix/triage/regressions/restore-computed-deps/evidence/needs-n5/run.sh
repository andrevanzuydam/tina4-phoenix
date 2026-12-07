#!/bin/sh
# run.sh <bindir> <workdir> : create, deps, backup, restore, deps, diff, drop test
B=$1; W=$2; S=$(cd $(dirname $0) && pwd); cd $W; rm -f a.fdb a.fbk r.fdb
$B/isql -z -q </dev/null 2>&1 | head -1
echo "create database '$W/a.fdb' user SYSDBA;" | $B/isql -q -user SYSDBA
$B/isql -q -user SYSDBA $W/a.fdb -i $S/objs.sql 2>&1
$B/isql -q -user SYSDBA $W/a.fdb -i $S/deps.sql 2>&1 | grep -v '^$' | sed 's/  *$//' > d1.txt
$B/gbak -b -user SYSDBA $W/a.fdb $W/a.fbk; echo "backup exit $?"
$B/gbak -c -user SYSDBA $W/a.fbk $W/r.fdb; echo "restore exit $?"
$B/isql -q -user SYSDBA $W/r.fdb -i $S/deps.sql 2>&1 | grep -v '^$' | sed 's/  *$//' > d2.txt
echo "rows before: $(wc -l < d1.txt)  after: $(wc -l < d2.txt)"
echo "--- lost (< before only) / gained (> after only):"; diff d1.txt d2.txt
echo "--- drop on source:"; $B/isql -q -user SYSDBA $W/a.fdb -i $S/drop.sql 2>&1
echo "--- drop on restored:"; $B/isql -q -user SYSDBA $W/r.fdb -i $S/drop.sql 2>&1
