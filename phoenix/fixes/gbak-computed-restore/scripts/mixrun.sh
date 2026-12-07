#!/usr/bin/env bash
# mixrun.sh <bin-dir> <work-dir> - mixed computed-field metadata: restore, compare isql -x, run queries
B=$1; W=$2; D=$(dirname $0); rm -f $W/m.fdb $W/m.fbk $W/mr.fdb
echo "create database '$W/m.fdb' user SYSDBA;" | $B/isql -q -user SYSDBA
$B/isql -q -user SYSDBA $W/m.fdb -i $D/mix.sql 2>&1
$B/gbak -b -user SYSDBA $W/m.fdb $W/m.fbk; echo "backup exit $?"
$B/gbak -c -user SYSDBA $W/m.fbk $W/mr.fdb 2>&1; echo "restore exit $?"
$B/isql -x -user SYSDBA $W/m.fdb | grep -v "^CREATE DATABASE\|PAGE_SIZE\|DEFAULT CHARACTER" > $W/x1.txt
$B/isql -x -user SYSDBA $W/mr.fdb | grep -v "^CREATE DATABASE\|PAGE_SIZE\|DEFAULT CHARACTER" > $W/x2.txt
diff $W/x1.txt $W/x2.txt > /dev/null && echo "isql -x: same" || { echo "isql -x: DIFFERENT"; diff $W/x1.txt $W/x2.txt; }
$B/isql -q -user SYSDBA $W/m.fdb -i $D/q.sql > $W/q1.txt 2>&1
$B/isql -q -user SYSDBA $W/mr.fdb -i $D/q.sql > $W/q2.txt 2>&1
diff $W/q1.txt $W/q2.txt && echo "queries: same" 
cat $W/q2.txt
